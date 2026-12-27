import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/cycle_data.dart';
import '../models/cycle_insights.dart';
import '../models/daily_log.dart';
import '../config/api_config.dart';
import '../config/disclosures.dart';
import '../services/api_error.dart';
import '../services/auth_session.dart';
import '../services/cycle_sync.dart';
import '../services/health_profile_service.dart';
import '../services/health_store.dart';

class CycleProvider extends ChangeNotifier {
  // No fabricated placeholder (task 3.2): an account without a stored
  // period start stays unset until the user picks one, and screens
  // prompt instead of showing invented day numbers.
  CycleData _cycleData = CycleData();

  bool _isLoaded = false;
  bool _remindersEnabled = true;

  // --- Auth / profile state ---
  bool _isLoggedIn = false;
  String _userName = '';
  String? _userId;
  String? _authToken;
  DateTime? _tokenExpiresAt;

  /// Set when /signin returns 403 needs_verification: the credentials
  /// were correct but the account's email hasn't been verified yet. The
  /// sign-in screen reads this to route to the verification-code screen.
  String? _emailNeedingVerification;

  // Accounts now live on the backend server (see /signup, /signin,
  // /reset_password) so they survive app reinstalls and work across
  // devices. Only the "remember me" flag + name are cached locally
  // below, purely so the splash screen can skip sign-in on relaunch.
  static const String _authBaseUrl = ApiConfig.baseUrl;

  Map<String, DailyLog> _dailyLogs = {};

  /// Every period start she has logged, oldest first. Predictions, the
  /// doctor report and the weekly insights read past periods from here:
  /// starts set on the Cycle Data screen, and those logged with older
  /// versions of the app, aren't flagged in the daily logs.
  List<DateTime> _periodStarts = [];

  DateTime? _selectedPeriodDate;

  CycleData get cycleData => _cycleData;
  bool get isLoaded => _isLoaded;
  Map<String, DailyLog> get dailyLogs => _dailyLogs;
  DateTime? get selectedPeriodDate => _selectedPeriodDate;

  // Task 3.2: derived cycle values are null while no period start is
  // recorded; screens guard on hasPeriodData and prompt instead.
  int? get currentCycleDay => _cycleData.getCurrentCycleDay();
  String? get currentPhase => _cycleData.getPhase();
  int? get daysUntilNextPeriod => _cycleData.daysUntilNextPeriod();
  int get cycleLength => _cycleData.cycleLength;
  int get periodDuration => _cycleData.periodDuration;

  /// Single source of truth lives on CycleData (task 3.1); screens
  /// read it through here instead of recomputing the formula.
  int get ovulationDay => _cycleData.ovulationDay;
  int? get daysUntilOvulation => _cycleData.daysUntilOvulation;

  /// Late-period state (task 3.3): the wrapped cycle day silently
  /// restarts once the period is due, so screens surface lateness
  /// through these instead.
  int? get daysSinceLastPeriodStart => _cycleData.daysSinceLastPeriodStart;
  bool get isLate => _cycleData.isLate;
  int get daysLate => _cycleData.daysLate;

  /// True once a period start is recorded; cycle math is only shown
  /// when this holds (task 3.2).
  bool get hasPeriodData => _cycleData.hasPeriodData;

  bool get remindersEnabled => _remindersEnabled;

  List<DateTime> get periodStarts => List.unmodifiable(_periodStarts);

  /// What the app has learned from her logged cycles (feature: predictions
  /// that learn). Cheap to compute, so it is derived on every read.
  CyclePrediction get prediction => CyclePrediction.fromStarts(_periodStarts);

  /// Gentle logging streak for the Home check-in card.
  LoggingStreak get streak =>
      LoggingStreak.fromLogs(_dailyLogs, DateTime.now());

  /// Expected next period start, null while no period date is set.
  /// Once a period is due or late this is today, never a past date.
  DateTime? get nextPeriodDate {
    final start = _cycleData.lastPeriodStart;
    if (start == null) return null;
    final due = DateTime(start.year, start.month, start.day + cycleLength);
    final today = DateTime.now();
    final t = DateTime(today.year, today.month, today.day);
    return due.isBefore(t) ? t : due;
  }

  bool get isLoggedIn => _isLoggedIn;
  String get userName => _userName;
  String? get userId => _userId;
  String? get authToken => _authToken;

  /// The email a fresh verification code should be sent to, set only
  /// right after a legitimate 403 needs_verification sign-in attempt.
  String? get emailNeedingVerification => _emailNeedingVerification;

  /// True once we have a token that isn't (as far as we know) expired
  /// yet. Callers that hit authenticated endpoints should check this
  /// before bothering to attach the Authorization header.
  bool get hasValidSession =>
      _authToken != null &&
      (_tokenExpiresAt == null || _tokenExpiresAt!.isAfter(DateTime.now()));

  CycleProvider() {
    HealthProfileService().profileUpdated.addListener(_onProfileUpdated);
    _loadData();
  }

  @override
  void dispose() {
    _disposed = true;
    HealthProfileService().profileUpdated.removeListener(_onProfileUpdated);
    super.dispose();
  }

