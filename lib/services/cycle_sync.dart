/// Keeps period dates, cycle length, period length and the symptoms, moods
/// and flow she logs the same on every phone she signs in on (server side:
/// `/cycle` in health_profile_api.py).
///
/// Every date, setting and part of a day's log carries the time it was last changed, and the
/// newest change wins. A removed date is remembered as removed, so another
/// phone that still has it can't bring it back.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/daily_log.dart';
import 'auth_session.dart';

/// One period date: marked or removed, and when that was decided
/// (milliseconds since 1970).
typedef StartMark = ({bool on, int at});

/// One setting (cycle length or period length) and when it was set.
typedef SettingMark = ({int value, int at});

/// One part of a day's log and when it was logged. The value is JSON text,
/// so marks can be compared with ==; null means there is none (cleared).
typedef LogMark = ({String? value, int at});

class CycleRecord {
  Map<String, StartMark> starts = {};
  SettingMark? cycleLength;
  SettingMark? periodLength;

  /// Marks by [logKey]: "2026-12-01/mood", ".../symptoms", ".../flow".
  Map<String, LogMark> logs = {};

  /// The [logs] that haven't reached the server yet. Only these are
  /// uploaded, so logging a mood doesn't send years of history again.
  Set<String> pendingLogs = {};

  /// Whether a server's answer had logs at all (older servers don't).
  bool carriesLogs = false;

  static const List<String> logFields = ['mood', 'symptoms', 'flow'];
  static String logKey(String day, String field) => '$day/$field';

  /// A period date or setting here hasn't reached the server yet.
  bool dirty = false;

  static const int defaultCycleLength = 28;
  static const int defaultPeriodLength = 5;

  CycleRecord();

  /// The dates currently marked as a period start ("yyyy-mm-dd").
  Set<String> get marked => {
    for (final e in starts.entries)
      if (e.value.on) e.key,
  };

  CycleRecord copy() => CycleRecord()
    ..starts = Map.of(starts)
    ..cycleLength = cycleLength
    ..periodLength = periodLength
    ..logs = Map.of(logs)
    ..pendingLogs = Set.of(pendingLogs)
    ..dirty = dirty;

  /// Compares what the app shows now with what was recorded, and stamps
  /// every difference. [now] is null for data saved before this feature
  /// existed: it gets the oldest possible time, so it never beats a real
  /// change made on another phone. Returns whether anything differed.
  bool note({
    required Set<String> marked,
    required int cycleLength,
    required int periodLength,
    DateTime? now,
  }) {
    int stamp(int? previous) => _stamp(now, previous);

    var changed = false;
    for (final day in marked) {
      final old = starts[day];
      if (old != null && old.on) continue;
      starts[day] = (on: true, at: stamp(old?.at));
      changed = true;
    }
    for (final day in this.marked.difference(marked)) {
      starts[day] = (on: false, at: stamp(starts[day]!.at));
      changed = true;
    }

    SettingMark? setting(SettingMark? old, int value, int fallback) {
      // An untouched default isn't her choice; sending it could replace
      // the real value from another phone.
      if (old == null ? value == fallback : value == old.value) return old;
      changed = true;
      return (value: value, at: stamp(old?.at));
    }

    this.cycleLength = setting(
      this.cycleLength,
      cycleLength,
      defaultCycleLength,
    );
    this.periodLength = setting(
      this.periodLength,
      periodLength,
      defaultPeriodLength,
    );
    if (changed) dirty = true;
    return changed;
  }

  // Always later than the change it replaces, even if this phone's clock
  // is behind.
  static int _stamp(DateTime? now, int? previous) => max(
    now?.millisecondsSinceEpoch ?? 0,
    previous == null ? 0 : previous + 1,
  );

  static String? _logValue(DailyLog? log, String field) {
    final Object? value = switch (field) {
      'mood' => log?.mood,
      'symptoms' => log?.symptoms,
      _ => log?.flowIntensity,
    };
    final empty =
        value == null ||
        (value is String && value.isEmpty) ||
        (value is List && value.isEmpty);
    return empty ? null : jsonEncode(value);
  }

