import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/mascot_moments.dart';
import 'package:wellness_saheli/widgets/mascot/mascot_moment_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LanguageProvider.urdu = false;
    MascotMoments.enabled = true;
    MascotMoments.resetRun();
  });
  tearDown(() => MascotMoments.enabled = false);

  group('once per key', () {
    test('a moment shows once, then never again', () async {
      var shown = 0;
      Future<void> present(MascotMoment _) async => shown++;
      final m = MascotMoment.firstDiaryEntry();
      expect(await MascotMoments.offer(m, present), isTrue);
      MascotMoments.resetRun(); // even in a later app run
      expect(await MascotMoments.offer(m, present), isFalse);
      expect(shown, 1);
    });

    test('only one app-open moment per run', () async {
      Future<void> present(MascotMoment _) async {}
      final a = MascotMoment.dailyCheckIn(DateTime(2026, 3, 1));
      final b = MascotMoment.periodSoon(2, DateTime(2026, 3, 3));
      expect(await MascotMoments.offer(a, present), isTrue);
      expect(await MascotMoments.offer(b, present), isFalse);
    });

    test('never two cards back to back', () async {
      Future<void> present(MascotMoment _) async {}
      expect(
        await MascotMoments.offer(MascotMoment.firstDiaryEntry(), present),
        isTrue,
      );
      expect(
        await MascotMoments.offer(
          MascotMoment.streak(3, DateTime(2026, 3, 1)),
          present,
        ),
        isFalse,
      );
    });

    test('turning pop-ups off stops them', () async {
      await MascotMoments.setPopupsOn(false);
      expect(
        await MascotMoments.offer(MascotMoment.firstDiaryEntry(), (_) async {}),
        isFalse,
      );
    });

    test('disabled under tests by default', () {
      MascotMoments.enabled = false;
      expect(
        MascotMoments.canShowNow(
          MascotMoment.firstDiaryEntry(),
          DateTime.now(),
        ),
        isFalse,
      );
    });
  });

  group('candidates', () {
    Future<CycleProvider> provider() async {
      final c = CycleProvider();
      // Let the provider finish loading from (empty) prefs.
      for (var i = 0; i < 20 && !c.isLoaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      return c;
    }

    test('period logged today -> period started first', () async {
      final c = await provider();
      final today = DateTime.now();
      c.updateLastPeriodStart(today);
      final keys = MascotMoments.candidates(
        c,
        today,
      ).map((m) => m.key).toList();
      expect(keys.first, startsWith('period-start:'));
    });

    test('two days before the due date -> period coming up', () async {
      final c = await provider();
      final now = DateTime.now();
      c.updateLastPeriodStart(
        DateTime(now.year, now.month, now.day - (c.cycleLength - 2)),
      );
      final first = MascotMoments.candidates(c, now).first;
      expect(first.key, startsWith('period-soon:'));
      expect(first.args, {'n': 2});
    });

    test('nothing logged today -> daily check-in is offered last', () async {
      final c = await provider();
      final list = MascotMoments.candidates(c, DateTime.now());
      expect(list.last.key, startsWith('checkin:'));
    });

    test('a 3-day logging run -> streak moment', () async {
      final c = await provider();
      final now = DateTime.now();
      for (var i = 0; i < 3; i++) {
        c.logMood(DateTime(now.year, now.month, now.day - i), 'Happy');
      }
      final keys = MascotMoments.candidates(c, now).map((m) => m.key);
      expect(keys, contains(startsWith('streak:3:')));
      expect(keys.any((k) => k.startsWith('checkin:')), isFalse);
    });
  });

  testWidgets('card shows the bubble and the main button closes it', (
    tester,
  ) async {
    bool? result;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => LanguageProvider())],
        child: MaterialApp(
          home: Builder(
            builder: (c) => Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () async => result = await showMascotMomentCard(
                  c,
                  MascotMoment.dailyCheckIn(DateTime(2026, 3, 1)),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.textContaining('understand your body'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('kali-main-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(result, isTrue);
    expect(find.textContaining('understand your body'), findsNothing);
  });
}