  String _keyFor(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DailyLog getLogFor(DateTime date) {
    return _dailyLogs[_keyFor(date)] ?? DailyLog();
  }

  bool isSelectedDay(DateTime date) {
    if (_selectedPeriodDate == null) return false;
    return _isSameDay(_selectedPeriodDate!, date);
  }

  // ---- Per-account local cycle data (review task 1.1) -----------------
  //
  // The cycle keys used to be global, so a second account that signed
  // in saw the first account's logs. Now everything is stored as
  // `<key>:<accountUserId>`; the legacy unscoped copies written by
  // older app versions are migrated ONCE, into the FIRST account that
  // signs in after this change (never silently for later accounts).

  /// Every base key whose storage must be scoped to an account.
  static const List<String> _userScopedKeys = [
    'lastPeriodStart',
    'cycleLength',
    'periodDuration',
    'dailyLogs',
    'remindersEnabled',
    'userName',
    'periodStarts',
    'cycleSync',
  ];

  static const String _legacyMigratedMarker = 'cycleLegacyMigratedBy';

  String _scopedKey(String baseKey) =>
      (_userId == null || _userId!.isEmpty) ? baseKey : '$baseKey:$_userId';

  /// Copies any legacy unscoped cycle data to the signing-in account,
  /// exactly once (the first account only). Existing accounts that
  /// already carry scoped data are never touched, and later accounts
  /// cannot inherit someone else's leftover keys.
  Future<void> _migrateLegacyDataForUser(HealthStore prefs) async {
    if (_userId == null || _userId!.isEmpty) return;
    if (prefs.getString(_legacyMigratedMarker) != null) return;
    final anyScoped = _userScopedKeys.any(
      (k) => prefs.containsKey('$k:$_userId'),
    );
    if (anyScoped) return;

    var copied = false;
    Future<void> copyInt(String key) async {
      final v = prefs.getInt(key);
      if (v != null) {
        await prefs.setInt('$key:$_userId', v);
        copied = true;
      }
    }

    Future<void> copyString(String key) async {
      final v = prefs.getString(key);
      if (v != null) {
        await prefs.setString('$key:$_userId', v);
        copied = true;
      }
    }

    Future<void> copyBool(String key) async {
      final v = prefs.getBool(key);
      if (v != null) {
        await prefs.setBool('$key:$_userId', v);
        copied = true;
      }
    }

    await copyInt('lastPeriodStart');
    await copyInt('cycleLength');
    await copyInt('periodDuration');
    await copyString('dailyLogs');
    await copyString('periodStarts');
    await copyString('cycleSync');
    await copyBool('remindersEnabled');
    await copyString('userName');
    if (copied) {
      // Blob marker records WHICH account inherited the legacy data, so
      // it can be the cleanup target on "remove data" logouts too.
      await prefs.setString(_legacyMigratedMarker, _userId!);
    }
  }

  /// Re-reads the signed-in user's scoped data into memory (called
  /// right after a sign-in/migration so the UI reflects the new
  /// account immediately). Deliberately resets to blank whenever the
  /// account has nothing stored -- in-memory data that existed before
  /// the sign-in belongs to the previous identity, never to this one.
  Future<void> _reloadPerUserData(HealthStore prefs) async {
    final lastPeriodMillis = prefs.getInt(_scopedKey('lastPeriodStart'));
    if (lastPeriodMillis != null) {
      _cycleData = CycleData(
        lastPeriodStart: DateTime.fromMillisecondsSinceEpoch(lastPeriodMillis),
        cycleLength: prefs.getInt(_scopedKey('cycleLength')) ?? 28,
        periodDuration: prefs.getInt(_scopedKey('periodDuration')) ?? 5,
      );
      _selectedPeriodDate = _cycleData.lastPeriodStart;
    } else {
      // Fresh account, no stored dates: blank state, never the
      // previous account's or the signed-out session's data.
      // (Task 3.2: blank means no period date at all.)
      _cycleData = CycleData();
      _selectedPeriodDate = null;
    }

    final logsJson = prefs.getString(_scopedKey('dailyLogs'));
    _dailyLogs = _decodeLogs(logsJson);

    _remindersEnabled = prefs.getBool(_scopedKey('remindersEnabled')) ?? true;
    _periodStarts = _decodeStarts(prefs.getString(_scopedKey('periodStarts')));
    _seedPeriodStarts();
    _loadRecord(prefs.getString(_scopedKey('cycleSync')));
    _repairFutureStart();
  }

  /// Reads the saved daily logs. A day that can't be read is skipped, so
  /// one damaged entry never costs her the rest of her history.
  static Map<String, DailyLog> _decodeLogs(String? raw) {
    if (raw == null) return {};
    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
    final logs = <String, DailyLog>{};
    decoded.forEach((day, value) {
      try {
        logs[day] = DailyLog.fromJson(value as Map<String, dynamic>);
      } catch (_) {
        debugPrint('CycleProvider: skipped an unreadable daily log.');
      }
    });
    return logs;
  }

  static List<DateTime> _decodeStarts(String? raw) {
    if (raw == null) return [];
    try {
      final list = (jsonDecode(raw) as List).cast<String>();
      return list.map(DateTime.parse).toList()..sort();
    } catch (_) {
      return [];
    }
  }

  /// Older saves have no start history: seed it from what they do have
  /// (the current start plus any day still flagged as a period day), so
  /// existing users don't start learning from zero.
  void _seedPeriodStarts() {
    if (_periodStarts.isNotEmpty) return;
    final seeds = <DateTime>{};
    final start = _cycleData.lastPeriodStart;
    if (start != null) seeds.add(DateTime(start.year, start.month, start.day));
    _dailyLogs.forEach((key, log) {
      if (!log.isPeriodDay) return;
      final d = DateTime.tryParse(key);
      if (d != null) seeds.add(d);
    });
    _periodStarts = seeds.toList()..sort();
  }

  /// Older builds turned any tap on Home's week strip into the "last
  /// period start", future days included. A start after today breaks
  /// every prediction, so drop future starts and fall back to the latest
  /// real one. Daily logs are left untouched.
  void _repairFutureStart() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = _cycleData.lastPeriodStart;
    final futureStart = start != null && start.isAfter(today);
    final hadFuture = _periodStarts.any((d) => d.isAfter(today));
    if (!futureStart && !hadFuture) return;
    _periodStarts.removeWhere((d) => d.isAfter(today));
    if (futureStart) {
      _cycleData.lastPeriodStart = _periodStarts.isEmpty
          ? null
          : _periodStarts.last;
      _selectedPeriodDate = _cycleData.lastPeriodStart;
      _saveCycleData();
    }
    _savePeriodStarts();
  }

