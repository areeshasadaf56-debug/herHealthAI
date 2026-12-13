import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
  expect(provider.isLoaded, isTrue, reason: 'provider never finished loading');
  return provider;
}

/// Fake auth server matching herHealthAIserver's email-verification API:
/// /signup creates an unverified account with no session, /signin
/// answers 403 needs_verification until confirmed, and
/// /verify_email/confirm returns the first session token.
MockClient _fakeServer({bool verified = false}) {
  final expires = DateTime.now().add(const Duration(days: 7)).toIso8601String();
  return MockClient((request) async {
    final path = request.url.path;
    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
    if (path.endsWith('/signup')) {
      return json({
        'name': 'Ayesha',
        'user_id': 'u1',
        'needs_verification': true,
      });
    }
    if (path.endsWith('/signin')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['password'] != 'secret1') {
        return json({'detail': 'Incorrect email or password.'}, 401);
      }
      if (!verified) {
        return json({
          'detail': 'Please verify your email before signing in.',
          'needs_verification': true,
        }, 403);
      }
      return json({
        'name': 'Ayesha',
        'user_id': 'u1',
        'token': 'tok-u1',
        'expires_at': expires,
      });
    }
    if (path.endsWith('/verify_email/confirm')) {
      return json({
        'name': 'Ayesha',
        'user_id': 'u1',
        'token': 'tok-u1',
        'expires_at': expires,
      });
    }
    return json({'detail': 'not found'}, 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession.clear();
    HealthProfileService().discardCachedProfile();
  });

  test('sign-up does not log the user in; it marks the email as needing '
      'verification and persists that across a relaunch', () async {
    await http.runWithClient(() async {
      final provider = await _loadedProvider();
      final error = await provider.signUp(
        name: 'Ayesha',
        email: ' Ayesha@Example.com ',
        password: 'secret1',
      );
      expect(error, isNull);
      expect(provider.isLoggedIn, isFalse);
      expect(provider.hasValidSession, isFalse);
      expect(provider.emailNeedingVerification, 'ayesha@example.com');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('isLoggedIn') ?? false, isFalse);

      // Relaunch: still signed out, still pending verification.
      final relaunched = await _loadedProvider();
      expect(relaunched.isLoggedIn, isFalse);
      expect(relaunched.emailNeedingVerification, 'ayesha@example.com');
    }, _fakeServer);
  });

  test(
    'confirming the code logs the user in and clears the pending email',
    () async {
      await http.runWithClient(() async {
        final provider = await _loadedProvider();
        await provider.signUp(
          name: 'Ayesha',
          email: 'ayesha@example.com',
          password: 'secret1',
        );
        final error = await provider.confirmVerificationCode(
          email: 'ayesha@example.com',
          purpose: 'signup',
          code: '123456',
        );
        expect(error, isNull);
        expect(provider.isLoggedIn, isTrue);
        expect(provider.hasValidSession, isTrue);
        expect(provider.emailNeedingVerification, isNull);

        final relaunched = await _loadedProvider();
        expect(relaunched.isLoggedIn, isTrue);
        expect(relaunched.emailNeedingVerification, isNull);
      }, _fakeServer);
    },
  );

  test('sign-in of an unverified account stays logged out and routes to '
      'verification; a later wrong password does not', () async {
    await http.runWithClient(() async {
      final provider = await _loadedProvider();
      final error = await provider.signIn(
        email: 'ayesha@example.com',
        password: 'secret1',
      );
      expect(error, isNotNull);
      expect(provider.isLoggedIn, isFalse);
      expect(provider.emailNeedingVerification, 'ayesha@example.com');

      final wrong = await provider.signIn(
        email: 'ayesha@example.com',
        password: 'nope',
      );
      expect(wrong, isNotNull);
      expect(provider.emailNeedingVerification, isNull);
    }, _fakeServer);
  });

  test('sign-in of a verified account logs in', () async {
    await http.runWithClient(() async {
      final provider = await _loadedProvider();
      final error = await provider.signIn(
        email: 'ayesha@example.com',
        password: 'secret1',
      );
      expect(error, isNull);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.hasValidSession, isTrue);
    }, () => _fakeServer(verified: true));
  });

  test('cancelling a pending verification forgets it', () async {
    await http.runWithClient(() async {
      final provider = await _loadedProvider();
      await provider.signUp(
        name: 'Ayesha',
        email: 'ayesha@example.com',
        password: 'secret1',
      );
      await provider.cancelPendingVerification();
      expect(provider.emailNeedingVerification, isNull);
      final relaunched = await _loadedProvider();
      expect(relaunched.emailNeedingVerification, isNull);
    }, _fakeServer);
  });
}
