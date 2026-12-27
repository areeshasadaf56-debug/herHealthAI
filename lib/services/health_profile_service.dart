/// health_profile_service.dart
///
/// Loads, caches, and saves the user's HealthProfile. This is the ONE
/// place every screen should go through to read or update profile data
/// -- don't call the backend directly from individual screens, so we
/// have a single place to add offline support, retry logic, etc. later.
///
/// The service is a shared singleton (`factory HealthProfileService() =>
/// instance`), so every screen constructing one with no args shares the
/// same in-memory cache and the same update queue. Previously each
/// screen kept its own copy and a long-lived instance (the AI tab,
/// kept alive by the IndexedStack) could write a stale snapshot back,
/// silently clobbering newer data.
///
/// Saves follow SRS FR-79: the local cache is written first, the UI is
/// never blocked on the network, and the backend PUT runs in a
/// background queue. Failures surface through [syncState] and are
/// retried on the next save, load, and app resume.
///
/// Two phones: the copies are COMBINED (profile_merge.dart), never
/// replaced by one another. Every save says which server copy it already
/// includes; if another phone saved in between, the server refuses it and
/// sends that copy back, and the combined result is saved instead.
///
/// Requires two packages in pubspec.yaml:
///   shared_preferences: ^2.2.0
///   http: ^1.1.0
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart'; // ValueNotifier (sync signal)
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/health_profile.dart';
import 'auth_session.dart';
import 'health_store.dart';
import 'profile_merge.dart';

/// How the most recent profile change relates to the backend.
enum ProfileSyncState {
  /// Everything the user has on this device is also on the server.
  synced,

  /// A change is saved locally and its upload is queued/in flight.
  pending,

  /// The last upload didn't reach the server; see [HealthProfileService.lastSyncError].
  ///
  /// Local data is NEVER dropped in this state -- it stays cached on
  /// the device and a retry happens on the next save/load/app resume.
  failed,
}

class HealthProfileService {
  static const _deviceIdKey = 'health_profile_device_id';
  static const _localProfileKeyPrefix = 'health_profile_cache_';

  /// `<prefix><userId>` is set while this phone holds a change the server
  /// doesn't have, so it is still uploaded if the app was closed first.
  static const unsentKeyPrefix = 'health_profile_unsent_';

  static final _instance = HealthProfileService._();

  /// Shared singleton: call sites construct the service unchanged
  /// (`HealthProfileService()`) and get the one shared cache + queue.
  factory HealthProfileService() => _instance;

  HealthProfileService._();

  /// Well under the server's 300,000-byte limit. When a profile is larger,
  /// the oldest AI chat messages stay on the phone and the rest is synced.
  static const int maxSyncPayloadBytes = 250 * 1024;

  static const _unreachable =
      "Couldn't reach the server right now. Your changes are "
      'saved on this device and will sync next time you open the app.';

  // ---- Test seam (overrideHttpClient) ------------------------------------
  static http.Client? _testClient;

  /// Swap the HTTP client behind every backend call, for unit tests
  /// only (they must not touch the real network). Pass null to restore.
  @visibleForTesting
  static void overrideHttpClient(http.Client? client) {
    _testClient?.close();
    _testClient = client;
  }

  /// Clears the update queue and pending upload, for widget tests
  /// only. A widget test's futures belong to that test's fake-async
  /// zone; once the test ends, chaining onto them (the queue tail)
  /// never completes, so a later test's save would hang.
  @visibleForTesting
  void resetQueueForTest() {
    _queueTail = Future.value();
    _pushWanted = false;
    _pushPaused = false;
    _pushDraining = false;
    _drainFuture = null;
    _downloads.clear();
  }

  http.Client _newClient() {
    final test = _testClient;
    if (test != null) return test; // shared stub; the caller must not close it
    return http.Client();
  }

  String? _cachedDeviceId;
  HealthProfile? _cachedProfile;

  /// The identity the in-memory cache was populated for. When it
  /// changes (sign-in to another account, log out, app resume) the
  /// cache and any queued upload are discarded so one account's data
  /// can never leak into another's.
  String? _activeUserId;

  /// The copy on the server that [_cachedProfile] already includes, and the
  /// server's name for it ('' = nothing stored there). A null version means
  /// unknown: ask before uploading. Older servers have no versions.
  HealthProfile? _serverCopy;
  String? _serverVersion;

