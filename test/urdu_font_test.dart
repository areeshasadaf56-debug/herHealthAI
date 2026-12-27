import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as w;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/app_text.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';

void main() {
  testWidgets('Urdu text falls back to the font that is ready at startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final language = LanguageProvider();
    addTearDown(() => language.setLanguage('en'));
    await language.setLanguage('ur');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: language,
        child: const MaterialApp(home: Text('Settings')),
      ),
    );
    final text = tester.widget<w.Text>(find.text('ترتیبات'));
    expect(text.style!.fontFamilyFallback, contains('NotoNaskhArabicUI'));
  });
}
