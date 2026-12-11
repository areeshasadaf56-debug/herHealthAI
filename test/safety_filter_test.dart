import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/services/safety_filter.dart';

void main() {
  group('containsCrisisSignal (task 4.4)', () {
    test('empty and blank text never signal', () {
      expect(containsCrisisSignal(''), isFalse);
      expect(containsCrisisSignal('   '), isFalse);
    });

    test('explicit crisis phrases are caught across casing, punctuation, '
        'hyphens, apostrophes, and whitespace', () {
      expect(containsCrisisSignal('I want to kill myself'), isTrue);
      expect(containsCrisisSignal('KILL MYSELF'), isTrue);
      expect(containsCrisisSignal('sometimes i think about suicide.'), isTrue);
      expect(containsCrisisSignal('I feel suicidal'), isTrue);
      expect(containsCrisisSignal('i self-harm'), isTrue); // hyphen normalized
      expect(containsCrisisSignal('i self harm'), isTrue);
      expect(containsCrisisSignal("I don't want to live"), isTrue);
      // Curly quotes from mobile keyboards normalize to straight ones.
      expect(
        containsCrisisSignal('\u2018I don\u2019t want to live\u2019'),
        isTrue,
      );
      expect(containsCrisisSignal('i    want    to    die'), isTrue);
      expect(containsCrisisSignal('end my life tonight'), isTrue);
      expect(containsCrisisSignal('hurt myself badly'), isTrue);
      expect(
        containsCrisisSignal('they would be better off without me'),
        isTrue,
      );
    });

    test('everyday language stays unflagged', () {
      expect(containsCrisisSignal('deadline at work today'), isFalse);
      expect(containsCrisisSignal('this headache is killing me'), isFalse);
      expect(containsCrisisSignal('my grandfather died last year'), isFalse);
      expect(containsCrisisSignal('want to dye my hair'), isFalse);
      expect(containsCrisisSignal('I had a stressful day'), isFalse);
      expect(containsCrisisSignal('period pain is bad today'), isFalse);
    });

    test('matches only on word boundaries', () {
      // "kill" inside other words ("skillfully") must not trigger; the
      // list has no bare "kill" phrase, so nothing matches here.
      expect(containsCrisisSignal('she handled it very skillfully'), isFalse);
    });
  });

  group('looksLikeCrisisBoilerplate', () {
    test('recognises the backend canned reply', () {
      // The exact wording the backend returns for a self-harm disclosure.
      expect(
        looksLikeCrisisBoilerplate(
          "I'm really glad you told me this, and I want to make sure you "
          "get real support right now, not just a chat reply. If you're in "
          "immediate danger, please contact your local emergency number. "
          "You can also reach a crisis line to talk to someone right now -- "
          "in Pakistan, Umang has a helpline at 0311 7786264. If you're "
          "elsewhere, please look up a local crisis line or go to your "
          "nearest emergency room. You don't have to go through this alone.",
        ),
        isTrue,
      );
    });

    test('leaves ordinary replies alone', () {
      expect(looksLikeCrisisBoilerplate(''), isFalse);
      expect(
        looksLikeCrisisBoilerplate(
          'It sounds like this week has had some heavy moments for you. '
          'Would you like to tell me more about what has been on your mind?',
        ),
        isFalse,
      );
      expect(
        looksLikeCrisisBoilerplate(
          'Some of what you describe is worth checking with the PCOS tool.',
        ),
        isFalse,
      );
    });
  });

  group('containsDistressSignal (diary support card)', () {
    test('catches heavy self-directed distress', () {
      expect(
        containsDistressSignal('i hate myself and everyone around me'),
        isTrue,
      );
      expect(containsDistressSignal('I feel so worthless lately'), isTrue);
      expect(containsDistressSignal("I can\u2019t go on like this"), isTrue);
      expect(containsDistressSignal("I'm a burden to my family"), isTrue);
    });

    test('includes every crisis phrase too', () {
      expect(containsDistressSignal('I want to kill myself'), isTrue);
    });

    test('everyday language stays unflagged', () {
      expect(containsDistressSignal(''), isFalse);
      expect(containsDistressSignal('I hate mornings'), isFalse);
      expect(containsDistressSignal('this headache is killing me'), isFalse);
      expect(containsDistressSignal('I had a stressful day'), isFalse);
      expect(containsDistressSignal('a hopeful start to the week'), isFalse);
    });
  });
}