  /// Like [note], for the daily logs. While the app starts ([now] is null)
  /// something missing from [daily] is not taken as cleared by her: it
  /// means the saved copy was damaged, and [writeLogs] can restore it.
  bool noteLogs(Map<String, DailyLog> daily, {DateTime? now}) {
    var changed = false;
    void check(String day, String field) {
      final key = logKey(day, field);
      final old = logs[key];
      final value = _logValue(daily[day], field);
      if (value == old?.value || (value == null && now == null)) return;
      logs[key] = (value: value, at: _stamp(now, old?.at));
      pendingLogs.add(key);
      changed = true;
    }

    for (final day in daily.keys) {
      for (final field in logFields) {
        check(day, field);
      }
    }
    for (final key in logs.keys.toList()) {
      final [day, field] = key.split('/');
      if (!daily.containsKey(day)) check(day, field);
    }
    return changed;
  }

  /// Makes [daily] show what is recorded here. Returns whether anything
  /// was different.
  bool writeLogs(Map<String, DailyLog> daily) {
    var changed = false;
    logs.forEach((key, mark) {
      final [day, field] = key.split('/');
      if (_logValue(daily[day], field) == mark.value) return;
      changed = true;
      final log = daily[day] ??= DailyLog();
      final value = mark.value == null ? null : jsonDecode(mark.value!);
      switch (field) {
        case 'mood':
          log.mood = value as String?;
        case 'symptoms':
          log.symptoms = [...?(value as List?)?.cast<String>()];
        default:
          log.flowIntensity = value as String?;
      }
      if (!log.isPeriodDay &&
          logFields.every((f) => _logValue(log, f) == null)) {
        daily.remove(day);
      }
    });
    return changed;
  }

  /// Whether a period date or setting was changed here since [sent].
  bool datesDifferFrom(CycleRecord sent) =>
      !mapEquals(starts, sent.starts) ||
      cycleLength != sent.cycleLength ||
      periodLength != sent.periodLength;

  /// Takes over the server's daily logs, except those changed here since
  /// [sent] was uploaded.
  void adoptLogs(CycleRecord remote, CycleRecord sent) {
    pendingLogs.removeWhere(
      (key) => sent.pendingLogs.contains(key) && logs[key] == sent.logs[key],
    );
    remote.logs.forEach((key, mark) {
      if (logs[key] == sent.logs[key]) logs[key] = mark;
    });
  }

  /// Takes over the server's [remote] copy, except for anything changed
  /// here since [sent] was uploaded. A date after [today] (a phone in
  /// another time zone) waits until that day.
  void adopt(CycleRecord remote, CycleRecord sent, String today) {
    remote.starts.forEach((day, mark) {
      if (starts[day] != sent.starts[day]) return;
      if (mark.on && day.compareTo(today) > 0) return;
      starts[day] = mark;
    });
    if (remote.cycleLength != null && cycleLength == sent.cycleLength) {
      cycleLength = remote.cycleLength;
    }
    if (remote.periodLength != null && periodLength == sent.periodLength) {
      periodLength = remote.periodLength;
    }
  }

  /// When two phones logged the same period on slightly different days,
  /// only the newest of the two dates is kept. Looks only at [added]
  /// dates, so history that was already on this phone is left as it is.
  void dropDoubles(Set<String> added, int windowDays, DateTime now) {
    for (final day in added) {
      for (final other in marked) {
        if (day == other || !starts[day]!.on) continue;
        final gap = DateTime.parse(
          '${day}T00:00:00Z',
        ).difference(DateTime.parse('${other}T00:00:00Z')).inDays.abs();
        if (gap >= windowDays) continue;
        final a = starts[day]!, b = starts[other]!;
        final keepDay = a.at != b.at ? a.at > b.at : day.compareTo(other) < 0;
        final loser = keepDay ? other : day;
        starts[loser] = (
          on: false,
          at: max(now.millisecondsSinceEpoch, max(a.at, b.at) + 1),
        );
        dirty = true;
      }
    }
  }

