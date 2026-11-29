import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';

/// The sign-in header used to draw a 🌸 emoji. Emoji fonts are missing on
/// some platforms (notably Flutter web without a fallback font), so the
/// brand mark rendered as a "tofu" box. It now uses the generated asset.
void main() {
  testWidgets('sign-in header uses the brand mark asset', (tester) async {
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

    final marks = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName == 'assets/brand/mark.png',
        );
    expect(marks, isNotEmpty);
    expect(find.text('🌸'), findsNothing);
  });
}
