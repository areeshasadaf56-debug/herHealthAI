import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/endo_screen.dart';
import 'package:wellness_saheli/screens/home_shell.dart';
import 'package:wellness_saheli/screens/ovulation_screen.dart';
import 'package:wellness_saheli/screens/pcos_screen.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/design_pack/playful.dart';

/// Locks in the redesign navigation decision -- five labelled tabs
/// (Home, Learn, Saheli, Diary, Profile); Ovulation, Protection, PCOS and
/// Endo off the bar and reachable from Home as pushed full-screen tools
/// (Quick Actions, Health Tools, with the More sheet as fallback).
///
/// The shell builds every tab eagerly in its IndexedStack, including
/// Home and the AI screen, so this test also proves the restructured
/// shell renders offline: no network (stubbed client), no fonts fetch,
/// and the speech plugin channel is mocked (the AI screen initialises
/// voice on mount).
class _StubClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(const <int>[]), 404);
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    HealthProfileService.overrideHttpClient(_StubClient());
  });

  tearDown(() {
    HealthProfileService.overrideHttpClient(null);
  });

  testWidgets('five tabs; tools open from Home as pushed pages', (
    WidgetTester tester,
  ) async {
    // Same mock pattern as widget_test.dart: platform channels never
    // answer under fake async.
    const secureChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async => null);
    const sttChannel = MethodChannel('plugin.csdcorp.com/speech_to_text');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sttChannel, (call) async => false);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CycleProvider()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- Five labelled tabs, in the decided order. ------------------
    const tabKeys = [
      'nav-Home',
      'nav-Learn',
      'nav-Saheli',
      'nav-Diary',
      'nav-Profile',
    ];
    for (final key in tabKeys) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: 'missing $key');
    }
    // Tools without a tab don't own bottom-nav slots.
    for (final key in [
      'nav-PCOS',
      'nav-Endo',
      'nav-Ovulation',
      'nav-Protection',
    ]) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }

    // ---- Tab taps switch the visible IndexedStack child. ------------
    // The shell's tab stack is the outermost IndexedStack (the Diary's
    // dropdowns use IndexedStack internally too).
    final shellStack = find.byType(IndexedStack).first;
    expect(shellStack, findsOneWidget);
    IndexedStack stack() => tester.widget<IndexedStack>(shellStack);

    // ---- Regression: the tab body must keep a real, non-zero height. --
    // The blank-screen bug shows the nav bar painting while the body
    // collapses to nothing, because the tab stack was laid out with an
    // unbounded/zero height. HomeShell now pins the content to the
    // viewport height, so this guards against a silent regression.
    final bodySize = tester.getSize(shellStack);
    expect(
      bodySize.height,
      greaterThan(0),
      reason: 'tab body collapsed to zero height (blank-screen bug)',
    );
    expect(
      bodySize.height,
      greaterThanOrEqualTo(400),
      reason: 'tab body is far shorter than the viewport',
    );

    await tester.tap(find.byKey(const ValueKey('nav-Learn')));
    await tester.pumpAndSettle();
    expect(stack().index, 1);

    await tester.tap(find.byKey(const ValueKey('nav-Diary')));
    await tester.pumpAndSettle();
    expect(stack().index, 3);

    await tester.tap(find.byKey(const ValueKey('nav-Home')));
    await tester.pumpAndSettle();
    expect(stack().index, 0);

    // ---- Quick Actions: Ovulation opens as a pushed Cycle Tracker. ----
    // (Coordinate taps inside the IndexedStack body are swallowed under
    // the test harness, so drive the tile's callback directly.)
    tester
        .widget<InkWell>(
          find.descendant(
            of: find.byKey(const ValueKey('quick-ovulation')),
            matching: find.byType(InkWell),
          ),
        )
        .onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(OvulationScreen), findsOneWidget);
    expect(find.text('Cycle Tracker'), findsOneWidget);
    tester
        .widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(OvulationScreen), findsNothing);

    // Quick Actions: Check-in switches to the Saheli tab.
    tester
        .widget<InkWell>(
          find.descendant(
            of: find.byKey(const ValueKey('quick-checkin')),
            matching: find.byType(InkWell),
          ),
        )
        .onTap!();
    await tester.pumpAndSettle();
    expect(stack().index, 2);
    await tester.tap(find.byKey(const ValueKey('nav-Home')));
    await tester.pumpAndSettle();

    // ---- Home's PCOS card pushes the tool page (with a back arrow). --

    // Coordinate taps inside the shell's IndexedStack body are swallowed
    // by the route/offstage wrappers under the test harness, so drive
    // the same callbacks the widgets wire up -- the assertion is on the
    // resulting navigation, which is what this test is locking in.
    tester
        .widget<SquishTap>(find.byKey(const ValueKey('home-tool-pcos')))
        .onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(PcosScreen), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    tester
        .widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(PcosScreen), findsNothing);

    // ---- The More sheet is the fallback list for the moved tools. ----
    tester
        .widget<TextButton>(find.byKey(const ValueKey('home-tools-more')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('MORE HEALTH TOOLS'), findsOneWidget);

    tester.widget<ListTile>(find.byKey(const ValueKey('sheet-endo'))).onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(EndoScreen), findsOneWidget);
  });
}
