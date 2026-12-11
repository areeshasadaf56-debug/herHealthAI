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
    HealthProfileService().resetQueueForTest();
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

  /// The save runs real async work (prefs, profile queue), so give it
  /// real time, pumping between slices, until the dialog has closed and
  /// any follow-up (snackbar, support card) has rendered.
  Future<void> settleSave(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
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
    await settleSave(tester);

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

  testWidgets('a heavy entry shows the support card after saving', (
    tester,
  ) async {
    var savedCalls = 0;
    await openDialog(tester, () => savedCalls++);

    await tester.enterText(
      find.byType(TextField),
      'i hate myself and everyone around me',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-save-button')));
    await settleSave(tester);

    // Saved first, then the card -- it never blocks the save.
    expect(savedCalls, 1);
    final dialog = find.byKey(const ValueKey('diary-support-dialog'));
    expect(dialog, findsOneWidget);
    expect(find.textContaining('Umang'), findsOneWidget);
    expect(find.textContaining('0311 7786264'), findsOneWidget);

    await tester.tap(find.text('Thank you'));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  testWidgets('an ordinary entry shows no support card', (tester) async {
    await openDialog(tester, () {});

    await tester.enterText(find.byType(TextField), 'Cramps were bad today');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-save-button')));
    await settleSave(tester);

    expect(find.byKey(const ValueKey('diary-support-dialog')), findsNothing);
  });
}
