// Shared helpers for the Urdu coverage tests.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/theme/app_theme.dart';

import 'urdu_allowlist.dart';

class StubClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(const <int>[]), 404);
}

/// Every visible string (and tooltip) on screen right now.
List<String> visibleStrings(WidgetTester tester) {
  final out = <String>[];
  for (final r in tester.allRenderObjects) {
    if (r is RenderParagraph) {
      out.add(r.text.toPlainText());
    } else if (r is RenderEditable) {
      out.add(r.text?.toPlainText() ?? '');
    }
  }
  for (final e in find.byType(Tooltip).evaluate()) {
    final t = e.widget as Tooltip;
    if (t.message != null) out.add(t.message!);
  }
  return out;
}

final _latinWord = RegExp(r'[A-Za-z]{2,}');
final _arabic = RegExp(r'[\u0600-\u06FF]');

/// English words still showing: anything with a Latin word that is not
/// an allowed brand name / abbreviation / user data.
List<String> englishLeft(List<String> strings) {
  final bad = <String>{};
  for (final s in strings) {
    // The language switch always shows both of its labels.
    if (s.trim() == 'EN') continue;
    var t = s;
    for (final ok in kUrduAllowedLatin) {
      t = t.replaceAll(ok, ' ');
    }
    if (!_latinWord.hasMatch(t)) continue;
    // Urdu sentences may keep a medical term or abbreviation in Latin
    // script, e.g. "(STIs)" or "levonorgestrel". Flag a mixed string only
    // when English words make up a real share of it.
    if (_arabic.hasMatch(t)) {
      // Medical abbreviations stay in Latin letters inside Urdu text
      // (STI, OCP, LH, GnRH, NSAIDs, stage IV...).
      t = t.replaceAll(RegExp(r'\b\w*[A-Z]\w*[A-Z]\w*\b'), ' ');
      if (!_latinWord.hasMatch(t)) continue;
      final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
      final latin = words.where(_latinWord.hasMatch).length;
      if (latin / words.length < 0.25) continue;
    }
    bad.add(s);
  }
  return bad.toList();
}

Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
  // The view is very tall so long pages build every section; layout
  // overflows that only exist at this artificial size are not the point.
  final prev = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    prev?.call(d);
  };
  addTearDown(() => FlutterError.onError = prev);
  tester.view.physicalSize = const Size(1200, 9000);
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CycleProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('ur'),
        supportedLocales: const [Locale('en'), Locale('ur')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: screen),
      ),
    ),
  );
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Urdu on, no network, platform channels mocked.
void setUpUrduTest([Map<String, Object> prefs = const {}]) {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'appLanguage': 'ur', ...prefs});
  LanguageProvider.urdu = true;
  GoogleFonts.config.allowRuntimeFetching = false;
  HealthProfileService.overrideHttpClient(StubClient());
  const secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(secureChannel, (call) async => null);
  const sttChannel = MethodChannel('plugin.csdcorp.com/speech_to_text');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(sttChannel, (call) async => false);
}

/// Lets fonts that google_fonts is still loading finish, so the relayout
/// they trigger happens inside the test instead of after it.
Future<void> settleFonts(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pump(const Duration(milliseconds: 100));
  }
}
