import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/services/profile_merge.dart';

final _day = DateTime(2026, 12, 1, 10);
DateTime _at(int minutes) => _day.add(Duration(minutes: minutes));

DiaryEntry _entry(int minutes, [String? text]) =>
    DiaryEntry(date: _at(minutes), text: text ?? 'entry $minutes');

ConversationEntry _chat(int minutes, {String role = 'user', String? text}) =>
    ConversationEntry(
      timestamp: _at(minutes),
      role: role,
      message: text ?? 'chat $minutes',
      sessionId: 's',
    );

/// A profile as it was before [SyncMarks] existed.
HealthProfile _old({
  int updated = 0,
  Lifestyle lifestyle = const Lifestyle(),
  PrivacySettings privacy = const PrivacySettings(),
  List<DiaryEntry> diary = const [],
  List<ConversationEntry> chats = const [],
}) => HealthProfile(
  userId: 'u',
  demographics: const Demographics(),
  lifestyle: lifestyle,
  reproductiveHistory: const ReproductiveHistory(),
  pcosHistory: const [],
  eligibilityHistory: const [],
  mentalHealth: const MentalHealthFlags(),
  conversationLog: chats,
  privacySettings: privacy,
  diaryEntries: diary,
  lastUpdated: _at(updated),
);

extension on HealthProfile {
  /// An edit made in the app at [minutes].
  HealthProfile edit(int minutes, HealthProfile Function(HealthProfile) f) =>
      stampChanges(this, f(this), _at(minutes));

  HealthProfile note(int minutes, String? text) => edit(
    minutes,
    (p) => p.copyWith(lifestyle: p.lifestyle.copyWith(notes: text)),
  );

  HealthProfile write(int minutes) => edit(
    minutes,
    (p) => p.copyWith(diaryEntries: [...p.diaryEntries, _entry(minutes)]),
  );

  HealthProfile deleteEntry(int minutes, {required int at}) => edit(
    at,
    (p) => p.copyWith(
      diaryEntries: [
        for (final e in p.diaryEntries)
          if (e.date != _at(minutes)) e,
      ],
    ),
  );

  List<String> get diary => [for (final e in diaryEntries) e.text];
  List<String> get chats => [for (final e in conversationLog) e.message];
}

/// Merges both ways round, which must give the same.
HealthProfile _merge(HealthProfile a, HealthProfile b, [int now = 10000]) {
  final ab = mergeProfiles(a, b, _at(now));
  final ba = mergeProfiles(b, a, _at(now));
  expect(sameProfile(ab, ba), isTrue, reason: 'the order must not matter');
  expect(sameProfile(mergeProfiles(ab, a, _at(now)), ab), isTrue);
  // It survives being saved.
  final saved = HealthProfile.fromJson(
    jsonDecode(jsonEncode(ab.toJson())) as Map<String, dynamic>,
  );
  expect(sameProfile(saved, ab), isTrue);
  return ab;
}