  // ---- Period dates on the server --------------------------------------

  /// When each date and setting was last changed; see cycle_sync.dart.
  CycleRecord _record = CycleRecord();

  /// Whose [_record] it is. While someone signs in, the previous person's
  /// is still loaded for a moment and must not be sent.
  String? _recordUserId;

  Future<void>? _syncing;
  bool _syncAgain = false;
  bool _syncPaused = false;
  bool _disposed = false;

  /// The account known to have accepted a data notice that covers period
  /// dates, and which edition of it.
  String? _consentedUserId;
  int _consentedVersion = 0;

  /// Compares the app's current dates, settings and logs with the record.
  bool _noteChanges(DateTime? now) {
    final dates = _record.note(
      marked: _periodStarts.map(_keyFor).toSet(),
      cycleLength: _cycleData.cycleLength
          .clamp(_minCycleLength, _maxCycleLength)
          .toInt(),
      periodLength: _cycleData.periodDuration
          .clamp(_minPeriodDuration, _maxPeriodDuration)
          .toInt(),
      now: now,
    );
    final logs = _record.noteLogs(_dailyLogs, now: now);
    return dates || logs;
  }

  void _loadRecord(String? raw) {
    _record = CycleRecord.decode(raw);
    _recordUserId = _userId;
    if (_noteChanges(null)) _saveRecord();
    // Bring back any day the saved logs have lost.
    if (_record.writeLogs(_dailyLogs)) _saveDailyLogs();
  }

  Future<void> _saveRecord() async {
    // Read both now: she may sign out while the storage opens.
    final key = _scopedKey('cycleSync');
    final value = _record.encode();
    final prefs = await HealthStore.getInstance();
    await prefs.setString(key, value);
  }

  /// Called on every save of the period dates, cycle settings or logs.
  void _trackChanges() {
    if (!_noteChanges(DateTime.now())) return;
    _saveRecord();
    unawaited(syncPeriodDates());
  }

  void _onProfileUpdated() {
    final profile = HealthProfileService().profileUpdated.value;
    if (profile == null || profile.userId != _userId) return;
    if (_consentedUserId == _userId && _consentedVersion >= kConsentVersion) {
      return;
    }
    // She has just accepted the notice, here or on another phone.
    if (profile.privacySettings.hasCurrentConsent) {
      _consentedUserId = null; // look again
      unawaited(syncPeriodDates());
    }
  }

  /// Sends new changes to her account and picks up those made on another
  /// phone. Does nothing while signed out, and nothing is sent before she
  /// has accepted a notice that says so: period dates need the notice of
  /// [kConsentVersionPeriodDates], daily logs the current one. Never
  /// throws: if the server can't be reached, everything stays on the phone
  /// and is sent at the next change or the next time the app opens.
  Future<void> syncPeriodDates() {
    final running = _syncing;
    if (running != null) {
      _syncAgain = true;
      return running;
    }
    // Braces matter: the callback must not return a future to wait for.
    return _syncing = _runSync().whenComplete(() {
      _syncing = null;
    });
  }

  Future<void> _runSync() async {
    do {
      _syncAgain = false;
      try {
        await _syncOnce();
      } catch (e) {
        debugPrint('Period date sync error: $e');
      }
    } while (_syncAgain);
  }

  Future<void> _syncOnce() async {
    final userId = _userId;
    bool stillHere() =>
        !_disposed &&
        !_syncPaused &&
        _userId == userId &&
        _recordUserId == userId &&
        AuthSession.isValid &&
        AuthSession.userId == userId;
    if (!_isLoaded || userId == null || userId.isEmpty || !stillHere()) return;

    if (_consentedUserId != userId) {
      final profile = await HealthProfileService().loadProfile();
      if (!stillHere() || profile.userId != userId) return;
      final privacy = profile.privacySettings;
      if (privacy.consentAcceptedAt == null ||
          privacy.consentVersion < kConsentVersionPeriodDates) {
        return;
      }
      _consentedUserId = userId;
      _consentedVersion = privacy.consentVersion;
    }

    final withLogs = _consentedVersion >= kConsentVersion;
    final sent = _record.copy();
    final remote = await CycleSyncApi.exchange(sent, withLogs: withLogs);
    if (remote == null || !stillHere()) return;
    _applyRemote(remote, sent, withLogs: withLogs);
  }

