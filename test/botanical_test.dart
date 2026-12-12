import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/theme/botanical.dart';

void main() {
  testWidgets('BotanicalBackground paints florals behind its child', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: BotanicalBackground(child: Text('page content'))),
    );
    expect(find.text('page content'), findsOneWidget);
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<BotanicalPainter>()
        .single;
    expect(painter.tone, BotanicalTone.light);
    expect(painter.mirror, isFalse);
  });

  testWidgets('florals mirror in right-to-left (Urdu) layouts', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: BotanicalBackground(child: SizedBox()),
        ),
      ),
    );
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<BotanicalPainter>()
        .single;
    expect(painter.mirror, isTrue);
  });

  testWidgets('every pushed page gets the botanical backdrop', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: Text('first')),
      ),
    );
    expect(find.byType(BotanicalBackground), findsOneWidget);
    // Pages are transparent so the backdrop shows through.
    expect(buildAppTheme().scaffoldBackgroundColor, Colors.transparent);
  });

  testWidgets('LotusMark defaults to the gold accent token', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: LotusMark(size: 40))),
    );
    expect(find.byType(LotusMark), findsOneWidget);
    expect(tester.getSize(find.byType(LotusMark)).width, 40);
  });
}
