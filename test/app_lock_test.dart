import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/services/app_lock.dart';
import 'package:wellness_saheli/services/secure_store.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/app_lock_screen.dart';

class _BrokenStorage extends FlutterSecureStoragePlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Never>.error(PlatformException(code: 'keystore'));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    AppLock.instance.resetForTest();
    AppLock.biometricOverride = null;
  });

  test('PIN is stored hashed, never as the digits', () async {
    await AppLock.instance.setPin('2580');
    final stored = await SecureStore.read(AppLock.pinHashKey);
    expect(stored, isNot(contains('2580')));
    expect(await AppLock.instance.checkPin('2580'), isTrue);
    expect(await AppLock.instance.checkPin('0000'), isFalse);
  });

  test('starts locked when a PIN exists, unlocks only with it', () async {
    await AppLock.instance.setPin('1234');
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.locked, isTrue);
    expect(await AppLock.instance.unlockWithPin('9999'), isFalse);
    expect(AppLock.instance.locked, isTrue);
    expect(await AppLock.instance.unlockWithPin('1234'), isTrue);
    expect(AppLock.instance.locked, isFalse);
  });

  test('a short trip to the background does not relock', () async {
    await AppLock.instance.setPin('1234');
    AppLock.instance.onBackgrounded();
    AppLock.instance.onResumed();
    expect(AppLock.instance.locked, isFalse);
  });

  test('turning it off forgets the PIN', () async {
    await AppLock.instance.setPin('1234');
    await AppLock.instance.disable();
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.enabled, isFalse);
    expect(AppLock.instance.locked, isFalse);
  });

  test('stays locked when the phone has lost or cannot read the PIN', () async {
    await AppLock.instance.setPin('1234');
    FlutterSecureStorage.setMockInitialValues({}); // storage was wiped
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.locked, isTrue);
    expect(await AppLock.instance.unlockWithPin('1234'), isFalse);
    expect(AppLock.instance.pinUnreadable, isTrue);
    // "Forgot PIN?" signs her out and then removes the lock.
    await AppLock.instance.disable();
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.locked, isFalse);
  });

  test('stays locked when secure storage throws', () async {
    await AppLock.instance.setPin('1234');
    final working = FlutterSecureStoragePlatform.instance;
    FlutterSecureStoragePlatform.instance = _BrokenStorage();
    addTearDown(() => FlutterSecureStoragePlatform.instance = working);
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.locked, isTrue);
    // A PIN that can't be stored must not turn the lock on.
    await AppLock.instance.disable();
    expect(await AppLock.instance.setPin('5678'), isFalse);
    expect(AppLock.instance.enabled, isFalse);
  });

  test('a lock set with an older version of the app still works', () async {
    await AppLock.instance.setPin('1234');
    SharedPreferences.setMockInitialValues({}); // older versions saved none
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(AppLock.instance.locked, isTrue);
    expect(await AppLock.instance.unlockWithPin('1234'), isTrue);
  });

  test('closing the app does not reset the wait after wrong PINs', () async {
    await AppLock.instance.setPin('1234');
    for (var i = 0; i < 3; i++) {
      await AppLock.instance.tryPin('0000');
    }
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    await AppLock.instance.tryPin('0000');
    expect(AppLock.instance.waitLeft, Duration.zero);
    await AppLock.instance.tryPin('0000'); // the fifth
    expect(AppLock.instance.waitLeft, greaterThan(Duration.zero));

    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(await AppLock.instance.unlockWithPin('1234'), isFalse);
    expect(AppLock.instance.locked, isTrue);

    // Once the wait is over the right PIN works and clears the count.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppLock.waitUntilKey, 0);
    AppLock.instance.resetForTest();
    await AppLock.instance.load();
    expect(await AppLock.instance.unlockWithPin('1234'), isTrue);
    expect(prefs.containsKey(AppLock.wrongTriesKey), isFalse);
  });

  test('turning the clock back never makes the wait longer', () async {
    await AppLock.instance.setPin('1234');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      AppLock.waitUntilKey,
      DateTime.now().add(const Duration(days: 9)).millisecondsSinceEpoch,
    );
    await AppLock.instance.load();
    expect(AppLock.instance.waitLeft, AppLock.waitAfterWrongPins);
  });

  testWidgets('lock screen: wrong PIN shows an error, right PIN unlocks', (
    tester,
  ) async {
    await AppLock.instance.setPin('1234');
    AppLock.instance.lockNow();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AppLockScreen(onForgotPin: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> enter(String pin) async {
      for (final d in pin.split('')) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    await enter('1111');
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    expect(AppLock.instance.locked, isTrue);
    await enter('1234');
    expect(AppLock.instance.locked, isFalse);
  });

  testWidgets('fingerprint unlock is offered when turned on', (tester) async {
    await AppLock.instance.setPin('1234');
    AppLock.biometricOverride = () async => true;
    await AppLock.instance.setBiometric(true);
    AppLock.instance.lockNow();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AppLockScreen(onForgotPin: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    // The prompt opens by itself on show; the override approves it.
    expect(AppLock.instance.locked, isFalse);
  });
}