  void _applyRemote(
    CycleRecord remote,
    CycleRecord sent, {
    required bool withLogs,
  }) {
    final now = DateTime.now();
    final before = _record.marked;
    final changedMeanwhile = _record.datesDifferFrom(sent);
    _record.adopt(remote, sent, _keyFor(now));
    _record.dirty = changedMeanwhile;
    _record.dropDoubles(
      _record.marked.difference(before),
      _sameCycleWindow,
      now,
    );
    final marked = _record.marked;
    final datesChanged = !setEquals(marked, before);
    final length = _record.cycleLength?.value ?? _cycleData.cycleLength;
    final duration = _record.periodLength?.value ?? _cycleData.periodDuration;
    final settingsChanged =
        length != _cycleData.cycleLength ||
        duration != _cycleData.periodDuration;
    // An older server doesn't store logs: they stay pending for later.
    final logsStored = withLogs && remote.carriesLogs;
    if (logsStored) _record.adoptLogs(remote, sent);
    final logsChanged = logsStored && _record.writeLogs(_dailyLogs);
    _saveRecord();
    if (_record.dirty || (logsStored && _record.pendingLogs.isNotEmpty)) {
      _syncAgain = true;
    }
    if (logsChanged) _saveDailyLogs();
    if (!datesChanged && !settingsChanged) {
      if (logsChanged) notifyListeners();
      return;
    }

    _cycleData.cycleLength = length;
    _cycleData.periodDuration = duration;
    if (datesChanged) {
      for (final day in before.difference(marked)) {
        _dailyLogs[day]?.isPeriodDay = false;
      }
      _periodStarts = marked.map(DateTime.parse).toList()..sort();
      _savePeriodStarts();
      _saveDailyLogs();
      _useLatestStart();
      // A length set on any phone is kept; without one, learn it from the
      // combined dates.
      if (_record.cycleLength == null) _applyLearnedLength();
    } else {
      _saveCycleData();
    }
    notifyListeners();
  }

  /// Before "delete my data" or "delete my account": stops syncing and
  /// waits for a running upload, which could otherwise arrive after the
  /// delete and put the dates back. [logout] ends the pause.
  Future<void> pausePeriodSync() async {
    _syncPaused = true;
    await _syncing;
  }

  /// The delete didn't go through, so carry on as before.
  void resumePeriodSync() {
    _syncPaused = false;
    unawaited(syncPeriodDates());
  }

  Future<void> _savePeriodStarts() async {
    _trackChanges();
    final prefs = await HealthStore.getInstance();
    await prefs.setString(
      _scopedKey('periodStarts'),
      jsonEncode(_periodStarts.map(_keyFor).toList()),
    );
  }

  /// A start within this many days of an existing one is treated as a
  /// correction of that period, not a new cycle.
  static const int _sameCycleWindow = 10;

  void _recordPeriodStart(DateTime day) {
    bool corrected(DateTime d) =>
        (d.difference(day).inHours / 24).round().abs() < _sameCycleWindow;
    for (final d in _periodStarts.where(corrected)) {
      if (!_isSameDay(d, day)) _dailyLogs[_keyFor(d)]?.isPeriodDay = false;
    }
    _periodStarts.removeWhere(corrected);
    _periodStarts.add(day);
    _periodStarts.sort();
    _savePeriodStarts();
    _applyLearnedLength();
  }

  void _forgetPeriodStart(DateTime day) {
    _periodStarts.removeWhere((d) => _isSameDay(d, day));
    _savePeriodStarts();
    _useLatestStart();
    _applyLearnedLength();
  }

  /// The current cycle counts from the latest start she has logged.
  void _useLatestStart() {
    final latest = _periodStarts.isEmpty ? null : _periodStarts.last;
    _cycleData.lastPeriodStart = latest;
    _selectedPeriodDate = latest;
    _saveCycleData();
  }

  /// Once enough cycles are logged, her real average replaces the
  /// typed-in cycle length, so every screen's math (calendar, phases,
  /// next period, reminders) improves without any extra step. A manual
  /// change on the Cycle Data screen still works; the next logged
  /// period re-learns.
  void _applyLearnedLength() {
    final p = prediction;
    if (!p.isLearned) return;
    final learned = p.learnedLength!
        .clamp(_minCycleLength, _maxCycleLength)
        .toInt();
    if (learned == _cycleData.cycleLength) return;
    updateCycleLength(learned);
  }