void main() {
  group('entries', () {
    test('written on two phones are all kept, oldest first', () {
      final shared = _old(diary: [_entry(0)]);
      final merged = _merge(shared.write(5).write(20), shared.write(10));
      expect(merged.diary, ['entry 0', 'entry 5', 'entry 10', 'entry 20']);
    });

    test('of every kind are kept', () {
      final a = _old().edit(
        1,
        (p) => p.copyWith(
          pcosHistory: [
            PcosCheckResult(
              date: _at(1),
              prediction: 'No PCOS Detected',
              pcosProbability: .2,
              modelUsed: 'm',
            ),
          ],
          eligibilityHistory: [
            EligibilityCheckResult(
              date: _at(1),
              conditions: const ['Migraine'],
              results: const [
                EligibilityResultEntry(methodLabel: 'Pill', category: 3),
              ],
            ),
          ],
        ),
      );
      final b = _old().edit(
        2,
        (p) => p.copyWith(
          conversationLog: [_chat(2)],
          reproductiveHistory: ReproductiveHistory(
            currentContraceptionMethod: 'Implant',
            contraceptionHistory: [
              ContraceptionLogEntry(date: _at(2), method: 'Implant'),
            ],
          ),
        ),
      );
      final merged = _merge(a, b);
      expect(merged.pcosHistory.single.pcosProbability, .2);
      expect(merged.eligibilityHistory.single.results.single.category, 3);
      expect(merged.conversationLog.single.message, 'chat 2');
      final repro = merged.reproductiveHistory;
      expect(repro.contraceptionHistory.single.method, 'Implant');
      expect(repro.currentContraceptionMethod, 'Implant');
    });

    test('a deleted one does not come back from the other phone', () {
      final shared = _old(diary: [_entry(0), _entry(1)]);
      final merged = _merge(shared.deleteEntry(0, at: 5), shared.write(9));
      expect(merged.diary, ['entry 1', 'entry 9']);
      expect(jsonEncode(merged.toJson()), isNot(contains('entry 0')));
      // Nor later, from a phone that was offline all along.
      expect(_merge(merged, shared).diary, ['entry 1', 'entry 9']);
    });

    test('a deletion is forgotten after a year', () {
      const year = 366 * 24 * 60;
      final deleted = _old(diary: [_entry(0)]).deleteEntry(0, at: 5);
      expect(deleted.syncMarks.removed, isNotEmpty);
      final merged = _merge(deleted, _old(), 5 + year);
      expect(merged.syncMarks.removed, isEmpty);
    });

    test('missing from one copy is not the same as deleted', () {
      // For example after an old server backup was put back.
      expect(_merge(_old(diary: [_entry(0)]), _old(updated: 99)).diary, [
        'entry 0',
      ]);
    });

    test('a question stays before its answer', () {
      final merged = _merge(
        _old(
          chats: [_chat(1, role: 'assistant', text: 'answer')],
        ),
        _old(chats: [_chat(1, text: 'question')]),
      );
      expect(merged.chats, ['question', 'answer']);
    });

    test('two saved in the same instant are both kept', () {
      final both = _old(diary: [_entry(0, 'a'), _entry(0, 'b')]);
      expect(_merge(both, both.write(1)).diary, ['a', 'b', 'entry 1']);
    });
  });

  group('single values', () {
    test('the newest change to each one wins', () {
      final shared = _old(lifestyle: const Lifestyle(notes: 'old'));
      final a = shared
          .note(1, 'from A')
          .edit(
            9,
            (p) => p.copyWith(demographics: const Demographics(ageYrs: 30)),
          );
      final b = shared.note(5, 'from B');
      final merged = _merge(a, b);
      expect(merged.lifestyle.notes, 'from B');
      expect(merged.demographics.ageYrs, 30);
    });

    test('clearing one is a change too', () {
      final shared = _old(lifestyle: const Lifestyle(notes: 'old'));
      expect(_merge(shared.note(1, null), shared).lifestyle.notes, isNull);
    });

    test('a phone with a slow clock can still change them', () {
      final shared = _old().note(500, 'first');
      final edited = shared.note(3, 'second');
      expect(_merge(edited, shared).lifestyle.notes, 'second');
    });

    test('a new phone does not erase what it does not know', () {
      final account = _old(
        lifestyle: const Lifestyle(notes: 'hers', averageSleepHours: 7),
      );
      final newPhone = _old(updated: 50).write(60);
      final merged = _merge(account, newPhone);
      expect(merged.lifestyle.notes, 'hers');
      expect(merged.lifestyle.averageSleepHours, 7);
      expect(merged.diary, ['entry 60']);
    });

    test('from before change times: the newer copy wins', () {
      final merged = _merge(
        _old(updated: 1, lifestyle: const Lifestyle(notes: 'older')),
        _old(updated: 2, lifestyle: const Lifestyle(notes: 'newer')),
      );
      expect(merged.lifestyle.notes, 'newer');
    });
  });

  group('privacy', () {
    test('sharing with the AI is never switched on by guessing', () {
      final merged = _merge(
        _old(
          updated: 9,
          privacy: const PrivacySettings(aiCanAccessDiary: true),
        ),
        _old(privacy: const PrivacySettings(aiMemoryEnabled: false)),
      );
      expect(merged.privacySettings.aiCanAccessDiary, isFalse);
      expect(merged.privacySettings.aiMemoryEnabled, isFalse);
    });

    test('her latest choice wins', () {
      HealthProfile share(HealthProfile p, int at, bool on) => p.edit(
        at,
        (p) => p.copyWith(
          privacySettings: p.privacySettings.copyWith(aiCanAccessDiary: on),
        ),
      );
      final on = share(_old(), 1, true);
      expect(_merge(on, _old()).privacySettings.aiCanAccessDiary, isTrue);
      expect(
        _merge(on, share(on, 2, false)).privacySettings.aiCanAccessDiary,
        isFalse,
      );
    });

    test('an accepted notice stays accepted, date and edition together', () {
      final first = PrivacySettings(consentAcceptedAt: _at(1));
      final second = PrivacySettings(
        consentAcceptedAt: _at(2),
        consentVersion: 2,
      );
      for (final other in [first, const PrivacySettings()]) {
        final merged = _merge(
          _old(updated: 9, privacy: other),
          _old(privacy: second),
        ).privacySettings;
        expect(merged.consentAcceptedAt, _at(2));
        expect(merged.consentVersion, 2);
      }
    });
  });

  group('a history too large for the server', () {
    // About 100 bytes each.
    final large = _old(
      diary: [_entry(0)],
      chats: [for (var i = 0; i < 100; i++) _chat(i)],
    );
    int size(HealthProfile p) => utf8.encode(jsonEncode(p.toJson())).length;

    test('leaves out only the oldest chats', () {
      final limit = size(large) - 1000;
      final sent = fitForUpload(large, limit)!;
      expect(size(sent), lessThanOrEqualTo(limit));
      expect(size(sent), greaterThan(limit - 200), reason: 'no more than that');
      expect(sent.chats.last, 'chat 99');
      expect(sent.chats, isNot(contains('chat 0')));
      expect(sent.diary, ['entry 0']);
      // The phone keeps them, and has nothing more to send.
      final merged = _merge(large, sent);
      expect(merged.chats, hasLength(100));
      expect(sameProfile(fitForUpload(merged, limit)!, sent), isTrue);
    });

    test('is sent whole when it fits, and not at all when it never can', () {
      expect(identical(fitForUpload(large, size(large)), large), isTrue);
      expect(fitForUpload(large, 200), isNull);
    });

    test('"Clear memory" also clears the chats only the other phone had', () {
      final other = fitForUpload(large, size(large) - 1000)!;
      final cleared = other.edit(
        500,
        (p) => p.copyWith(conversationLog: const []),
      );
      final later = cleared.edit(
        600,
        (p) => p.copyWith(conversationLog: [_chat(600)]),
      );
      final merged = _merge(large, later);
      expect(merged.chats, ['chat 600']);
      expect(merged.diary, ['entry 0']);
    });
  });

  test('sync marks from a damaged file are skipped, not fatal', () {
    final json = _old(diary: [_entry(0)]).toJson()
      ..['sync_marks'] = {
        'changed': {'lifestyle.notes': 'soon', 'lifestyle.other': 5},
        'removed': {'diary_entries': 7, 'nonsense': {}},
        'cleared': {'conversation_log': 'yesterday'},
      };
    final profile = HealthProfile.fromJson(json);
    expect(_merge(profile, _old()).diary, ['entry 0']);
  });
}
