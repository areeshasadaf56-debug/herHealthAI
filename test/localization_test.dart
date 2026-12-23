import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/l10n/ur_extra.dart';
import 'package:wellness_saheli/l10n/urdu_string.dart';

void main() {
  final arabic = RegExp(r'[\u0600-\u06FF]');

  group('Generated Urdu map', () {
    test('is broad enough to cover the whole app', () {
      expect(urExtra.length, greaterThanOrEqualTo(700));
    });

    test('every entry is real Urdu text', () {
      final bad = <String>[];
      urExtra.forEach((en, ur) {
        if (en.trim().isEmpty || ur.trim().isEmpty || !arabic.hasMatch(ur)) {
          bad.add(en);
        }
      });
      expect(bad, isEmpty, reason: 'not Urdu: ${bad.take(20).toList()}');
    });
  });

  group('translate()', () {
    test('translates representative screens', () {
      const samples = [
        'Send Code',
        'Most days',
        'Red Flags',
        'ALL METHODS',
        'Higher likelihood',
        'What worries me most:',
        'Back',
        'Settings',
        'Symptoms saved',
      ];
      for (final s in samples) {
        final out = translate(s);
        expect(out, isNot(s), reason: 'not translated: $s');
        expect(arabic.hasMatch(out), isTrue, reason: 'not Urdu: $s -> $out');
      }
    });

    test('translates dynamic PCOS result and validation strings', () {
      final likelihood = translate('Estimated PCOS likelihood: 42.0%');
      expect(likelihood, contains('42.0%'));
      expect(arabic.hasMatch(likelihood), isTrue);

      final model = translate(
        'Model: LogisticRegression · development accuracy 91.3%',
      );
      expect(model, contains('LogisticRegression'));
      expect(model, contains('91.3%'));
      expect(arabic.hasMatch(model), isTrue);

      final range = translate('Must be between 1 and 120');
      expect(range, contains('1'));
      expect(range, contains('120'));
      expect(arabic.hasMatch(range), isTrue);

      final resend = translate('Resend code (30 s)');
      expect(resend, contains('30'));
      expect(arabic.hasMatch(resend), isTrue);
    });

    test('translates prediction names', () {
      expect(translate('PCOS Detected'), isNot('PCOS Detected'));
      expect(translate('No PCOS Detected'), isNot('No PCOS Detected'));
    });

    test('translates the privacy and account-deletion copy', () {
      const samples = [
        'Delete my account permanently',
        'Delete my account?',
        'Your account and all its data have been deleted',
        'Your sign-in session has expired. Sign in again and try once more.',
        "Couldn't reach the server. Your account is unchanged -- try again "
            'when you have internet.',
      ];
      for (final s in samples) {
        final out = translate(s);
        expect(out, isNot(s), reason: 'not translated: $s');
        expect(arabic.hasMatch(out), isTrue, reason: 'not Urdu: $s -> $out');
      }

      const accountBody =
          'This permanently deletes your account and everything stored on '
          'the Wellness Saheli server: your profile, period dates, diary '
          'entries, AI '
          'conversation history, PCOS and eligibility check results, and '
          'your login details. Your data on this device is removed too and '
          "you'll be signed out. This can't be undone.";
      expect(arabic.hasMatch(translate(accountBody)), isTrue);

      const termsBody =
          'Cycle, symptom, and mood data you enter is stored on your device. '
          'When you sign in, a private copy of your period dates and your '
          'health profile — '
          'including your diary entries, check results, and AI conversation '
          'history — syncs to the Wellness Saheli server so it is available '
          'across your devices. The PCOS screening tool and the contraceptive '
          'eligibility checker send the values you enter on those screens to '
          'our server to calculate a result, and that result is saved in your '
          'profile history. AI check-in messages are processed by Groq. We do '
          'not sell, rent, or share your data with advertisers or third '
          'parties. You can delete your diary entries, AI memory, or the '
          'server copy of your profile at any time from Settings → Data & '
          'Privacy.';
      final termsUr = translate(termsBody);
      expect(arabic.hasMatch(termsUr), isTrue);
      expect(termsUr, contains('Groq'));
    });

    test('keeps the Groq brand name when translating older AI copy', () {
      const homeDialog =
          "When you're signed in, a private copy of your period dates and "
          'your health profile — including your diary entries and AI '
          'conversations — is saved on the Wellness Saheli server, so your '
          'data follows you to a new phone. The symptoms, moods and flow you '
          'log each day stay on this device. AI check-in messages are '
          'processed by Groq. You can review or delete your data any time in '
          'Settings → Data & Privacy.';
      final out = translate(homeDialog);
      expect(arabic.hasMatch(out), isTrue);
      expect(out, contains('Groq'));
    });

    test('leaves unknown technical strings untouched', () {
      expect(translate('https://example.com/api'), 'https://example.com/api');
      expect(translate(''), '');
    });
  });
}
