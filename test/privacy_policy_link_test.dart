import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/config/disclosures.dart';
import 'package:wellness_saheli/screens/about_screen.dart';

void main() {
  testWidgets('About links to the policy, and shows the address if no browser '
      'can open it', (tester) async {
    final opened = <Object?>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map<Object?, Object?>)['url']);
      }
      return false; // no browser available
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    final link = find.text('Read the full privacy policy');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(opened, [kPrivacyPolicyUrl]);
    expect(find.textContaining(kPrivacyPolicyUrl), findsOneWidget);
  });
}
