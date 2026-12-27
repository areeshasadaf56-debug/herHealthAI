/// Combines two copies of the same person's [HealthProfile], so entries
/// written on two phones are all kept instead of one phone overwriting
/// the other. Used by health_profile_service.dart; no I/O in here.
///
///  * Lists (diary, chats, PCOS checks...): every entry from both copies is
///    kept. An entry is only gone if it was deleted, which is remembered
///    in [SyncMarks.removed]. Merely missing from one copy means that
///    phone hasn't seen it yet.
///  * Single values (age, notes, a privacy switch...): the newest change to
///    EACH value wins, using the times in [SyncMarks.changed].
///
/// The result is the same whichever copy comes first, so all phones end
/// up with the same profile.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import '../models/health_profile.dart';

const _chats = 'conversation_log';

const _sections = [
  'demographics',
  'lifestyle',
  'reproductive_history',
  'mental_health',
  'privacy_settings',
];

/// Consent is only ever given, never taken back, so the newest notice she
/// accepted counts; it needs no change times.
const _consent = {'consent_accepted_at', 'consent_version'};

/// How long a deletion is remembered. A phone that was offline for longer
/// could bring the entry back.
const _rememberDeletions = Duration(days: 365);

typedef _Json = Map<String, dynamic>;

/// The lists in a profile document, by name.
Map<String, List<_Json>> _listsOf(_Json doc) => {
  for (final name in const [
    'pcos_history',
    'eligibility_history',
    _chats,
    'diary_entries',
  ])
    name: List<_Json>.from(doc[name] as List),
  'contraception_history': List<_Json>.from(
    (doc['reproductive_history'] as _Json)['contraception_history'] as List,
  ),
};

/// The single values in a profile document, by "section.field".
_Json _valuesOf(_Json doc) => {
  for (final section in _sections)
    for (final field in (doc[section] as _Json).entries)
      if (field.value is! List && !_consent.contains(field.key))
        '$section.${field.key}': field.value,
};

String _dateText(_Json entry) =>
    (entry['timestamp'] ?? entry['date']) as String;

/// Entries by identity: when they were written, and by whom in a chat.
/// Entries are never edited, so that is enough.
Map<String, _Json> _byKey(List<_Json> entries) {
  final out = <String, _Json>{};
  for (final entry in entries) {
    final role = entry['role'];
    final base = role == null ? _dateText(entry) : '${_dateText(entry)}|$role';
    var key = base;
    for (var n = 2; out.containsKey(key); n++) {
      key = '$base#$n';
    }
    out[key] = entry;
  }
  return out;
}

/// Records what changed between [before] and [after], so that merging can
/// later tell "deleted here" from "not seen here yet", and which of two
/// values is newer.
HealthProfile stampChanges(
  HealthProfile before,
  HealthProfile after,
  DateTime now,
) {
  final marks = _joinMarks(before.syncMarks, after.syncMarks);
  final changed = Map.of(marks.changed);
  final removed = {
    for (final e in marks.removed.entries) e.key: Map.of(e.value),
  };
  final cleared = Map.of(marks.cleared);
  final at = now.millisecondsSinceEpoch;

  final oldDoc = before.toJson(), newDoc = after.toJson();
  final oldValues = _valuesOf(oldDoc);
  _valuesOf(newDoc).forEach((path, value) {
    if (value == oldValues[path]) return;
    // Always later than the change it replaces, even if this phone's
    // clock is behind.
    changed[path] = max(at, (changed[path] ?? 0) + 1);
  });

  final newLists = _listsOf(newDoc);
  _listsOf(oldDoc).forEach((name, oldEntries) {
    final kept = _byKey(newLists[name]!);
    final gone = _byKey(oldEntries)..removeWhere((k, _) => kept.containsKey(k));
    if (gone.isEmpty) return;
    final list = removed.putIfAbsent(name, () => {});
    for (final key in gone.keys) {
      list[key] = at;
    }
    // "Clear memory": chats too old to fit on the server may exist only
    // on another phone, and must go as well.
    if (name == _chats && kept.isEmpty && gone.length > 1) {
      final oldest = gone.values.map(_dateText).reduce(_earlier);
      cleared[name] = _later(cleared[name] ?? oldest, oldest);
    }
  });

  return after.withSyncMarks(
    SyncMarks(changed: changed, removed: removed, cleared: cleared),
  );
}

