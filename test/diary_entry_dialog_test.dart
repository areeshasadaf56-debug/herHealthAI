import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/widgets/diary_entry_dialog.dart';

/// GET answers 404 (nothing on the server yet), PUT answers 200, so the
/// test never touches the real network.
class _OkClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final isGet = request is http.Request && request.method == 'GET';
    return http.StreamedResponse(
      Stream.value(utf8.encode('{}')),
      isGet ? 404 : 200,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession.clear();
    HealthProfileService().discardCachedProfile();
    HealthProfileService.overrideHttpClient(_OkClient());
  });

  tearDown(() {
    HealthProfileService.overrideHttpClient(null);
  });

  Future<void> openDialog(WidgetTester tester, VoidCallback onSaved) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDiaryEntryDialog(context, onSaved: onSaved),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  TextButton saveButton(WidgetTester tester) => tester.widget<TextButton>(
    find.byKey(const ValueKey('diary-save-button')),
  );

  testWidgets('Save enables as soon as text is typed, then saves the entry', (
    tester,
  ) async {
    var savedCalls = 0;
    await openDialog(tester, () => savedCalls++);

    // Pick a mood and symptom first, the order that left Save stuck.
    await tester.tap(find.text('😢 Sad'));
    await tester.tap(find.text('Headache'));
    await tester.pump();
    expect(saveButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Rough day today');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('diary-save-button')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    expect(savedCalls, 1);
    expect(find.text('Saved to your diary'), findsOneWidget);

    final profile = await tester.runAsync(
      () => HealthProfileService().loadProfile(),
    );
    final entry = profile!.diaryEntries.single;
    expect(entry.text, 'Rough day today');
    expect(entry.mood, '😢 Sad');
    expect(entry.symptomTags, ['Headache']);
  });

  testWidgets('Save goes back to disabled when the text is cleared', (
    tester,
  ) async {
    await openDialog(tester, () {});

    await tester.enterText(find.byType(TextField), 'hello');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNotNull);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNull);
  });
}
