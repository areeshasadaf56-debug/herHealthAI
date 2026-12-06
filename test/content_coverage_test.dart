import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  group('Endometriosis guide', () {
    late String src;

    setUpAll(() => src = read('lib/screens/endo_screen.dart'));

    test('covers types, causes, daily life, fertility, red flags, myths and '
        'next steps', () {
      const sections = [
        'TYPES & STAGES',
        'CAUSES & RISK FACTORS',
        'LIVING WITH ENDOMETRIOSIS',
        'FERTILITY & PREGNANCY',
        'WHEN TO GET URGENT HELP',
        'MYTHS & FACTS',
        'TRACKING & NEXT STEPS',
      ];
      for (final section in sections) {
        expect(src.contains(section), isTrue, reason: 'missing: $section');
      }
    });

    test('has at least ten guide cards', () {
      final cards = RegExp(r'PcosCard\(').allMatches(src).length;
      expect(cards, greaterThanOrEqualTo(10));
    });
  });

  group('Contraception guide', () {
    late String src;

    setUpAll(() => src = read('lib/screens/protection_screen.dart'));

    test('lists the full range of methods', () {
      final methods = RegExp(r"'effectiveness':").allMatches(src).length;
      expect(methods, greaterThanOrEqualTo(17),
          reason: 'expected 17+ method cards, found $methods');
    });

    test('includes condoms, emergency contraception and long-acting methods',
        () {
      for (final term in [
        'Male condoms (external)',
        'Female condoms (internal)',
        'Emergency contraception',
        'Implants',
        'Levonorgestrel IUD',
        'Copper intrauterine device',
        'Fertility awareness methods',
      ]) {
        expect(src.contains(term), isTrue, reason: 'missing method: $term');
      }
    });

    test('includes choice, myth and help guidance', () {
      for (final guide in [
        'How to choose a method',
        'Myths & facts',
        'When to get help',
      ]) {
        expect(src.contains(guide), isTrue, reason: 'missing guide: $guide');
      }
    });
  });

  group('PCOS guide and result', () {
    late String src;

    setUpAll(() => src = read('lib/screens/pcos_screen.dart'));

    test('has the expanded education cards', () {
      final cards = RegExp(r'PcosCard\(').allMatches(src).length;
      expect(cards, greaterThanOrEqualTo(8));
      for (final section in [
        'HOW COMMON & WHO IT AFFECTS',
        'FERTILITY & PREGNANCY',
        'MENTAL HEALTH & DAILY LIFE',
        'MYTHS & FACTS',
        'WHEN TO SEE A DOCTOR',
        'QUESTIONS TO ASK',
      ]) {
        expect(src.contains(section), isTrue, reason: 'missing: $section');
      }
    });

    test('result card explains the estimate honestly', () {
      for (final text in [
        'Estimated PCOS likelihood',
        'WHAT THIS ESTIMATE USES',
        'WHAT CAN AFFECT ACCURACY',
        'NEXT STEPS',
        'screening aid, not a diagnosis',
        'development accuracy',
      ]) {
        expect(src.contains(text), isTrue, reason: 'missing: $text');
      }
    });
  });

  group('Learn library', () {
    test('keeps the full set of topics', () {
      final src = read('lib/screens/learn_screen.dart');
      for (final topic in [
        'Anatomy',
        'Hormones',
        'STIs',
        'Menstruation',
        'Myths',
        'Fertility Window Guide',
        'Managing Luteal Phase',
        'Explore Your Cycle',
        'Self-Care During Period',
      ]) {
        expect(src.contains("title: '$topic'"), isTrue,
            reason: 'missing topic: $topic');
      }
    });
  });

  group('Urdu plumbing', () {
    test('every screen/widget that renders Text uses the translator', () {
      final problems = <String>[];
      for (final dir in ['lib/screens', 'lib/widgets']) {
        for (final entity in Directory(dir).listSync()) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final src = entity.readAsStringSync();
          if (!RegExp(r'\bText\(').hasMatch(src)) continue;
          if (!src.contains('hide Text') ||
              !src.contains('app_text.dart')) {
            problems.add(entity.path);
          }
        }
      }
      expect(problems, isEmpty,
          reason: 'These files still use Flutter Text: $problems');
    });
  });
}