/// Everything from both copies; see the top of this file.
HealthProfile mergeProfiles(HealthProfile a, HealthProfile b, DateTime now) {
  assert(a.userId == b.userId);
  final docA = a.toJson(), docB = b.toJson();
  final marks = _joinMarks(a.syncMarks, b.syncMarks, now: now);
  final out = jsonDecode(jsonEncode(docA)) as _Json;

  // ---- Single values
  final valuesA = _valuesOf(docA), valuesB = _valuesOf(docB);
  valuesA.forEach((path, valueA) {
    final timeA = a.syncMarks.changed[path] ?? 0;
    final timeB = b.syncMarks.changed[path] ?? 0;
    final valueB = valuesB[path];
    final Object? winner;
    if (valueA == valueB || timeA != timeB) {
      winner = timeA >= timeB ? valueA : valueB;
    } else {
      winner = _undated(path, valueA, valueB, a.lastUpdated, b.lastUpdated);
    }
    final [section, field] = path.split('.');
    (out[section] as _Json)[field] = winner;
  });

  final privacyA = docA['privacy_settings'] as _Json;
  final privacyB = docB['privacy_settings'] as _Json;
  final consent = _newerConsent(privacyA, privacyB);
  for (final field in _consent) {
    (out['privacy_settings'] as _Json)[field] = consent[field];
  }

  // ---- Lists
  final listsB = _listsOf(docB);
  _listsOf(docA).forEach((name, entriesA) {
    final entries = _byKey(entriesA);
    _byKey(listsB[name]!).forEach((key, entry) {
      final same = entries[key];
      entries[key] = same == null ? entry : _fuller(same, entry);
    });
    final gone = marks.removed[name];
    final clearedBefore = marks.cleared[name];
    entries.removeWhere(
      (key, entry) =>
          (gone?.containsKey(key) ?? false) ||
          (clearedBefore != null &&
              DateTime.parse(
                _dateText(entry),
              ).isBefore(DateTime.parse(clearedBefore))),
    );
    final target = name == 'contraception_history'
        ? out['reproductive_history'] as _Json
        : out;
    target[name] = _sorted(entries);
  });

  out['last_updated'] = (a.lastUpdated.isAfter(b.lastUpdated)
      ? docA
      : docB)['last_updated'];
  return HealthProfile.fromJson(out).withSyncMarks(marks);
}

/// Whether two copies hold the same data. When it was last changed and the
/// order the entries happen to be stored in don't count.
bool sameProfile(HealthProfile a, HealthProfile b) =>
    identical(a, b) || _canonical(a) == _canonical(b);

/// [profile] as it is sent to the server: all of it, or without the oldest
/// AI chat messages when it is larger than [maxBytes]. Those stay on this
/// phone. Null if it is too large even without any chats.
HealthProfile? fitForUpload(HealthProfile profile, int maxBytes) {
  int size(Object? json) => utf8.encode(jsonEncode(json)).length;

  final total = size(profile.toJson());
  if (total <= maxBytes) return profile;

  final chats = [...profile.conversationLog]
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  var room = maxBytes - total;
  var drop = 0;
  while (room < 0 && drop < chats.length) {
    room += size(chats[drop].toJson()) + 1; // and its comma
    drop++;
  }
  if (room < 0) return null;
  return profile.withChats(chats.sublist(drop));
}

// ---- Details ------------------------------------------------------------