  Future<void> _loadData() async {
    final prefs = await HealthStore.getInstance();

    // Restore auth state FIRST: per-user data reads below need the
    // signed-in account id to pick the right scoped keys.
    // Secrets live behind AuthSession -> SecureStore (Android Keystore /
    // iOS Keychain), never plain SharedPreferences; SecureStore also
    // migrates legacy plain-text copies on first read. An expired
    // stored token is treated as signed out and wiped right there, so
    // the app can't boot holding a dead session.
    await AuthSession.ensureLoaded();
    _userId = AuthSession.userId;
    _authToken = AuthSession.token;
    _tokenExpiresAt = AuthSession.expiresAt;
    _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    // "Logged in" must mean "has a usable session". Otherwise Splash
    // would route to Home while authenticated calls fail with 401.
    if (_isLoggedIn && !hasValidSession) {
      _isLoggedIn = false;
      await prefs.setBool('isLoggedIn', false);
    }

    // An account created on this device whose email isn't verified yet:
    // Splash sends the user back to the code screen instead of Sign In.
    _emailNeedingVerification = _isLoggedIn
        ? null
        : prefs.getString(_pendingVerificationEmailKey);

    // One-time inheritance of pre-accounts data for a restored session:
    // the first account that appears after this change claims the
    // legacy unscoped copies (login() handles the sign-in path).
    if (_isLoggedIn && _userId != null && _userId!.isNotEmpty) {
      await _migrateLegacyDataForUser(prefs);
    }

    final signedIn = _isLoggedIn && _userId != null && _userId!.isNotEmpty;
    final legacyClaimed = prefs.getString(_legacyMigratedMarker) != null;

    /// Scoped-first key lookup. Anonymous usage keeps the bare key;
    /// signed-in usage prefers `<key>:<userId>` and only falls back to
    /// the legacy key while NO account has yet claimed it (after that,
    /// missing scoped data must mean defaults, never another
    /// account's/anonymous leftovers).
    String keyFor(String base) {
      if (!signedIn) return base;
      final scoped = '$base:$_userId';
      if (prefs.containsKey(scoped)) return scoped;
      return legacyClaimed ? scoped : base;
    }

    final lastPeriodMillis = prefs.getInt(keyFor('lastPeriodStart'));
    final cycleLength = prefs.getInt(keyFor('cycleLength'));
    final periodDuration = prefs.getInt(keyFor('periodDuration'));

    if (lastPeriodMillis != null) {
      _cycleData = CycleData(
        lastPeriodStart: DateTime.fromMillisecondsSinceEpoch(lastPeriodMillis),
        cycleLength: cycleLength ?? 28,
        periodDuration: periodDuration ?? 5,
      );
      _selectedPeriodDate = _cycleData.lastPeriodStart;
    }

    final logsJson = prefs.getString(keyFor('dailyLogs'));
    _dailyLogs = _decodeLogs(logsJson);

    _remindersEnabled = prefs.getBool(keyFor('remindersEnabled')) ?? true;
    _userName = prefs.getString(keyFor('userName')) ?? '';
    _periodStarts = _decodeStarts(prefs.getString(keyFor('periodStarts')));
    _seedPeriodStarts();
    _loadRecord(prefs.getString(keyFor('cycleSync')));
    _repairFutureStart();

    _isLoaded = true;
    notifyListeners();
    unawaited(syncPeriodDates());
  }

  void toggleReminders(bool value) async {
    _remindersEnabled = value;
    notifyListeners();
    final prefs = await HealthStore.getInstance();
    // Scoped per account (falls back to the bare key when signed out).
    await prefs.setBool(_scopedKey('remindersEnabled'), value);
  }

