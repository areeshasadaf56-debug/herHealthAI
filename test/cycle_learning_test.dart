import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';

Future<CycleProvider> _loadedProvider() async {
  final provider = CycleProvider();
  var waited = 0;
  while (!provider.isLoaded && waited < 1000) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    waited += 5;
  }
  expect(provider.isLoaded, isTrue);
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession.clear();
    HealthProfileService().discardCachedProfile();
  });

  test('logged period starts teach the cycle length', () async {
    final p = await _loadedProvider();
    expect(p.cycleLength, 28);

    p.selectPeriodDate(DateTime(2026, 9, 1));
    p.selectPeriodDate(DateTime(2026, 10, 3)); // 32
    expect(p.prediction.isLearned, isFalse);
    expect(p.cycleLength, 28, reason: 'one cycle must not override');

    p.selectPeriodDate(DateTime(2026, 11, 4)); // 32
    expect(p.prediction.isLearned, isTrue);
    expect(p.cycleLength, 32);
    expect(p.periodStarts.length, 3);
  });

  test('a start within 10 days corrects the earlier one', () async {
    final p = await _loadedProvider();
    p.selectPeriodDate(DateTime(2026, 11, 4));
    p.selectPeriodDate(DateTime(2026, 11, 6));
    expect(p.periodStarts, [DateTime(2026, 11, 6)]);
  });

  test('tapping the selected start again removes it from history', () async {
    final p = await _loadedProvider();
    p.selectPeriodDate(DateTime(2026, 10, 4));
    p.selectPeriodDate(DateTime(2026, 11, 4));
    p.selectPeriodDate(DateTime(2026, 11, 4));
    expect(p.periodStarts, [DateTime(2026, 10, 4)]);
  });

  test('a past period adds history without moving the current cycle', () async {
    final p = await _loadedProvider();
    p.selectPeriodDate(DateTime(2026, 11, 30));
    p.addPastPeriodStart(DateTime(2026, 11, 1));
    p.addPastPeriodStart(DateTime(2026, 10, 3));
    expect(p.cycleData.lastPeriodStart, DateTime(2026, 11, 30));
    expect(p.periodStarts.length, 3);
    expect(p.cycleLength, 29);
  });

  test('history survives a reload and is seeded for older saves', () async {
    SharedPreferences.setMockInitialValues({
      'lastPeriodStart': DateTime(2026, 11, 20).millisecondsSinceEpoch,
      'cycleLength': 30,
      'dailyLogs': '{}',
    });
    final p = await _loadedProvider();
    expect(p.periodStarts, [DateTime(2026, 11, 20)]);

    p.addPastPeriodStart(DateTime(2026, 10, 21));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final again = await _loadedProvider();
    expect(again.periodStarts.length, 2);
  });
}
