import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/cycle_data_screen.dart';
import 'package:wellness_saheli/screens/data_privacy_screen.dart';
import 'package:wellness_saheli/screens/endo_screen.dart';
import 'package:wellness_saheli/screens/home_shell.dart';
import 'package:wellness_saheli/screens/ovulation_screen.dart';
import 'package:wellness_saheli/screens/pcos_screen.dart';
import 'package:wellness_saheli/screens/profile_edit_screen.dart';
import 'package:wellness_saheli/screens/protection_screen.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';
import 'package:wellness_saheli/screens/sign_up_screen.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/theme/app_theme.dart';

/// Lays out every main screen at real phone, tablet and landscape sizes
/// and fails on any layout overflow (the yellow-and-black stripes) or
/// other render error. The shell builds all five tabs at once in its
/// IndexedStack, so pumping it covers Home, Learn, Saheli, Diary and
/// Profile; the pushed tools are pumped on their own.
///
/// Sizes are logical pixels, the way Flutter sees each device.
const _devices = <String, Size>{
  'small phone (iPhone SE 1st gen)': Size(320, 568),
  'small Android (360x640)': Size(360, 640),
  'iPhone 15': Size(393, 852),
  'large Android (412x915)': Size(412, 915),
  'phone landscape': Size(852, 393),
  'iPad mini portrait': Size(744, 1133),
  'iPad landscape': Size(1180, 820),
};

/// Text-size settings people really use (Android "Largest", iOS larger
/// accessibility sizes start above this).
const _textScales = <double>[1.0, 1.3];

class _StubClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(const <int>[]), 404);
}

final _screens = <String, Widget Function()>{
  'Home shell (all tabs)': () => const HomeShell(),
  'PCOS': () => const PcosScreen(),
  'Endometriosis': () => const EndoScreen(),
  'Cycle tracker': () => const OvulationScreen(),
  'Protection': () => const ProtectionScreen(),
  'Cycle data': () => const CycleDataScreen(),
  'Data & privacy': () => const DataPrivacyScreen(),
  'Edit profile': () => const ProfileEditScreen(),
  'Sign in': () => const SignInScreen(),
  'Sign up': () => const SignUpScreen(),
};

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    HealthProfileService.overrideHttpClient(_StubClient());
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugin.csdcorp.com/speech_to_text'),
      (call) async => false,
    );
  });

  tearDown(() => HealthProfileService.overrideHttpClient(null));

  for (final urdu in [false, true]) {
    for (final screen in _screens.entries) {
      for (final device in _devices.entries) {
        for (final scale in _textScales) {
          // Urdu (right-to-left, longer strings) on phones at normal text.
          if (urdu && (device.value.width >= 600 || scale != 1.0)) continue;
          testWidgets(
            '${screen.key} fits on ${device.key} at text size ${scale}x'
            '${urdu ? ' in Urdu' : ''}',
            (tester) async {
              if (urdu) {
                SharedPreferences.setMockInitialValues({'appLanguage': 'ur'});
              }
              tester.view.physicalSize = device.value;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.reset);

              await tester.pumpWidget(
                MultiProvider(
                  providers: [
                    ChangeNotifierProvider(create: (_) => CycleProvider()),
                    ChangeNotifierProvider(create: (_) => LanguageProvider()),
                  ],
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: buildAppTheme(),
                    locale: Locale(urdu ? 'ur' : 'en'),
                    supportedLocales: const [Locale('en'), Locale('ur')],
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: screen.value(),
                  ),
                ),
              );
              await tester.pump(const Duration(seconds: 2));
              // Any overflow is reported through FlutterError and fails
              // the test on its own, with the widget that overflowed.
            },
          );
        }
      }
    }
  }
}
