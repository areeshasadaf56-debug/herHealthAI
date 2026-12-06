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

    test('leaves unknown technical strings untouched', () {
      expect(translate('https://example.com/api'), 'https://example.com/api');
      expect(translate(''), '');
    });
  });
}
