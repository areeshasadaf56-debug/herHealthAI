import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/screens/endo_screen.dart';

void main() {
  testWidgets('the endometriosis result opens at its top, not at the end of '
      'the page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 870);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: EndoScreen()));
    await tester.pumpAndSettle();

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.textContaining('Detection'));
    for (final (text, index) in const [
      ('Barely painful or no period pain', 0),
      ('Rarely or never', 0),
      ('Does not apply to me', 0),
      ('No', 0),
      ('No', 1),
      ('No', 2),
      ('None of these', 0),
      ('A few months', 0),
      ("No, or I don't know", 0),
      ('Not applicable to me', 0),
    ]) {
      await tap(find.text(text).at(index));
    }
    await tap(find.text('See my results'));

    expect(find.text('Retake check'), findsOneWidget);
    final top = tester.getTopLeft(find.textContaining('/19')).dy;
    expect(top, inInclusiveRange(40, 500), reason: 'the score is off screen');
  });
}
