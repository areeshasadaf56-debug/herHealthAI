import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/cycle_report_screen.dart';
import 'package:wellness_saheli/screens/premium_screen.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/premium_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wellness_saheli/theme/app_theme.dart';

class _Fake extends http.BaseClient {
  _Fake(this.handler);
  final http.Response Function(http.BaseRequest r, String body) handler;
  final requests = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request is http.Request ? request.body : '';
    requests.add('${request.method} ${request.url.path} $body');
    final r = handler(request, body);
    return http.StreamedResponse(
      Stream.value(utf8.encode(r.body)),
      r.statusCode,
    );
  }
}

Future<void> _signIn() => AuthSession.update(
  userId: 'u1',
  token: 't1',
  expiresAt: DateTime.now().add(const Duration(days: 1)),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    LanguageProvider.urdu = false;
    GoogleFonts.config.allowRuntimeFetching = false;
    PremiumService.instance.debugSet(premium: false);
  });
  tearDown(() => PremiumService.overrideHttpClient(null));

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CycleProvider()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: screen),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('doctor report PDF is locked for free accounts', (tester) async {
    await pump(tester, const CycleReportScreen());
    expect(find.byKey(const ValueKey('premium-lock')), findsOneWidget);
    expect(find.byKey(const ValueKey('cycle-report-share')), findsNothing);
  });

  testWidgets('doctor report PDF is available with Premium', (tester) async {
    PremiumService.instance.debugSet(premium: true);
    await pump(tester, const CycleReportScreen());
    expect(find.byKey(const ValueKey('cycle-report-share')), findsOneWidget);
    expect(find.byKey(const ValueKey('premium-lock')), findsNothing);
  });

  testWidgets('Get Premium without live payments offers the demo switch', (
    tester,
  ) async {
    await tester.runAsync(_signIn);
    final fake = _Fake((r, body) {
      final on = body.contains('"enabled":true');
      return http.Response(
        jsonEncode({
          'premium': r.url.path == '/premium/demo' && on,
          'source': on ? 'demo' : null,
          'demo_available': true,
          'free_chat_per_day': 15,
        }),
        200,
      );
    });
    PremiumService.overrideHttpClient(fake);
    PremiumService.instance.debugSet(premium: false, demo: true);
    await pump(tester, const PremiumScreen());
    await tester.tap(find.byKey(const ValueKey('premium-subscribe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Payments are coming soon'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('premium-try-demo')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(PremiumService.instance.isPremium, isTrue);
    expect(PremiumService.instance.isDemo, isTrue);
    expect(
      fake.requests.any((r) => r.startsWith('POST /premium/demo')),
      isTrue,
    );
    expect(find.byKey(const ValueKey('premium-active')), findsOneWidget);
    // Let the confetti finish.
    await tester.pump(const Duration(seconds: 3));
  });

  test('status is read from GET /premium and cached', () async {
    await _signIn();
    PremiumService.overrideHttpClient(
      _Fake(
        (r, _) => http.Response(
          jsonEncode({
            'premium': true,
            'plan': 'yearly',
            'source': 'google_play',
            'free_chat_per_day': 10,
            'demo_available': false,
          }),
          200,
        ),
      ),
    );
    expect(await PremiumService.instance.refresh(), isTrue);
    expect(PremiumService.instance.isPremium, isTrue);
    expect(PremiumService.instance.isDemo, isFalse);
    expect(PremiumService.instance.freeChatPerDay, 10);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('premium_status:u1'), contains('google_play'));
  });

  test('not-live payments never turn Premium on', () async {
    expect(
      await PremiumService.instance.buy('monthly'),
      PurchaseOutcome.notLive,
    );
    expect(PremiumService.instance.isPremium, isFalse);
  });
}
