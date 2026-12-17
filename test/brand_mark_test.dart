import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';
import 'package:wellness_saheli/theme/botanical.dart';

/// The sign-in header used to draw a 🌸 emoji. Emoji fonts are missing on
/// some platforms (notably Flutter web without a fallback font), so the
/// brand mark rendered as a "tofu" box. It is now drawn in code
/// ([BrandMark]), so it is sharp at any size, with no bitmap behind it.
void main() {
  testWidgets('sign-in header draws the vector brand mark', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => LanguageProvider())],
        child: const MaterialApp(home: SignInScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('🌸'), findsNothing);
  });
}