  /// The JSON sent to the server and saved on the phone. [only] limits the
  /// daily logs to those keys.
  Map<String, dynamic> toJson({Set<String>? only}) {
    final days = <String, Map<String, dynamic>>{};
    logs.forEach((key, mark) {
      if (only != null && !only.contains(key)) return;
      final [day, field] = key.split('/');
      (days[day] ??= {})[field] = {
        'value': mark.value == null ? null : jsonDecode(mark.value!),
        'at': mark.at,
      };
    });
    Map<String, int>? setting(SettingMark? m) =>
        m == null ? null : {'value': m.value, 'at': m.at};
    return {
      'starts': {
        for (final e in starts.entries)
          e.key: {'on': e.value.on, 'at': e.value.at},
      },
      'cycle_length': setting(cycleLength),
      'period_length': setting(periodLength),
      'logs': days,
    };
  }

  /// For this phone's storage; the server doesn't need the last two.
  String encode() => jsonEncode({
    ...toJson(),
    'dirty': dirty,
    'pending_logs': pendingLogs.toList(),
  });

  /// Entries that can't be read are skipped rather than losing the rest.
  static CycleRecord decode(String? raw) {
    final record = CycleRecord();
    if (raw == null) return record;
    final Object? json;
    try {
      json = jsonDecode(raw);
    } catch (_) {
      return record;
    }
    if (json is! Map<String, dynamic>) return record;
    final starts = json['starts'];
    if (starts is Map<String, dynamic>) {
      starts.forEach((day, mark) {
        if (DateTime.tryParse(day) == null || mark is! Map) return;
        final on = mark['on'], at = mark['at'];
        if (on is bool && at is int) record.starts[day] = (on: on, at: at);
      });
    }
    SettingMark? setting(Object? m) {
      if (m is! Map) return null;
      final value = m['value'], at = m['at'];
      return value is int && at is int ? (value: value, at: at) : null;
    }

    record.cycleLength = setting(json['cycle_length']);
    record.periodLength = setting(json['period_length']);
    record.dirty = json['dirty'] == true;

    final logs = json['logs'];
    record.carriesLogs = logs is Map<String, dynamic>;
    if (logs is Map<String, dynamic>) {
      logs.forEach((day, fields) {
        if (DateTime.tryParse(day) == null || fields is! Map) return;
        for (final field in logFields) {
          final mark = fields[field];
          if (mark is! Map || mark['at'] is! int) continue;
          final value = mark['value'];
          final readable =
              value == null ||
              (field == 'symptoms'
                  ? value is List && value.every((v) => v is String)
                  : value is String);
          if (!readable) continue;
          record.logs[logKey(day, field)] = (
            value: value == null ? null : jsonEncode(value),
            at: mark['at'] as int,
          );
        }
      });
    }
    final pending = json['pending_logs'];
    if (pending is List) {
      record.pendingLogs = pending
          .whereType<String>()
          .where(record.logs.containsKey)
          .toSet();
    }
    return record;
  }
}

class CycleSyncApi {
  static http.Client? _testClient;

  /// Tests must not touch the real network. Pass null to restore.
  @visibleForTesting
  static void overrideHttpClient(http.Client? client) => _testClient = client;

  /// Uploads [record] when it has changes, otherwise only asks for the
  /// server's copy. Returns that copy, or null when there is none or the
  /// server can't be reached; the caller tries again later. Daily logs are
  /// left out unless [withLogs].
  static Future<CycleRecord?> exchange(
    CycleRecord record, {
    required bool withLogs,
  }) async {
    final logKeys = withLogs ? record.pendingLogs : const <String>{};
    final client = _testClient ?? http.Client();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/cycle');
      final headers = AuthSession.authHeaders;
      final response =
          await (record.dirty || logKeys.isNotEmpty
                  ? client.put(
                      uri,
                      headers: {'Content-Type': 'application/json', ...headers},
                      body: jsonEncode(record.toJson(only: logKeys)),
                    )
                  : client.get(uri, headers: headers))
              .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        if (response.statusCode != 404) {
          debugPrint('Period date sync: HTTP ${response.statusCode}');
        }
        return null;
      }
      return CycleRecord.decode(utf8.decode(response.bodyBytes));
    } catch (e) {
      debugPrint('Period date sync failed: $e');
      return null;
    } finally {
      if (_testClient == null) client.close();
    }
  }
}