  /// Call on successful sign in / sign up. Persists the logged-in flag,
  /// the name, and -- when the server returned one -- the account's
  /// opaque user id + session token, so authenticated endpoints
  /// (profile sync, AI chat) can attach a valid Authorization header.
  Future<void> login(
    String name, {
    String? userId,
    String? token,
    DateTime? tokenExpiresAt,
  }) async {
    _isLoggedIn = true;
    _userName = name;
    if (userId != null) _userId = userId;
    if (token != null) _authToken = token;
    if (tokenExpiresAt != null) _tokenExpiresAt = tokenExpiresAt;
    _emailNeedingVerification = null;
    notifyListeners();

    final prefs = await HealthStore.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.remove(_pendingVerificationEmailKey);
    // Secrets go through the shared AuthSession accessor, which keeps
    // its in-memory mirror AND the encrypted store (Android Keystore /
    // iOS Keychain) in sync, never plain SharedPreferences.
    await AuthSession.update(
      userId: userId,
      token: token,
      expiresAt: tokenExpiresAt,
    );
    // Re-derive from the accessor: whatever identity is now established
    // decides which scoped keys the reload below reads.
    _userId = AuthSession.userId;

    // One-time inheritance of pre-accounts data (first account only),
    // then load THIS account's cycle state into memory so the UI
    // immediately reflects the freshly signed-in account (second
    // accounts get defaults, never the previous account's data).
    await _migrateLegacyDataForUser(prefs);
    await prefs.setString(_scopedKey('userName'), name);
    await _reloadPerUserData(prefs);

    // Drop any legacy plain-text copies left by older versions.
    await prefs.remove('authUserId');
    await prefs.remove('authToken');
    await prefs.remove('authTokenExpiresAt');

    // The reload above swapped the visible cycle state to the new
    // account's -- make sure the UI hears about that too, not just the
    // initial identity flip notified at the top.
    notifyListeners();
    unawaited(syncPeriodDates());
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  static const String _pendingVerificationEmailKey = 'pendingVerificationEmail';

  /// Records (or clears, with null) the email of an account that exists
  /// but must verify its email before it can sign in. Persisted so a
  /// relaunch mid-verification returns to the code screen.
  Future<void> _setEmailNeedingVerification(String? email) async {
    _emailNeedingVerification = email;
    final prefs = await HealthStore.getInstance();
    if (email == null) {
      await prefs.remove(_pendingVerificationEmailKey);
    } else {
      await prefs.setString(_pendingVerificationEmailKey, email);
    }
  }

  /// Abandons a pending verification (e.g. "back" from the code screen
  /// to Sign In) so the next launch doesn't reopen the code screen.
  Future<void> cancelPendingVerification() =>
      _setEmailNeedingVerification(null);

  /// Creates a new, UNVERIFIED account on the server. Returns null on
  /// success, or an error message string on failure (e.g. email already
  /// taken, or no internet connection).
  ///
  /// Success does NOT sign the user in: the server issues no session
  /// until the emailed code is confirmed, so the user only counts as
  /// logged in once [confirmVerificationCode] succeeds. The email is
  /// recorded in [emailNeedingVerification] for the code screen.
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_authBaseUrl/signup'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': _normalizeEmail(email),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final body = jsonDecode(response.body);

      if (response.statusCode != 200) {
        // `detail` is user-facing only as a plain string; FastAPI
        // validation errors arrive as a list, whose toString() is a
        // dump.
        return body['detail'] is String
            ? body['detail'] as String
            : 'Something went wrong. Please try again.';
      }

      await _setEmailNeedingVerification(_normalizeEmail(email));
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('signUp error: $e');
      return ApiError.friendly(e);
    }
  }

  /// Validates credentials against the server. Returns null on success,
  /// or an error message string on failure.
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    // Forget any earlier attempt's pending email, so a later failure
    // (e.g. a wrong password) can't be mistaken for needs_verification.
    await _setEmailNeedingVerification(null);
    try {
      final response = await http
          .post(
            Uri.parse('$_authBaseUrl/signin'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': _normalizeEmail(email),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final body = jsonDecode(response.body);

      // 403 + needs_verification: credentials are correct but the email
      // was never verified. Stash the email so the sign-in screen can
      // route to the verification-code screen instead of Home.
      if (response.statusCode == 403 && body['needs_verification'] == true) {
        await _setEmailNeedingVerification(_normalizeEmail(email));
        return body['detail'] is String
            ? body['detail'] as String
            : 'Please verify your email first.';
      }

      if (response.statusCode != 200) {
        return body['detail'] is String
            ? body['detail'] as String
            : 'Something went wrong. Please try again.';
      }

      await login(
        body['name'] ?? '',
        userId: body['user_id']?.toString(),
        token: body['token'] as String?,
        tokenExpiresAt: body['expires_at'] != null
            ? DateTime.tryParse(body['expires_at'] as String)
            : null,
      );
      return null;
    } catch (e) {
      debugPrint('signIn error: $e');
      return ApiError.friendly(e);
    }
  }

  /// Asks the server to email a 6-digit verification code. Used by the
  /// verification screen after signup ('signup') and by the password
  /// reset flow ('reset'). Returns (error, devCode): error is null on
  /// success, and devCode is only ever non-null in LOCAL DEV when the
  /// server has no SMTP credentials configured -- the code is shown on
  /// screen and printed to the server console instead of emailed, so the
  /// flow stays testable without a real inbox.
  Future<({String? error, String? devCode})> requestVerificationCode({
    required String email,
    required String purpose, // 'signup' or 'reset'
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_authBaseUrl/verify_email/request'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': _normalizeEmail(email),
              'purpose': purpose,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final body = jsonDecode(response.body);
      if (response.statusCode != 200) {
        return (
          error: body['detail'] is String
              ? body['detail'] as String
              : 'Something went wrong. Please try again.',
          devCode: null,
        );
      }
      return (
        error: null,
        devCode: body['dev_code'] is String ? body['dev_code'] as String : null,
      );
    } catch (e) {
      debugPrint('requestVerificationCode error: $e');
      return (error: ApiError.friendly(e), devCode: null);
    }
  }

  /// Confirms a 6-digit code. For purpose 'signup' the server marks the
  /// email verified and returns the account's first session token, so a
  /// successful confirm immediately signs the user in. Returns null on
  /// success, or an error message on failure.
  ///
  /// [password] is the one she signed up with, when the app still knows
  /// it. The server stores it now that the code proves the email is hers,
  /// in case someone else signed up with her address in between.
  Future<String?> confirmVerificationCode({
    required String email,
    required String purpose, // 'signup' or 'reset'
    required String code,
    String? password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_authBaseUrl/verify_email/confirm'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': _normalizeEmail(email),
              'purpose': purpose,
              'code': code.trim(),
              'password': ?password,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final body = jsonDecode(response.body);
      if (response.statusCode != 200) {
        return body['detail'] is String
            ? body['detail'] as String
            : 'That code is invalid. Please try again.';
      }

      if (purpose == 'signup') {
        // Only now does the user count as logged in: the confirm
        // response carries the account's first session token.
        await login(
          body['name'] ?? '',
          userId: body['user_id']?.toString(),
          token: body['token'] as String?,
          tokenExpiresAt: body['expires_at'] != null
              ? DateTime.tryParse(body['expires_at'] as String)
              : null,
        );
      }
      return null;
    } catch (e) {
      debugPrint('confirmVerificationCode error: $e');
      return ApiError.friendly(e);
    }
  }

  /// Sets a new password for an existing account -- but ONLY after the
  /// emailed 6-digit code proves the caller controls that email. Request
  /// the code first via requestVerificationCode(purpose: 'reset'), then
  /// call this with the code from the email. Returns null on success, or
  /// an error message on failure.
  Future<String?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_authBaseUrl/reset_password'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': _normalizeEmail(email),
              'code': code.trim(),
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        return body['detail'] is String
            ? body['detail'] as String
            : 'Something went wrong. Please try again.';
      }

      return null;
    } catch (e) {
      debugPrint('resetPassword error: $e');
      return ApiError.friendly(e);
    }
  }

  /// Drops the local session (flag + token) without contacting the server.
  /// Used when the app already knows the session is unusable (no token,
  /// expired, or rejected with a 401) so the user can sign in again cleanly.
  Future<void> clearSession() async {
    _isLoggedIn = false;
    _userId = null;
    _authToken = null;
    _tokenExpiresAt = null;
    _emailNeedingVerification = null;
    notifyListeners();

    final prefs = await HealthStore.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove(_pendingVerificationEmailKey);
    // Wipes AuthSession's memory mirror and the encrypted store (and any
    // legacy plain-text copies) in one place.
    await AuthSession.clear();
  }

  /// Call from the Settings logout button. Clears the flag so Splash
  /// routes back to Sign In next launch, keeps cycle/log data intact by
  /// default, and -- when [removeData] is true -- additionally erases
  /// this account's locally stored cycle data (plus the legacy unscoped
  /// copies some first account inherited them from), the profile sync
  /// caches, and resets the in-memory cycle state to blank.
  /// Also best-effort invalidates the session token server-side and
  /// clears it locally so no stale Authorization header lingers around.
  Future<void> logout({bool removeData = false}) async {
    final tokenToInvalidate = _authToken;
    // Remember WHICH account is leaving before the identity is cleared,
    // so "remove data" can target its scoped keys.
    final removedUserId = _userId;

    _isLoggedIn = false;
    _userId = null;
    _authToken = null;
    _tokenExpiresAt = null;
    _emailNeedingVerification = null;
    notifyListeners();

    final prefs = await HealthStore.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove(_pendingVerificationEmailKey);

    if (removeData) {
      // "Remove cycle data & log out": wipe scoped keys for this
      // account, the legacy unscoped copies (which the first signed-in
      // account inherited its data from, and which anonymous use
      // writes to), and the once-only migration marker so nothing
      // re-inherits from now-erased data.
      for (final base in _userScopedKeys) {
        if (removedUserId != null && removedUserId.isNotEmpty) {
          await prefs.remove('$base:$removedUserId');
        }
        await prefs.remove(base);
      }
      await prefs.remove(_legacyMigratedMarker);
      // Profile-sync caches for every identity on this device, so the
      // removed account's cache can never resurface its data after a
      // "remove" logout (accounts re-fetch their remote copy on sign-in).
      for (final key in prefs.getKeys().toList()) {
        if (key.startsWith('health_profile_cache_') ||
            key.startsWith(HealthProfileService.unsentKeyPrefix) ||
            key.startsWith('weekly_insights_')) {
          await prefs.remove(key);
        }
      }
      // In-memory: blank cycle state so no removed data lingers on
      // screen behind the sign-in navigation.
      _cycleData = CycleData();
      _selectedPeriodDate = null;
      _dailyLogs = {};
      _periodStarts = [];
      _record = CycleRecord();
      _remindersEnabled = true;
      _userName = '';
      HealthProfileService().discardCachedProfile();
      // The identity flip was notified above; notify again so the UI
      // repaints with the blanked state.
      notifyListeners();
    }

    // Single source of truth: AuthSession wipes its memory mirror AND
    // the encrypted store (plus legacy plain-text copies).
    await AuthSession.clear();
    _syncPaused = false;
    _consentedUserId = null;

    if (tokenToInvalidate != null) {
      try {
        await http
            .post(
              Uri.parse('$_authBaseUrl/logout'),
              headers: {'Authorization': 'Bearer $tokenToInvalidate'},
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Best-effort only -- the local session is already cleared
        // above regardless of whether this network call succeeds.
      }
    }
  }

  void updateUserName(String name) async {
    _userName = name;
    notifyListeners();
    final prefs = await HealthStore.getInstance();
    // Scoped per account (falls back to the bare key when signed out).
    await prefs.setString(_scopedKey('userName'), name);
  }

  Future<void> _saveCycleData() async {
    _trackChanges();
    final prefs = await HealthStore.getInstance();
    // Scoped per account (falls back to the bare key when signed out),
    // so a second account signing in never reads the first one's dates.
    // Task 3.2: an unset period start removes the key instead of
    // persisting a placeholder, so the load path reads it back as unset.
    final start = _cycleData.lastPeriodStart;
    if (start != null) {
      await prefs.setInt(
        _scopedKey('lastPeriodStart'),
        start.millisecondsSinceEpoch,
      );
    } else {
      await prefs.remove(_scopedKey('lastPeriodStart'));
    }
    await prefs.setInt(_scopedKey('cycleLength'), _cycleData.cycleLength);
    await prefs.setInt(_scopedKey('periodDuration'), _cycleData.periodDuration);
  }

  Future<void> _saveDailyLogs() async {
    _trackChanges();
    final prefs = await HealthStore.getInstance();
    final Map<String, dynamic> encoded = _dailyLogs.map(
      (key, value) => MapEntry(key, value.toJson()),
    );
    // Scoped per account (falls back to the bare key when signed out).
    await prefs.setString(_scopedKey('dailyLogs'), jsonEncode(encoded));
  }

  /// Sets when her LAST period started, so any later start on record was
  /// a mistake and is dropped.
  void updateLastPeriodStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    for (final d in _periodStarts.where((d) => d.isAfter(day))) {
      _dailyLogs[_keyFor(d)]?.isPeriodDay = false;
    }
    _periodStarts.removeWhere((d) => d.isAfter(day));
    _recordPeriodStart(day);
    _useLatestStart();
    _saveDailyLogs();
    notifyListeners();
  }

  /// Bounds the Cycle Data screen already enforces with its steppers
  /// (21–45 days length, 2–10 days duration). Enforced here too so the
  /// single write point can't store values the UI would reject (task
  /// 3.5). Whether these bounds are clinically right is an owner
  /// question -- docs/OPEN_QUESTIONS.md §4.
  static const int _minCycleLength = 21;
  static const int _maxCycleLength = 45;
  static const int _minPeriodDuration = 2;
  static const int _maxPeriodDuration = 10;

  void updateCycleLength(int length) {
    final clamped = length.clamp(_minCycleLength, _maxCycleLength).toInt();
    _cycleData.cycleLength = clamped;
    _saveCycleData();
    _mirrorCycleLengthToProfile(clamped);
    notifyListeners();
  }

  void updatePeriodDuration(int duration) {
    _cycleData.periodDuration = duration
        .clamp(_minPeriodDuration, _maxPeriodDuration)
        .toInt();
    _saveCycleData();
    notifyListeners();
  }

  /// Task 3.6: the profile's `ReproductiveHistory.cycleLengthDays` (the
  /// copy the Health Diary shows and the PCOS form pre-fills) is a
  /// WRITTEN COPY of the tracker's setting, never an independent
  /// source. Every tracker change re-asserts it here, so the calendar
  /// math and the profile views can't silently disagree. The PCOS form
  /// still writes its own value into the profile copy (it feeds ML
  /// features); the next tracker edit re-mirrors over it.
  void _mirrorCycleLengthToProfile(int length) {
    final service = HealthProfileService();
    if (service.profileUpdated.value?.reproductiveHistory.cycleLengthDays ==
        length) {
      return;
    }
    unawaited(
      service.updateProfile(
        (p) => p.copyWith(
          reproductiveHistory: p.reproductiveHistory.copyWith(
            cycleLengthDays: length,
          ),
        ),
      ),
    );
  }

  /// Adds an earlier period start to the history the predictions learn
  /// from, without moving the current cycle. A date newer than the
  /// current start becomes the current start.
  void addPastPeriodStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final current = _cycleData.lastPeriodStart;
    if (current == null ||
        day.isAfter(current) ||
        (current.difference(day).inHours / 24).round() < _sameCycleWindow) {
      updateLastPeriodStart(day);
      return;
    }
    _recordPeriodStart(day);
    notifyListeners();
  }

  void logPeriodStartToday() {
    selectPeriodDate(DateTime.now());
  }

  /// True when [date] is recorded as the first day of a period.
  bool isPeriodStart(DateTime date) =>
      _periodStarts.any((d) => _isSameDay(d, date));

  /// Marks [date] as the first day of a period, or un-marks it when it
  /// already is one. The current cycle always counts from the latest
  /// start, so filling in an older period doesn't move it back.
  void selectPeriodDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);

    if (isPeriodStart(normalized)) {
      _dailyLogs[_keyFor(normalized)]?.isPeriodDay = false;
      _forgetPeriodStart(normalized);
    } else {
      final newKey = _keyFor(normalized);
      final existing = _dailyLogs[newKey] ?? DailyLog();
      existing.isPeriodDay = true;
      _dailyLogs[newKey] = existing;
      _recordPeriodStart(normalized);
      _useLatestStart();
    }

    _saveDailyLogs();
    notifyListeners();
  }

  void logMood(DateTime date, String mood) {
    final key = _keyFor(date);
    final existing = _dailyLogs[key] ?? DailyLog();
    existing.mood = mood;
    _dailyLogs[key] = existing;
    _saveDailyLogs();
    notifyListeners();
  }

  void logSymptoms(DateTime date, List<String> symptoms) {
    final key = _keyFor(date);
    final existing = _dailyLogs[key] ?? DailyLog();
    existing.symptoms = symptoms;
    _dailyLogs[key] = existing;
    _saveDailyLogs();
    notifyListeners();
  }

  void logFlowIntensity(DateTime date, String intensity) {
    final key = _keyFor(date);
    final existing = _dailyLogs[key] ?? DailyLog();
    existing.flowIntensity = intensity;
    _dailyLogs[key] = existing;
    _saveDailyLogs();
    notifyListeners();
  }

  /// Removes one logged field from a day (used by the Health Diary
  /// timeline's per-entry delete button). `field` is exactly one of
  /// 'period', 'mood', or 'symptoms'. Once a day's log ends up completely
  /// empty it is dropped from the map entirely.
  void clearCycleField(DateTime date, String field) {
    final key = _keyFor(DateTime(date.year, date.month, date.day));
    final existing = _dailyLogs[key];
    if (existing == null) return;

    switch (field) {
      case 'period':
        existing.isPeriodDay = false;
        existing.flowIntensity = null;
        // Same as un-marking the day in the cycle calendar.
        if (isPeriodStart(date)) _forgetPeriodStart(date);
        break;
      case 'mood':
        existing.mood = null;
        break;
      case 'symptoms':
        existing.symptoms = [];
        break;
    }

    final isEmptyLog =
        existing.isPeriodDay != true &&
        (existing.flowIntensity == null || existing.flowIntensity!.isEmpty) &&
        (existing.mood == null || existing.mood!.isEmpty) &&
        existing.symptoms.isEmpty;
    if (isEmptyLog) {
      _dailyLogs.remove(key);
    }

    _saveDailyLogs();
    notifyListeners();
  }
}