/// Chooses between two different values when neither has a (later) change
/// time: they were saved by a version of the app that didn't record any.
Object? _undated(
  String path,
  Object? a,
  Object? b,
  DateTime updatedA,
  DateTime updatedB,
) {
  // Never switch sharing with the AI on by guessing.
  if (path.startsWith('privacy_settings.')) return false;
  // A phone where it was never filled in must not erase it.
  if (a == null) return b;
  if (b == null) return a;
  if (!updatedA.isAtSameMomentAs(updatedB)) {
    return updatedA.isAfter(updatedB) ? a : b;
  }
  return '$a'.compareTo('$b') >= 0 ? a : b;
}

_Json _newerConsent(_Json a, _Json b) {
  final versionA = a['consent_version'] as int;
  final versionB = b['consent_version'] as int;
  if (versionA != versionB) return versionA > versionB ? a : b;
  final dateA = a['consent_accepted_at'] as String?;
  final dateB = b['consent_accepted_at'] as String?;
  if (dateA == null) return b;
  if (dateB == null) return a;
  return _later(dateA, dateB) == dateA ? a : b;
}

/// The newest of both. With [now], deletions from long ago are forgotten.
SyncMarks _joinMarks(SyncMarks a, SyncMarks b, {DateTime? now}) {
  final oldest = now?.subtract(_rememberDeletions).millisecondsSinceEpoch;

  Map<String, int> latest(Map<String, int>? x, Map<String, int>? y) {
    final out = {...?x};
    y?.forEach((key, at) => out[key] = max(at, out[key] ?? at));
    return out;
  }

  final removed = <String, Map<String, int>>{};
  for (final name in {...a.removed.keys, ...b.removed.keys}) {
    final keys = latest(a.removed[name], b.removed[name]);
    if (oldest != null) keys.removeWhere((_, at) => at < oldest);
    if (keys.isNotEmpty) removed[name] = keys;
  }
  final cleared = Map.of(a.cleared);
  b.cleared.forEach(
    (name, date) => cleared[name] = _later(cleared[name] ?? date, date),
  );
  return SyncMarks(
    changed: latest(a.changed, b.changed),
    removed: removed,
    cleared: cleared,
  );
}

String _earlier(String a, String b) =>
    DateTime.parse(b).isBefore(DateTime.parse(a)) ? b : a;

String _later(String a, String b) =>
    DateTime.parse(b).isAfter(DateTime.parse(a)) ? b : a;

/// The same entry read by two versions of the app: the one that knows more.
_Json _fuller(_Json a, _Json b) {
  final textA = jsonEncode(a), textB = jsonEncode(b);
  if (textA.length != textB.length) {
    return textA.length > textB.length ? a : b;
  }
  return textA.compareTo(textB) >= 0 ? a : b;
}

/// Oldest first, as the app stores them. Her message goes before the reply
/// if both have the same time.
List<_Json> _sorted(Map<String, _Json> entries) {
  int rank(_Json entry) => entry['role'] == 'assistant' ? 1 : 0;
  final dates = {
    for (final e in entries.entries) e.key: DateTime.parse(_dateText(e.value)),
  };
  final keys = entries.keys.toList()
    ..sort((a, b) {
      final byDate = dates[a]!.compareTo(dates[b]!);
      if (byDate != 0) return byDate;
      final byRole = rank(entries[a]!) - rank(entries[b]!);
      return byRole != 0 ? byRole : a.compareTo(b);
    });
  return [for (final key in keys) entries[key]!];
}

String _canonical(HealthProfile profile) {
  final doc = profile.toJson()..remove('last_updated');
  final lists = _listsOf(doc).map((k, v) => MapEntry(k, _sorted(_byKey(v))));
  final reproductive = Map.of(doc['reproductive_history'] as _Json)
    ..remove('contraception_history');
  Object? ordered(Object? json) => switch (json) {
    final Map<String, dynamic> map => SplayTreeMap<String, Object?>.of(
      map.map((k, v) => MapEntry(k, ordered(v))),
    ),
    final List<dynamic> list => list.map(ordered).toList(),
    _ => json,
  };
  return jsonEncode(
    ordered(<String, dynamic>{
      ...doc,
      'reproductive_history': reproductive,
      ...lists,
    }),
  );
}