  bool _pushWanted = false;
  bool _pushDraining = false;

  /// While her data is being deleted from the server, nothing may be
  /// uploaded again.
  bool _pushPaused = false;

  /// The in-flight drain (upload) task, when one is running. A server
  /// delete waits for it so an in-flight PUT can't land AFTER the
  /// DELETE and resurrect the profile server-side.
  Future<void>? _drainFuture;

  /// Queues local profile mutations so concurrent callers can't race.
  /// Every updateProfile/remove* call runs strictly one at a time, and
  /// each reads the FRESH cached profile (never a stale snapshot).
  Future<void> _queueTail = Future.value();

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final result = _queueTail.then((_) => task());
    // Keep the queue alive even when a task throws: the tail always
    // completes successfully.
    _queueTail = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Returns the anonymous device id, generating and persisting one on
  /// first ever call. Used as a fallback identity for local-only usage
  /// before the user signs in; once signed in, [_effectiveUserId] uses
  /// the real account id instead so profile data actually reaches the
  /// backend under an identity the server will authorize.
  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;

    final prefs = await HealthStore.getInstance();
    var id = prefs.getString(_deviceIdKey);
    if (id == null) {
      id = _generateId();
      await prefs.setString(_deviceIdKey, id);
    }
    _cachedDeviceId = id;
    return id;
  }

  /// The id to use for talking to the backend: the signed-in account's
  /// real user id when available (required -- the backend now rejects
  /// `/profile/<id>` calls whose id doesn't match the authenticated
  /// token), falling back to the anonymous per-device id otherwise.
  Future<String> _effectiveUserId() async {
    await AuthSession.ensureLoaded();
    final accountId = AuthSession.userId;
    if (accountId != null && accountId.isNotEmpty) return accountId;
    return getDeviceId();
  }

  /// `Authorization: Bearer <token>` when AuthSession reports a usable
  /// session, or an empty map when signed out / expired -- in which case
  /// backend calls will simply 401 and the existing try/catch fallbacks
  /// keep the UI on local-only data, same as being offline.
  Future<Map<String, String>> _authHeaders() async {
    await AuthSession.ensureLoaded();
    return AuthSession.authHeaders;
  }

  String _generateId() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    // Simple UUID-v4-shaped string, good enough as an opaque identifier
    // (doesn't need to be a *real* RFC4122 UUID for our purposes).
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-4${hex.substring(13, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Fired whenever the profile the screens should show changes -- on
  /// every local save/update AND whenever a newer remote copy is
  /// adopted. Open screens listen and redraw, so a privacy toggle made
  /// in Data & Privacy reaches the AI tab (and new diary entries reach
  /// Home) without restarting.
  final ValueNotifier<HealthProfile?> profileUpdated =
      ValueNotifier<HealthProfile?>(null);

  /// Publishes [ProfileSyncState] for the small "saved / saving /
  /// needs retry" indicator in the Health Diary.
  final ValueNotifier<ProfileSyncState> syncState =
      ValueNotifier<ProfileSyncState>(ProfileSyncState.synced);

  /// Why the last upload failed, when [syncState] is `failed`. Purely
  /// user-facing text (never raw error bodies) -- e.g. "no internet",
  /// "too large", "sign in again".
  String? lastSyncError;

  /// True when the most recent [loadProfile] call reached the backend
  /// successfully (only meaningful when forceServer is true).
  bool lastServerSyncReached = false;

  /// Swaps the cached profile for [userId]'s if the effective identity
  /// changed since we last served data: wipes the in-memory cache, any
  /// queued upload from the previous account, and the sync state.
  void _ensureUserContext(String userId) {
    if (_activeUserId == userId) return;
    _activeUserId = userId;
    _cachedProfile = null;
    _forgetServerCopy();
    _pushWanted = false;
    lastSyncError = null;
    syncState.value = ProfileSyncState.synced;
  }

  void _forgetServerCopy() {
    _serverCopy = null;
    _serverVersion = null;
  }

  /// Whether [userId] is still the identity this app is showing. Checked
  /// after every wait for the server: she may have signed out, or someone
  /// else signed in, before the answer arrived.
  bool _isStillActive(String userId) {
    final accountId = AuthSession.userId;
    final current = accountId != null && accountId.isNotEmpty
        ? accountId
        : _cachedDeviceId;
    return _activeUserId == userId && current == userId;
  }

  /// Combines the server's copy with what this phone has NOW (not when the
  /// download began: she may have edited meanwhile), and shows and saves
  /// the result if that brought anything new.
  Future<void> _takeIn(
    String userId,
    HealthProfile remote,
    String? version,
  ) async {
    final mine = _cachedProfile;
    final both = mine == null
        ? remote
        : mergeProfiles(mine, remote, DateTime.now());
    _serverCopy = remote;
    _serverVersion = version;
    if (mine != null && sameProfile(both, mine)) return;
    _cachedProfile = both;
    profileUpdated.value = both;
    await _cacheLocally(userId, both);
  }

  /// Whether this phone has anything the server's copy doesn't.
  bool _hasMoreThanServer() {
    final mine = _cachedProfile, server = _serverCopy;
    if (mine == null) return false;
    if (server == null) return true;
    final outgoing = fitForUpload(mine, maxSyncPayloadBytes);
    return outgoing == null || !sameProfile(outgoing, server);
  }

  /// Loads the profile: LOCAL CACHE FIRST, backend as a background sync.
  ///
  /// Local cache is returned immediately (it's authoritative for "what
  /// did this device just do"), and a backend fetch happens in the
  /// background purely to pick up data saved from a *different* device.
  /// It is combined with the local copy, so neither can clobber the other.
  ///
  /// [forceServer] is for EXPLICIT user refresh actions (the Diary's
  /// refresh button / pull-to-refresh): the backend GET is awaited
  /// before returning, anything new in it is adopted (and announced
  /// via [profileUpdated]) synchronously, and [lastServerSyncReached]
  /// tells the caller whether the server answered at all -- so the UI
  /// can show honest feedback instead of a spinner that changes nothing
  /// visible.
  Future<HealthProfile> loadProfile({bool forceServer = false}) async {
    final userId = await _effectiveUserId();
    _ensureUserContext(userId);

    // A pending failed sync retries right away whenever the app looks
    // at profile data again (FR-79 backpressure point).
    if (syncState.value == ProfileSyncState.failed) {
      unawaited(retryPendingSync());
    }

    // What is in memory may be newer than the disk: a save shows a change
    // before it is written.
    final local = _cachedProfile ?? await _loadFromCache(userId);
    if (local != null && _isStillActive(userId)) _cachedProfile ??= local;

    // Usually fire-and-forget: the UI should never block on this, and
    // _refreshFromBackend() safely no-ops on any failure.
    if (local != null && !forceServer) {
      unawaited(_refreshFromBackend(userId));
      return local;
    }

    // An explicit refresh, or no local cache at all (first-ever launch on
    // this device) -- then it's worth waiting on the network, since there's
    // nothing better to show yet.
    final reached = await _refreshFromBackend(userId);
    if (forceServer) lastServerSyncReached = reached;
    return _currentOrBlank(userId, local);
  }

  /// The profile to show once the server has been asked.
  HealthProfile _currentOrBlank(String userId, HealthProfile? local) {
    if (!_isStillActive(userId)) return local ?? HealthProfile.empty(userId);
    return _cachedProfile ??= local ?? HealthProfile.empty(userId);
  }

  /// Downloads in progress, by user id. Several screens load the profile
  /// at the same moment when the app opens; they share one request.
  final Map<String, Future<_Download>> _downloads = {};

  Future<_Download> _fetchFromBackend(String userId) {
    return _downloads[userId] ??= _download(userId).whenComplete(() {
      // Braces matter: returning remove()'s future here would make this
      // download wait for itself.
      _downloads.remove(userId);
    });
  }

  /// Goes to the backend for the current profile.
  Future<_Download> _download(String userId) async {
    http.Client? owned;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/profile/$userId');
      final headers = await _authHeaders();
      final client = _newClient();
      owned = _testClient == null ? client : null;
      final response = await client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return _Download(response.statusCode);

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final fetched = HealthProfile.fromJson(json);
      // Integrity guard: a 200 whose user_id doesn't match the id we
      // asked for is either a server bug or mixed-up routing. Adopting
      // it would graft one account's data onto another identity, so it
      // is treated as "nothing usable on the server" instead.
      if (fetched.userId != userId) {
        debugPrint(
          'HealthProfileService: ignoring profile payload for wrong '
          'user id (${fetched.userId} != $userId).',
        );
        return const _Download(0);
      }
      return _Download(200, profile: fetched, version: _versionIn(json));
    } catch (_) {
      return const _Download(0);
    } finally {
      owned?.close();
    }
  }

  static String? _versionIn(Object? json) {
    final version = json is Map ? json['server_version'] : null;
    return version is String ? version : null;
  }

  /// Fetches the backend copy and combines it with this phone's. Anything
  /// new is announced through [profileUpdated], so any open screen can
  /// re-render; anything only this phone has is uploaded. Returns whether
  /// the server had a copy.
  Future<bool> _refreshFromBackend(String userId) async {
    final download = await _fetchFromBackend(userId);
    final remote = download.profile;
    if (!_isStillActive(userId)) return remote != null;
    if (remote == null) {
      await _uploadUnsent(userId);
      return false;
    }
    await _takeIn(userId, remote, download.version);
    if (!_isStillActive(userId)) return true;
    if (_hasMoreThanServer()) {
      _scheduleServerPush();
    } else {
      await _setUnsent(userId, false);
      if (!_pushDraining && _isStillActive(userId)) {
        lastSyncError = null;
        syncState.value = ProfileSyncState.synced;
      }
    }
    return true;
  }

  Future<void> _setUnsent(String userId, bool unsent) async {
    final prefs = await HealthStore.getInstance();
    final key = '$unsentKeyPrefix$userId';
    if (unsent) {
      await prefs.setBool(key, true);
    } else {
      await prefs.remove(key);
    }
  }

  /// Uploads a change left over from an earlier run of the app. Changes
  /// from this run are already queued, or marked failed and retried.
  Future<void> _uploadUnsent(String userId) async {
    final prefs = await HealthStore.getInstance();
    if (!(prefs.getBool('$unsentKeyPrefix$userId') ?? false)) return;
    if (_cachedProfile == null ||
        !_isStillActive(userId) ||
        syncState.value != ProfileSyncState.synced) {
      return;
    }
    _scheduleServerPush();
  }

  /// Saves the profile: writes to local cache immediately (so the UI
  /// never waits on the network -- SRS FR-79), then queues the backend
  /// push. If the push fails the local cache still has the update, and
  /// a retry happens on the next save, load, or app resume.
  Future<void> saveProfile(HealthProfile profile) async {
    _ensureUserContext(profile.userId);
    final saved = _cachedProfile ?? await _loadFromCache(profile.userId);
    _ensureUserContext(profile.userId);
    await _save(
      _cachedProfile ?? saved ?? HealthProfile.empty(profile.userId),
      profile,
    );
  }

  /// Replaces [before], the profile as it is now, by [after]. Nothing may
  /// be awaited between reading [before] and calling this, or a change from
  /// another phone that arrives in between would be undone.
  Future<HealthProfile> _save(HealthProfile before, HealthProfile after) async {
    final profile = stampChanges(before, after, DateTime.now());
    _cachedProfile = profile;
    await _cacheLocally(profile.userId, profile);
    if (profile.userId == AuthSession.userId) {
      await _setUnsent(profile.userId, true);
    }
    if (_activeUserId != profile.userId) return profile;
    // Announce immediately so open screens (AI tab, Home, Diary) redraw
    // with the fresh data.
    profileUpdated.value = _cachedProfile;
    _scheduleServerPush();
    return profile;
  }

  /// Queues an upload of whatever the profile is by then, so a burst of
  /// changes makes one or two uploads.
  void _scheduleServerPush() {
    if (_pushPaused) return;
    _pushWanted = true;
    // A new save clears earlier failure text and gets a fresh chance.
    lastSyncError = null;
    syncState.value = ProfileSyncState.pending;
    if (_pushDraining) return;
    _pushDraining = true;
    _drainFuture = _drainPushQueue();
  }

  /// Serialized uploader. Never throws.
  Future<void> _drainPushQueue() async {
    try {
      while (_pushWanted) {
        _pushWanted = false;
        final userId = _activeUserId;
        if (userId == null) continue;
        _PushResult result;
        try {
          result = await _pushLatest(userId);
        } catch (e) {
          // Also a TimeoutException: the 8s deadline passed.
          debugPrint('HealthProfileService push error: $e');
          result = const _PushResult.fail(_unreachable);
        }
        // Someone else signed in meanwhile: this says nothing about her
        // profile. The change stays marked as unsent for its owner.
        if (_activeUserId != userId) continue;
        lastSyncError = result.isOk ? null : result.message;
        syncState.value = result.isOk
            ? ProfileSyncState.synced
            : ProfileSyncState.failed;
      }
    } finally {
      _pushDraining = false;
    }
  }

  /// Uploads the current profile, combined with whatever other phones have
  /// saved.
  Future<_PushResult> _pushLatest(String userId) async {
    // Not signed in -- anonymous local-only usage. There's nobody to
    // sync with and nothing wrong, so this stays quiet (matching how
    // the app behaved before accounts existed).
    await AuthSession.ensureLoaded();
    if (!AuthSession.isValid) return const _PushResult.ok();

    // More than one round only when other phones save at the same moment.
    for (var round = 0; round < 5; round++) {
      if (!_isStillActive(userId)) return const _PushResult.ok();
      if (_serverVersion == null) {
        final token = AuthSession.token;
        final download = await _fetchFromBackend(userId);
        if (!_isStillActive(userId)) return const _PushResult.ok();
        final remote = download.profile;
        if (remote != null) {
          await _takeIn(userId, remote, download.version);
          if (!_isStillActive(userId)) return const _PushResult.ok();
        } else if (download.status == 404) {
          _serverCopy = null;
          _serverVersion = '';
        } else {
          return _refused(download.status, token);
        }
      }

      final mine = _cachedProfile;
      if (mine == null) return const _PushResult.ok();
      final outgoing = fitForUpload(mine, maxSyncPayloadBytes);
      if (outgoing == null) {
        debugPrint(
          'HealthProfileService: sync payload too large -- not uploading, '
          'data kept locally.',
        );
        return const _PushResult.fail(
          'This device has saved more health data than the server can '
          'store, so syncing is paused. Nothing was lost -- it is all on '
          'this device.',
        );
      }
      final server = _serverCopy;
      if (server != null && sameProfile(outgoing, server)) {
        await _markSent(mine);
        return const _PushResult.ok();
      }

      final token = AuthSession.token;
      final response = await _put(outgoing);
      if (response.statusCode == 401) return _refused(401, token);
      if (!_isStillActive(userId)) return const _PushResult.ok();

      Object? answer;
      try {
        answer = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        answer = null;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _serverCopy = outgoing;
        _serverVersion = _versionIn(answer);
        await _markSent(mine);
        return const _PushResult.ok();
      }
      if (response.statusCode != 409) {
        return _refused(response.statusCode, token);
      }

      // Another phone saved first. Combine with its copy and try again.
      final theirs = answer is Map ? answer['profile'] : null;
      final version = _versionIn(answer);
      _forgetServerCopy();
      if (theirs is Map<String, dynamic>) {
        final remote = HealthProfile.fromJson(theirs);
        if (remote.userId == userId) await _takeIn(userId, remote, version);
      } else if (version == '') {
        _serverVersion = ''; // deleted from another phone meanwhile
      }
    }
    return const _PushResult.fail(_unreachable);
  }

  Future<http.Response> _put(HealthProfile profile) async {
    final client = _newClient();
    try {
      return await client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/profile/${profile.userId}'),
            headers: {
              'Content-Type': 'application/json',
              ...AuthSession.authHeaders,
            },
            body: jsonEncode({
              ...profile.toJson(),
              // Null when talking to an older server, which ignores it.
              'base_version': ?_serverVersion,
            }),
          )
          .timeout(const Duration(seconds: 8));
    } finally {
      if (_testClient == null) client.close();
    }
  }

  /// [sent] has reached the server, unless she changed something else
  /// during the upload.
  Future<void> _markSent(HealthProfile sent) async {
    if (identical(_cachedProfile, sent)) await _setUnsent(sent.userId, false);
  }

  /// The server answered [status] (0: no usable answer) to a request made
  /// with [token].
  Future<_PushResult> _refused(int status, String? token) async {
    if (status == 0) return const _PushResult.fail(_unreachable);
    if (status == 401) {
      // The server no longer accepts this session. Clear it (same as
      // the other services do on 401); the local data is safe and
      // will sync again once the user signs back in.
      await AuthSession.clearIfToken(token);
      return const _PushResult.fail(
        'Your sign-in session expired, so syncing is paused. Your '
        'changes are saved on this device -- sign in again to sync them.',
      );
    }
    return _PushResult.fail(
      'The server couldn’t accept the update right now (HTTP '
      '$status). Your changes are saved on this device.',
    );
  }

  /// Willing retry hook for the next save, load, or app resume.
  Future<void> retryPendingSync() async {
    if (syncState.value != ProfileSyncState.failed) return;
    final userId = await _effectiveUserId();
    if (userId != _activeUserId) return; // identity changed; nothing retryable

    final local = _cachedProfile ?? await _loadFromCache(userId);
    if (local == null || !_isStillActive(userId)) return;
    _cachedProfile ??= local;
    _scheduleServerPush();
  }

  /// Drops the waiting upload and waits for the one in progress. The
  /// caller must set [_pushPaused] back to false.
  Future<void> _pausePushes() async {
    _pushPaused = true;
    _pushWanted = false;
    await (_drainFuture ?? Future<void>.value());
  }

  /// Deletes the current identity's whole profile document on the
  /// server (`DELETE /profile/<user_id>`, owner-checked server-side).
  ///
  /// Returns null on success -- including when the server reports there
  /// was nothing stored (HTTP 404, the "already gone" case) -- or a
  /// short user-facing error message on failure. The local profile is
  /// intentionally left untouched on failure (nothing was deleted, so
  /// the caller must not wipe anything either). On SUCCESS the
  /// in-memory cache and any queued upload are discarded so nothing
  /// local can re-push the deleted document back to the server; erasing
  /// the on-device copy is the caller's job (the Data & Privacy screen
  /// follows a successful delete with logout(removeData: true), and
  /// that call also clears the SharedPreferences cache files).
  ///
  /// Serialized through the same queue as updateProfile() so a delete
  /// can't interleave with an in-flight profile mutation, and so no
  /// queued mutation can run between "delete succeeded" and the
  /// caller's logout.
  Future<String?> deleteServerProfile() {
    return _enqueue(() async {
      final userId = await _effectiveUserId();
      _ensureUserContext(userId);

      // Nothing queued may resurrect the profile after the DELETE:
      // drop whatever upload is waiting, and let an already in-flight
      // PUT finish BEFORE deleting, so the final server state is "gone"
      // either way.
      await _pausePushes();

      http.Client? owned;
      try {
        final uri = Uri.parse('${ApiConfig.baseUrl}/profile/$userId');
        final headers = await _authHeaders();
        final token = AuthSession.token;
        final client = _newClient();
        owned = _testClient == null ? client : null;
        final response = await client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 8));

        if ((response.statusCode >= 200 && response.statusCode < 300) ||
            response.statusCode == 404) {
          // Gone (or never existed). Drop the cached copy and identity
          // so no stale snapshot can be synced back up afterwards.
          discardCachedProfile();
          return null;
        }
        if (response.statusCode == 401) {
          // Same treatment as the upload path: the server no longer
          // accepts this session, so clear the stale token locally
          // instead of attaching it to every future request.
          await AuthSession.clearIfToken(token);
          return 'Your sign-in session has expired, so the server '
              "couldn't delete your data yet. Sign in again and try "
              'once more.';
        }
        debugPrint(
          'HealthProfileService: server delete failed '
          '(HTTP ${response.statusCode}).',
        );
        return 'The server refused to delete your data right now '
            '(HTTP ${response.statusCode}). Nothing was deleted -- '
            'please try again later.';
      } on TimeoutException {
        return "Couldn't reach the server. Your data is unchanged -- "
            'try again when you have internet.';
      } catch (e) {
        debugPrint('HealthProfileService delete error: $e');
        return "Couldn't reach the server. Your data is unchanged -- "
            'try again when you have internet.';
      } finally {
        _pushPaused = false;
        owned?.close();
      }
    });
  }

  /// Permanently deletes the signed-in account on the server: the account
  /// row, every session token, pending verification codes, and the synced
  /// health profile. Returns null on success, or a user-facing message.
  ///
  /// The caller clears local data and routes back to sign-in after success.
  Future<String?> deleteAccount() {
    return _enqueue(() async {
      await _pausePushes();

      http.Client? owned;
      try {
        final uri = Uri.parse('${ApiConfig.baseUrl}/account');
        final headers = await _authHeaders();
        final token = AuthSession.token;
        final client = _newClient();
        owned = _testClient == null ? client : null;
        final response = await client
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 8));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          discardCachedProfile();
          return null;
        }
        if (response.statusCode == 401) {
          await AuthSession.clearIfToken(token);
          return 'Your sign-in session has expired. Sign in again and try '
              'once more.';
        }
        debugPrint(
          'HealthProfileService: account delete failed '
          '(HTTP ${response.statusCode}).',
        );
        return 'The server could not delete your account right now '
            '(HTTP ${response.statusCode}). Nothing was deleted -- '
            'please try again later.';
      } on TimeoutException {
        return "Couldn't reach the server. Your account is unchanged -- "
            'try again when you have internet.';
      } catch (e) {
        debugPrint('HealthProfileService account delete error: $e');
        return "Couldn't reach the server. Your account is unchanged -- "
            'try again when you have internet.';
      } finally {
        _pushPaused = false;
        owned?.close();
      }
    });
  }

  /// Fully forgets everything in memory: the cached profile, any queued
  /// upload, and the identity it belonged to. Used when the user logs
  /// out with "remove cycle data", so a deleted account's data never
  /// lingers in RAM. The next loadProfile() starts fresh for whatever
  /// identity exists then.
  void discardCachedProfile() {
    _cachedProfile = null;
    _forgetServerCopy();
    _pushWanted = false;
    _cachedDeviceId = null;
    _activeUserId = null;
    lastSyncError = null;
    syncState.value = ProfileSyncState.synced;
    profileUpdated.value = null;
  }

  /// Convenience: apply a partial update without needing the caller to
  /// hand back a full HealthProfile. Example:
  ///   await service.updateProfile((p) => p.copyWith(
  ///     lifestyle: p.lifestyle.copyWith(regularExercise: true),
  ///   ));
  ///
  /// Calls are serialized through the internal queue -- two call sites
  /// updating concurrently always land on top of each other, and both
  /// persist.
  Future<HealthProfile> updateProfile(
    HealthProfile Function(HealthProfile current) updater,
  ) {
    return _enqueue(() async {
      // Identity first: if the session changed since the cache was
      // populated (sign-in to another account, sign-out), the cache is
      // discarded here so an update can never land on top of a
      // previous account's snapshot.
      final userId = await _effectiveUserId();
      _ensureUserContext(userId);
      final loaded = _cachedProfile ?? await loadProfile();
      _ensureUserContext(loaded.userId);
      final current = _cachedProfile ?? loaded;
      return _save(current, updater(current));
    });
  }

  /// Appends one turn to the AI conversation log and saves. Kept as a
  /// dedicated method since this will be called frequently once the AI
  /// chat screen exists, and callers shouldn't need to hand-roll the
  /// list-append logic every time.
  Future<HealthProfile> appendConversationEntry(
    String role,
    String message, {
    String? sessionId,
  }) {
    return updateProfile((p) {
      final updatedLog = List<ConversationEntry>.from(p.conversationLog)
        ..add(
          ConversationEntry(
            timestamp: DateTime.now(),
            role: role,
            message: message,
            sessionId: sessionId,
          ),
        );
      return p.copyWith(conversationLog: updatedLog);
    });
  }

  /// Appends a new PCOS result to history (call this right after a
  /// successful /predict call in pcos_screen.dart) instead of only
  /// keeping the latest result in local widget state.
  Future<HealthProfile> appendPcosResult({
    required String prediction,
    required double pcosProbability,
    required String modelUsed,
  }) {
    return updateProfile((p) {
      final updatedHistory = List<PcosCheckResult>.from(p.pcosHistory)
        ..add(
          PcosCheckResult(
            date: DateTime.now(),
            prediction: prediction,
            pcosProbability: pcosProbability,
            modelUsed: modelUsed,
          ),
        );
      return p.copyWith(pcosHistory: updatedHistory);
    });
  }

  /// Appends a new eligibility-check result -- the conditions the user
  /// selected in Protection > My Plan > Eligibility tool, plus the
  /// per-method category results the check returned -- to the diary.
  /// Without this, running the eligibility tool never left a trace
  /// anywhere once the user navigated away from that screen.
  Future<HealthProfile> appendEligibilityCheck({
    required List<String> conditions,
    required List<EligibilityResultEntry> results,
  }) {
    return updateProfile((p) {
      final updatedHistory =
          List<EligibilityCheckResult>.from(p.eligibilityHistory)..add(
            EligibilityCheckResult(
              date: DateTime.now(),
              conditions: conditions,
              results: results,
            ),
          );
      return p.copyWith(eligibilityHistory: updatedHistory);
    });
  }

  // ---- Per-entry removal (delete buttons in the Health Diary timeline) ----
  //
  // Each takes the entry itself, not its place in the list: entries from
  // another phone can arrive while the "Delete this entry?" question is
  // open, and would shift every place. The deletion is remembered
  // ([SyncMarks.removed]), so no other phone can bring the entry back.

  List<T> _without<T>(
    List<T> entries,
    T entry,
    Map<String, dynamic> Function(T) toJson,
  ) {
    final target = jsonEncode(toJson(entry));
    final index = entries.indexWhere((e) => jsonEncode(toJson(e)) == target);
    return index < 0 ? entries : ([...entries]..removeAt(index));
  }

  /// Removes one saved PCOS check result from history.
  Future<HealthProfile> removePcosCheck(PcosCheckResult entry) {
    return updateProfile(
      (p) => p.copyWith(
        pcosHistory: _without(p.pcosHistory, entry, (e) => e.toJson()),
      ),
    );
  }

  /// Removes one logged contraception entry. "Current method" (shown in
  /// the Profile summary and used as AI context) is kept consistent with
  /// whatever history remains: the most recent surviving entry, or none.
  Future<HealthProfile> removeContraception(ContraceptionLogEntry entry) {
    return updateProfile((p) {
      final history = p.reproductiveHistory.contraceptionHistory;
      final updated = _without(history, entry, (e) => e.toJson());
      if (updated.length == history.length) return p;
      return p.copyWith(
        reproductiveHistory: p.reproductiveHistory.copyWith(
          contraceptionHistory: updated,
          currentContraceptionMethod: updated.lastOrNull?.method,
        ),
      );
    });
  }

  /// Removes one saved eligibility check.
  Future<HealthProfile> removeEligibilityCheck(EligibilityCheckResult entry) {
    return updateProfile(
      (p) => p.copyWith(
        eligibilityHistory: _without(
          p.eligibilityHistory,
          entry,
          (e) => e.toJson(),
        ),
      ),
    );
  }

  /// Removes one saved AI conversation turn.
  Future<HealthProfile> removeConversation(ConversationEntry entry) {
    return updateProfile(
      (p) => p.copyWith(
        conversationLog: _without(p.conversationLog, entry, (e) => e.toJson()),
      ),
    );
  }

  /// Removes one free-text journal entry the user wrote.
  Future<HealthProfile> removeDiaryEntry(DiaryEntry entry) {
    return updateProfile(
      (p) => p.copyWith(
        diaryEntries: _without(p.diaryEntries, entry, (e) => e.toJson()),
      ),
    );
  }

  Future<void> _cacheLocally(String userId, HealthProfile profile) async {
    final prefs = await HealthStore.getInstance();
    await prefs.setString(
      '$_localProfileKeyPrefix$userId',
      jsonEncode(profile.toJson()),
    );
  }

  Future<HealthProfile?> _loadFromCache(String userId) async {
    final prefs = await HealthStore.getInstance();
    final raw = prefs.getString('$_localProfileKeyPrefix$userId');
    if (raw == null) return null;
    try {
      final cached = HealthProfile.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      // Same integrity rule as backend fetches: a cache entry whose
      // stored user_id disagrees with the key it lives under is corrupt
      // (half-written upgrade, manual tampering) -- not served.
      if (cached.userId != userId) {
        debugPrint(
          'HealthProfileService: discarding cache entry with mismatched '
          'user id (${cached.userId} != $userId).',
        );
        return null;
      }
      return cached;
    } catch (e) {
      debugPrint('HealthProfileService: cached profile failed to parse: $e');
      return null;
    }
  }
}

/// What a download brought: the HTTP [status] (0 when there was no usable
/// answer), the [profile] if there is one, and the server's [version] of it.
class _Download {
  final int status;
  final HealthProfile? profile;
  final String? version;
  const _Download(this.status, {this.profile, this.version});
}

class _PushResult {
  final bool isOk;
  final String message;
  const _PushResult.ok() : isOk = true, message = '';
  const _PushResult.fail(this.message) : isOk = false;
}
