import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/sign_up_screen.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/micro_interactions.dart';
import 'package:wellness_saheli/widgets/pill_tab_bar.dart';

Widget _host(Widget child) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => LanguageProvider()),
    ChangeNotifierProvider(create: (_) => CycleProvider()),
  ],
  child: MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
  });

  testWidgets('copy flips to "Copied" and back', (tester) async {
    await tester.pumpWidget(_host(const CopyFlipButton(text: 'hello')));
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.byType(CopyFlipButton));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('like button toggles', (tester) async {
    var liked = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => PopLikeButton(
            liked: liked,
            label: 'Helpful',
            onChanged: (v) => setState(() => liked = v),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(PopLikeButton));
    await tester.pumpAndSettle();
    expect(liked, isTrue);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
  });

  testWidgets('bouncy switch flips its value', (tester) async {
    var on = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) =>
              BouncySwitch(value: on, onChanged: (v) => setState(() => on = v)),
        ),
      ),
    );
    await tester.tap(find.byType(BouncySwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
  });

  testWidgets('explained button says what is missing and does not fire', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: ExplainedButton(
            label: 'Continue',
            missing: 'Add your name to continue',
            onPressed: () => pressed++,
          ),
        ),
      ),
    );
    expect(find.text('Add your name to continue'), findsOneWidget);
    await tester.tap(find.byType(ExplainedButton));
    await tester.pumpAndSettle();
    expect(pressed, 0);
  });

  testWidgets('hold to confirm only fires after a full hold', (tester) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: HoldToConfirmButton(
            label: 'Hold to clear',
            onConfirmed: () => confirmed++,
          ),
        ),
      ),
    );
    // A quick tap does nothing.
    await tester.tap(find.byType(HoldToConfirmButton));
    await tester.pumpAndSettle();
    expect(confirmed, 0);

    // Holding until it fills confirms.
    final g = await tester.startGesture(
      tester.getCenter(find.byType(HoldToConfirmButton)),
    );
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(confirmed, 1);
  });

  testWidgets('slide to confirm needs a drag to the end', (tester) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SlideToConfirm(
            label: 'Slide to delete',
            onConfirmed: () => confirmed++,
          ),
        ),
      ),
    );
    final knob = find.byIcon(Icons.keyboard_double_arrow_right_rounded);
    await tester.drag(knob, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(confirmed, 0, reason: 'a short slide springs back');
    await tester.drag(knob, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(confirmed, 1);
  });

  testWidgets('progress button spins, then checks', (tester) async {
    var done = false;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: ProgressCheckButton(
            label: 'Save profile',
            onPressed: () async {
              await Future<void>.delayed(const Duration(milliseconds: 200));
              return true;
            },
            onDone: () => done = true,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ProgressCheckButton));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('speed dial opens three shortcuts', (tester) async {
    var picked = '';
    await tester.pumpWidget(
      _host(
        SpeedDialFab(
          actions: [
            for (final l in ['Log period', 'Write in diary', 'Ask Saheli'])
              SpeedDialAction(
                icon: Icons.add,
                label: l,
                onTap: () => picked = l,
              ),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask Saheli'));
    await tester.pumpAndSettle();
    expect(picked, 'Ask Saheli');
  });

  testWidgets('tab bar search finds a destination', (tester) async {
    var opened = '';
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => PillTabBar(
            tabs: const [
              PillTab(icon: Icons.home, activeIcon: Icons.home, label: 'Home'),
              PillTab(icon: Icons.book, activeIcon: Icons.book, label: 'Learn'),
            ],
            selected: 0,
            onSelect: (_) {},
            onLongPressTab: (_, _) {},
            onExpand: () {},
            onSearch: () => showAppSearch(context, [
              AppDestination(
                id: 'cycle',
                label: 'Cycle Tracker',
                icon: Icons.water_drop,
                keywords: const ['period'],
                open: () => opened = 'cycle',
              ),
              AppDestination(
                id: 'diary',
                label: 'Diary',
                icon: Icons.edit,
                open: () => opened = 'diary',
              ),
            ]),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('nav-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'period');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('search-diary')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('search-cycle')));
    await tester.pumpAndSettle();
    expect(opened, 'cycle');
  });

  testWidgets('sign-up is two short steps with a head-start progress bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(create: (_) => CycleProvider()),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const SignUpScreen()),
      ),
    );
    await tester.pumpAndSettle();

    double progress() => tester
        .widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('signup-progress')),
        )
        .value!;

    // Goal gradient: the bar is already a little full.
    expect(progress(), greaterThan(0.1));
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Add your name to continue'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ayesha');
    await tester.enterText(find.byType(TextField).at(1), 'ayesha@example.com');
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
    expect(progress(), greaterThan(0.4));

    await tester.tap(find.byKey(const ValueKey('signup-next')));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Password needs at least 6 characters'), findsOneWidget);
  });
}
