import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/l10n/language_switch.dart';

void main() {
  testWidgets('EN / اردو switch flips the app language and back', (t) async {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    final lang = LanguageProvider();
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: lang,
        child: const MaterialApp(
          home: Scaffold(
            body: Center(child: UnconstrainedBox(child: LanguageSwitch())),
          ),
        ),
      ),
    );

    expect(lang.isUrdu, isFalse);
    await t.tap(find.text('اردو'));
    await t.pump(const Duration(milliseconds: 300));
    expect(lang.isUrdu, isTrue);
    expect(LanguageProvider.urdu, isTrue);

    await t.tap(find.text('EN'));
    await t.pump(const Duration(milliseconds: 300));
    expect(lang.isUrdu, isFalse);

    // Compact: fits in a header row next to a title.
    final size = t.getSize(find.byType(LanguageSwitch).first);
    expect(size.height, lessThanOrEqualTo(30));
    expect(size.width, lessThanOrEqualTo(100));
  });
}
