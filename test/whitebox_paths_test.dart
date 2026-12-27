// White box path tests: every branch of the logic the other tests barely
// reached. Each group names the function it walks through. The faults these
// (and test/whitebox_defects_test.dart) led to are listed in
// QA_Documentation/White_Box_Test_Report.md.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/ai_checkin_screen.dart';
import 'package:wellness_saheli/screens/app_lock_settings_screen.dart';
import 'package:wellness_saheli/screens/data_privacy_screen.dart';
import 'package:wellness_saheli/screens/endo_screen.dart';
import 'package:wellness_saheli/screens/forgot_password_screen.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';
import 'package:wellness_saheli/services/ai_service.dart';
import 'package:wellness_saheli/services/api_error.dart';
import 'package:wellness_saheli/services/app_lock.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/chat_nav_hints.dart';
import 'package:wellness_saheli/services/eligibility_api_service.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/theme/app_theme.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

http.Response _json(Object? body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: _jsonHeaders);

/// Runs [body] with every HTTP request answered by [handler].
Future<T> _withServer<T>(
  Future<http.Response> Function(http.Request) handler,
  Future<T> Function() body,
) => http.runWithClient(body, () => MockClient(handler));

Future<void> _signIn({Duration valid = const Duration(days: 1)}) =>
    AuthSession.update(
      token: 'tok-1',
      userId: 'u1',
      expiresAt: DateTime.now().add(valid),
    );

Matcher _throwsMessage(String part) => throwsA(
  predicate((e) => e.toString().contains(part), 'message contains "$part"'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
    await AuthSession.clear();
    HealthProfileService().discardCachedProfile();
    AppLock.instance.resetForTest();
    AppLock.biometricOverride = null;
  });

  group('AiService.sendMessage', () {
    Future<Object> failure(
      Future<http.Response> Function(http.Request) handler,
    ) => _withServer(handler, () async {
      try {
        await AiService().sendMessage(message: 'hi', history: const []);
      } catch (e) {
        return e;
      }
      return 'no error';
    });

    test('signed out: asks her to sign in, sends nothing', () async {
      var calls = 0;
      final e = await failure((_) async {
        calls++;
        return _json({});
      });
      expect(e, isA<AuthRequiredException>());
      expect('$e', 'Please sign in to use AI Check-in.');
      expect(calls, 0);
    });

    test('expired session: cleared, sends nothing', () async {
      await _signIn(valid: const Duration(minutes: -1));
      var calls = 0;
      final e = await failure((_) async {
        calls++;
        return _json({});
      });
      expect(e, isA<AuthRequiredException>());
      expect('$e', contains('expired'));
      expect(calls, 0);
      expect(AuthSession.token, isNull);
    });

    test('success: sends every part and reads every field', () async {
      await _signIn();
      late http.Request sent;
      final r = await _withServer(
        (q) async {
          sent = q;
          return _json({
            'reply': 'Hello',
            'profile_updates': {'age': 28},
            'suggested_tab': 'pcos',
            'suggested_tab_reason': 'why',
            'crisis_concern': true,
            'medical_emergency_concern': true,
          });
        },
        () => AiService().sendMessage(
          message: 'hi',
          language: 'ur',
          history: [
            ConversationEntry(
              role: 'user',
              message: 'before',
              timestamp: DateTime(2026),
            ),
          ],
          profileContext: {'age': 27},
          attachment: const ChatAttachment(
            fileName: 'a.txt',
            mimeType: 'text/plain',
            base64Data: 'aGk=',
          ),
        ),
      );
      expect(sent.url.path, endsWith('/chat'));
      expect(sent.headers['Authorization'], 'Bearer tok-1');
      expect(jsonDecode(sent.body), {
        'message': 'hi',
        'language': 'ur',
        'history': [
          {'role': 'user', 'message': 'before'},
        ],
        'profile_context': {'age': 27},
        'attachment': {
          'file_name': 'a.txt',
          'mime_type': 'text/plain',
          'data_base64': 'aGk=',
        },
      });
      expect(r.reply, 'Hello');
      expect(r.profileUpdates, {'age': 28});
      expect(r.suggestedTab, 'pcos');
      expect(r.suggestedTabReason, 'why');
      expect(r.crisisConcern, isTrue);
      expect(r.medicalEmergencyConcern, isTrue);
    });

    test('success with nothing optional: safe defaults', () async {
      await _signIn();
      late http.Request sent;
      final r = await _withServer((q) async {
        sent = q;
        return _json({});
      }, () => AiService().sendMessage(message: 'hi', history: const []));
      final body = jsonDecode(sent.body) as Map;
      expect(body.containsKey('profile_context'), isFalse);
      expect(body.containsKey('attachment'), isFalse);
      expect(r.reply, '');
      expect(r.profileUpdates, isNull);
      expect(r.crisisConcern, isFalse);
      expect(r.medicalEmergencyConcern, isFalse);
    });

    test('401: signs her out', () async {
      await _signIn();
      final e = await failure((_) async => _json({'detail': 'no'}, 401));
      expect(e, isA<AuthRequiredException>());
      expect(AuthSession.token, isNull);
    });

    test('429: only the daily limit is a ChatLimitException', () async {
      await _signIn();
      final limit = await failure(
        (_) async => _json({'code': 'chat_limit', 'detail': 'x'}, 429),
      );
      expect(limit, isA<ChatLimitException>());
      expect('$limit', contains('free chats'));

      final busy = await failure(
        (_) async => _json({'detail': 'Too many requests.'}, 429),
      );
      expect(busy, isNot(isA<ChatLimitException>()));
      expect('$busy', 'Too many requests.');
    });

    test('other statuses: the detail, plain words, or the status', () async {
      await _signIn();
      expect(
        '${await failure((_) async => _json({'detail': 'Not set up.'}, 503))}',
        'Not set up.',
      );
      expect(
        '${await failure((_) async => _json({'detail': 'AI service error: Connection error.'}, 502))}',
        "Saheli couldn't reply just now. Please try again in a moment.",
      );
      expect(
        '${await failure((_) async => http.Response('<html>', 500))}',
        contains('HTTP 500'),
      );
      expect(
        '${await failure((_) async => _json({
          'detail': [
            {'msg': 'x'},
          ],
        }, 422))}',
        contains('HTTP 422'),
      );
    });

    test('no connection and timeout have their own messages', () async {
      await _signIn();
      expect(
        '${await failure((_) async => throw http.ClientException('x'))}',
        contains('check your internet'),
      );
      expect(
        '${await failure((_) async => throw TimeoutException('x'))}',
        contains('too long'),
      );
    });
  });

  group('chat navigation hints', () {
    test('every tab name the server may send, and unknown ones', () {
      for (final t in [
        'pcos',
        'endo',
        'diary',
        'protection',
        'ovulation',
        'cycle',
        'learn',
      ]) {
        expect(chatNavHintForTab(t)?.target, t);
      }
      expect(chatNavHintForTab('settings'), isNull);
      expect(chatNavHintForTab(null), isNull);
    });

    // One phrase per alternative group, plus the order rules.
    const cases = {
      'open my diary': 'diary',
      'ڈائری کھولو': 'diary',
      'Do I have PCOS?': 'pcos',
      'I have facial hair': 'pcos',
      'my periods are irregular': 'pcos',
      'irregular cycle': 'pcos',
      'very painful periods': 'endo',
      'pelvic pain again': 'endo',
      'birth control options': 'protection',
      'are condoms safe': 'protection',
      'when do I ovulate': 'ovulation',
      'trying to get pregnant': 'ovulation',
      'when is my next period': 'cycle',
      'I want to learn about sleep': 'learn',
      // The specific topic wins over the broad one.
      'write down my next period': 'diary',
      'late period and pcos': 'pcos',
    };
    cases.forEach((text, target) {
      test('"$text" opens $target', () {
        expect(detectChatNavHint(userText: text)?.target, target);
      });
    });

    test('her words come first, then the reply, then nothing', () {
      expect(
        detectChatNavHint(
          userText: 'am I fertile',
          replyText: 'PCOS can matter',
        )?.target,
        'ovulation',
      );
      expect(
        detectChatNavHint(
          userText: 'hello',
          replyText: 'Try the diary',
        )?.target,
        'diary',
      );
      expect(detectChatNavHint(userText: '  '), isNull);
      expect(detectChatNavHint(userText: 'hello', replyText: 'hi'), isNull);
    });
  });

  group('MethodResult.fromJson', () {
    test('every key name for the label', () {
      for (final k in [
        'method_label',
        'methodLabel',
        'label',
        'method',
        'method_name',
        'name',
      ]) {
        expect(MethodResult.fromJson({k: 'Pill'}).methodLabel, 'Pill');
      }
      expect(
        () => MethodResult.fromJson({'category': 1}),
        throwsFormatException,
      );
    });

    test('every form of the category', () {
      int? cat(Object? v) =>
          MethodResult.fromJson({'name': 'x', 'category': v}).category;
      expect(cat(4), 4);
      expect(cat(3.0), 3);
      expect(cat('Category 2'), 2);
      expect(cat('none'), isNull);
      expect(cat(null), isNull);
      expect(cat(true), isNull);
      for (final k in ['rating', 'result', 'value']) {
        expect(MethodResult.fromJson({'name': 'x', k: 1}).category, 1);
      }
    });

    test('pending review and note', () {
      final r = MethodResult.fromJson({
        'name': 'x',
        'pending_review': true,
        'note': 'n',
      });
      expect(r.pendingReview, isTrue);
      expect(r.note, 'n');
      expect(MethodResult.fromJson({'name': 'x'}).pendingReview, isFalse);
    });
  });

  group('EligibilityApiService', () {
    final api = EligibilityApiService();

    test('reads the three lists', () async {
      await _withServer(
        (q) async => switch (q.url.pathSegments.last) {
          'conditions' => _json([
            {'id': 'a', 'label': 'A'},
          ]),
          'methods_reference' => _json([
            {'id': 'm', 'label': 'M'},
          ]),
          _ => _json([
            {'method': 'IUD', 'typical_use_failure_percent': 0.8, 'note': 'n'},
          ]),
        },
        () async {
          final c = (await api.fetchConditions()).single;
          expect((c.id, c.label), ('a', 'A'));
          final m = (await api.fetchMethodsReference()).single;
          expect((m.id, m.label), ('m', 'M'));
          final e = (await api.fetchEffectiveness()).single;
          expect(
            (e.method, e.typicalUseFailurePercent, e.note),
            ('IUD', 0.8, 'n'),
          );
        },
      );
    });

    test('a refused, broken or missing answer gives a plain message', () async {
      final calls = <Future<Object> Function()>[
        api.fetchConditions,
        api.fetchMethodsReference,
        api.fetchEffectiveness,
      ];
      for (final call in calls) {
        await _withServer(
          (_) async => _json({}, 503),
          () => expectLater(call(), _throwsMessage('HTTP 503')),
        );
        await _withServer(
          (_) async => http.Response('<html>', 200),
          () => expectLater(call(), _throwsMessage(ApiError.unreadable)),
        );
        await _withServer(
          (_) async => throw http.ClientException('down'),
          () => expectLater(call(), _throwsMessage(ApiError.network)),
        );
      }
    });

    test('checkEligibility: a list, or a list under any known key', () async {
      final row = {'method_label': 'Pill', 'category': 4};
      final bodies = <Object>[
        [row],
        for (final k in ['results', 'methods', 'data', 'eligibility'])
          {
            k: [row],
          },
      ];
      for (final body in bodies) {
        late http.Request sent;
        final r = await _withServer((q) async {
          sent = q;
          return _json(body);
        }, () => api.checkEligibility(['a', 'b']));
        expect(jsonDecode(sent.body), {
          'condition_ids': ['a', 'b'],
        });
        expect((r.single.methodLabel, r.single.category), ('Pill', 4));
      }
    });

    test('checkEligibility: one bad row does not lose the others', () async {
      final r = await _withServer(
        (_) async => _json([
          'bad',
          {'category': 1},
          {'name': 'IUD', 'category': 2},
        ]),
        () => api.checkEligibility(['a']),
      );
      expect(r.single.methodLabel, 'IUD');
    });

    test('checkEligibility: errors', () async {
      Future<void> gives(http.Response r, String text) => _withServer(
        (_) async => r,
        () => expectLater(api.checkEligibility([]), _throwsMessage(text)),
      );
      await gives(_json({'detail': 'Pick one.'}, 400), 'Pick one.');
      await gives(_json({'detail': []}, 422), 'Could not check eligibility');
      await gives(http.Response('<html>', 500), 'Could not check eligibility');
      await gives(_json({'other': 1}), ApiError.unreadable);
      await gives(_json(5), ApiError.unreadable);
      await gives(http.Response('<html>', 200), ApiError.unreadable);
    });
  });

  group('CycleProvider account calls', () {
    late CycleProvider p;
    setUp(() async {
      p = CycleProvider();
      while (!p.isLoaded) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });

    Future<Map<String, String?>> all(
      Future<http.Response> Function(http.Request) handler,
    ) => _withServer(
      handler,
      () async => {
        'signUp': await p.signUp(
          name: 'A',
          email: 'a@b.co',
          password: 'secret1',
        ),
        'signIn': await p.signIn(email: 'a@b.co', password: 'secret1'),
        'request': (await p.requestVerificationCode(
          email: 'a@b.co',
          purpose: 'reset',
        )).error,
        'confirm': await p.confirmVerificationCode(
          email: 'a@b.co',
          purpose: 'signup',
          code: '123456',
        ),
        'reset': await p.resetPassword(
          email: 'a@b.co',
          code: '123456',
          newPassword: 'secret2',
        ),
      },
    );

    test('a plain detail is shown by every call', () async {
      final r = await all(
        (_) async => _json({'detail': 'Not this time.'}, 400),
      );
      expect(r.values.toSet(), {'Not this time.'});
      expect(p.isLoggedIn, isFalse);
    });

    test('a list of validation errors is never shown raw', () async {
      final r = await all(
        (_) async => _json({
          'detail': [
            {'msg': 'raw'},
          ],
        }, 422),
      );
      for (final e in r.entries) {
        expect(e.value, isNotNull, reason: e.key);
        expect(e.value, isNot(contains('raw')), reason: e.key);
      }
    });

    test('no connection and a web page answer are explained', () async {
      final down = await all((_) async => throw http.ClientException('x'));
      expect(down.values.toSet(), {ApiError.network});
      final page = await all((_) async => http.Response('<html>', 500));
      expect(page.values.toSet(), {ApiError.unreadable});
      expect(p.isLoggedIn, isFalse);
    });

    test('reset sends a clean email and code', () async {
      late Map<String, dynamic> body;
      final e = await _withServer(
        (q) async {
          body = jsonDecode(q.body) as Map<String, dynamic>;
          return _json({'status': 'ok'});
        },
        () => p.resetPassword(
          email: ' A@B.co ',
          code: ' 123456 ',
          newPassword: ' secret2 ',
        ),
      );
      expect(e, isNull);
      expect(body, {
        'email': 'a@b.co',
        'code': '123456',
        'new_password': ' secret2 ',
      });
    });
  });

  group('screens', () {
    Future<void> show(WidgetTester tester, Widget home) async {
      // Started here so its queue runs on the test's own clock.
      HealthProfileService().resetQueueForTest();
      tester.view.physicalSize = const Size(1000, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => CycleProvider()),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ],
          child: MaterialApp(theme: buildAppTheme(), home: home),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<void> say(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 100));
    }

    // The answers, in question order, as the screen words them.
    const options = [
      ['Barely', 'Painful, but', 'Severe', 'Very severe'],
      ['Rarely or never', 'Some days', 'Most days'],
      ['Does not apply', 'Not really', 'Sometimes', 'Most of the time'],
      ['No', 'Yes — pain'],
      ['No', 'Yes'],
      ['No', 'Yes'],
      ['None of these', 'Sometimes', 'Often or severe'],
      ['A few months', '6 months to 2', 'More than 2'],
      ["No, or I don't know", 'Yes'],
      ['Not applicable', 'Yes'],
    ];
    const doctor = 'Worth discussing with a doctor';
    const some = 'Some signs — keep tracking';
    const few = 'Few typical signs right now';

    // Decision table for the endometriosis check: answers, score, result.
    // The two boundaries are 4 (some signs) and 8 (see a doctor).
    const table = [
      ('nothing', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0, few),
      ('score 3', [0, 2, 0, 0, 0, 1, 0, 0, 0, 0], 3, few),
      ('score 4', [0, 2, 0, 0, 1, 1, 0, 0, 0, 0], 4, some),
      ('score 7, pain is handled', [1, 2, 2, 0, 0, 0, 2, 0, 0, 0], 7, some),
      ('score 8, pain is handled', [1, 2, 2, 0, 0, 1, 2, 0, 0, 0], 8, doctor),
      ('severe but recent', [2, 0, 0, 1, 0, 0, 0, 0, 0, 0], 4, some),
      ('severe and long standing', [2, 0, 0, 1, 0, 0, 0, 1, 0, 0], 5, doctor),
      // Answering "No" to toilet pain also counts here. That is the careful
      // side; see the open question in White_Box_Test_Report.md before
      // changing it.
      (
        'severe, long, no other sign',
        [2, 0, 0, 0, 0, 0, 0, 1, 0, 0],
        3,
        doctor,
      ),
      ('long standing, pain handled', [1, 1, 0, 0, 0, 0, 0, 2, 0, 0], 4, some),
    ];
    for (final (name, answers, score, verdict) in table) {
      testWidgets('endometriosis check: $name', (tester) async {
        await show(tester, const EndoScreen());
        await tester.tap(find.text('Detection'));
        await tester.pump(const Duration(milliseconds: 600));
        for (var q = 0; q < answers.length; q++) {
          final card = find
              .ancestor(
                of: find.textContaining(options[q].first),
                matching: find.byType(Wrap),
              )
              .evaluate()
              .toList();
          // Cards that share a first answer ("No") are told apart by order.
          final same = [
            for (var i = 0; i < q; i++)
              if (options[i].first == options[q].first) i,
          ].length;
          final wraps = options[q].first == 'No'
              ? [
                  for (final e in find.byType(Wrap).evaluate())
                    if (find
                        .descendant(
                          of: find.byWidget(e.widget),
                          matching: find.text('No'),
                        )
                        .evaluate()
                        .isNotEmpty)
                      e,
                ]
              : card;
          final wrap = find.byWidget(wraps[same].widget);
          await tester.tap(
            find
                .descendant(of: wrap, matching: find.byType(GestureDetector))
                .at(answers[q]),
          );
          await tester.pump();
        }
        await tester.tap(find.text('See my results'));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.textContaining('$score/19'), findsOneWidget);
        expect(find.text(verdict), findsOneWidget);
      });
    }

    testWidgets('endometriosis check: no result until all are answered', (
      tester,
    ) async {
      await show(tester, const EndoScreen());
      await tester.tap(find.text('Detection'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('See my results'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('/19'), findsNothing);
    });

    testWidgets('forgot password: every check, then success', (tester) async {
      final sent = <String>[];
      await _withServer(
        (q) async {
          sent.add(q.url.pathSegments.last);
          return q.url.path.endsWith('/reset_password')
              ? _json({'status': 'ok'})
              : _json({'status': 'sent', 'dev_code': '654321'});
        },
        () async {
          await show(tester, const ForgotPasswordScreen());
          Future<void> press(String label) async {
            await tester.tap(find.text(label).last);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 100));
          }

          await press('Send Code');
          expect(find.text('Please enter your email.'), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'nope');
          await press('Send Code');
          expect(
            find.text('Please enter a valid email address.'),
            findsOneWidget,
          );
          expect(sent, isEmpty);

          await tester.enterText(find.byType(TextField), 'a@b.co');
          await press('Send Code');
          expect(find.textContaining('654321'), findsOneWidget);

          Future<void> fill(String code, String pw, String again) async {
            await tester.enterText(find.byType(TextField).at(0), code);
            await tester.enterText(find.byType(TextField).at(1), pw);
            await tester.enterText(find.byType(TextField).at(2), again);
            await press('Reset Password');
          }

          await fill('', 'secret12', 'secret12');
          expect(find.text('Please fill in all fields.'), findsOneWidget);
          await fill('654321', '1234567', '1234567');
          expect(find.textContaining('at least 8'), findsWidgets);
          await fill('654321', 'secret12', 'secret13');
          expect(find.text('Passwords do not match.'), findsOneWidget);
          expect(sent, hasLength(1));

          await fill('654321', 'secret12', 'secret12');
          expect(find.text('Your password has been updated.'), findsOneWidget);
          expect(sent.last, 'reset_password');
          // Let the resend countdown finish.
          await tester.pump(const Duration(seconds: 1));
          for (var i = 0; i < 60; i++) {
            await tester.pump(const Duration(seconds: 1));
          }
        },
      );
    });

    testWidgets('chat: crisis words show help before any answer', (
      tester,
    ) async {
      await _signIn();
      final answer = Completer<http.Response>();
      await _withServer(
        (q) async {
          if (q.url.path.endsWith('/chat')) return answer.future;
          return _json({}, 503);
        },
        () async {
          await show(tester, const Scaffold(body: AiCheckinScreen()));
          await say(tester, 'I want to kill myself');
          expect(
            find.text('You matter, and support is available'),
            findsOneWidget,
          );
          // Still there when the request fails, and her words are kept once.
          answer.complete(_json({'detail': 'Busy.'}, 503));
          await tester.pump(const Duration(seconds: 1));
          expect(
            find.text('You matter, and support is available'),
            findsOneWidget,
          );
          expect(find.text('Busy.'), findsOneWidget);
          expect(find.text('I want to kill myself'), findsOneWidget);
        },
      );
    });

    for (final (crisis, emergency) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      testWidgets('chat: server flags crisis $crisis, emergency $emergency', (
        tester,
      ) async {
        await _signIn();
        await _withServer(
          (q) async => q.url.path.endsWith('/chat')
              ? _json({
                  'reply': 'I hear you',
                  'suggested_tab': 'pcos',
                  'crisis_concern': crisis,
                  'medical_emergency_concern': emergency,
                })
              : _json({}, 503),
          () async {
            await show(tester, const Scaffold(body: AiCheckinScreen()));
            await say(tester, 'hello there');
            for (var i = 0; i < 20; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(find.text('I hear you'), findsOneWidget);
            expect(
              find.text('You matter, and support is available'),
              crisis ? findsOneWidget : findsNothing,
            );
            expect(
              find.text('This may need urgent medical care'),
              emergency ? findsOneWidget : findsNothing,
            );
            // Let the background save's retries finish.
            await tester.pump(const Duration(minutes: 5));
          },
        );
      });
    }

    testWidgets('chat: the daily limit is explained', (tester) async {
      await _signIn();
      await _withServer(
        (q) async => q.url.path.endsWith('/chat')
            ? _json({'code': 'chat_limit', 'detail': 'x'}, 429)
            : _json({}, 503),
        () async {
          await show(tester, const Scaffold(body: AiCheckinScreen()));
          await say(tester, 'hello there');
          await tester.pump(const Duration(seconds: 1));
          expect(find.textContaining("today's free chats"), findsWidgets);
          expect(find.text('hello there'), findsOneWidget);
        },
      );
    });

    // WB-A11: these dialogs could not be drawn in a debug build.
    testWidgets('delete my data: cancel, server error, success', (
      tester,
    ) async {
      await _signIn();
      var deletes = 0;
      var status = 500;
      await _withServer(
        (q) async {
          if (q.method == 'DELETE') {
            deletes++;
            return _json({}, status);
          }
          return _json({}, 503);
        },
        () async {
          await show(tester, const DataPrivacyScreen());
          Future<void> settle() async {
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 250));
            }
          }

          Future<void> openDialog() async {
            await tester.tap(find.text('Delete my data from the server'));
            await settle();
            expect(find.byKey(const ValueKey('confirm-hold')), findsOneWidget);
          }

          Future<void> hold(Duration time) async {
            final g = await tester.startGesture(
              tester.getCenter(find.byKey(const ValueKey('confirm-hold'))),
            );
            await tester.pump(const Duration(milliseconds: 200));
            await tester.pump(time);
            await tester.pump();
            await g.up();
            await settle();
          }

          await openDialog();
          await tester.tap(find.text('Cancel'));
          await settle();
          expect(deletes, 0);

          await openDialog();
          await hold(const Duration(milliseconds: 300));
          expect(deletes, 0, reason: 'let go too early');
          await hold(const Duration(seconds: 2));
          expect(deletes, 1);
          expect(AuthSession.token, 'tok-1', reason: 'nothing was removed');
          expect(find.byType(SignInScreen), findsNothing);

          status = 200;
          await tester.pump(const Duration(seconds: 6));
          await openDialog();
          await hold(const Duration(seconds: 2));
          expect(deletes, 2);
          expect(AuthSession.token, isNull);
          expect(find.byType(SignInScreen), findsOneWidget);
          await tester.pump(const Duration(minutes: 5));
        },
      );
    });

    testWidgets('delete my account: only after sliding to the end', (
      tester,
    ) async {
      await _signIn();
      final deleted = <String>[];
      await _withServer(
        (q) async {
          if (q.method == 'DELETE') deleted.add(q.url.pathSegments.last);
          return _json({}, q.method == 'DELETE' ? 200 : 503);
        },
        () async {
          await show(tester, const DataPrivacyScreen());
          Future<void> settle() async {
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 250));
            }
          }

          await tester.tap(find.text('Delete my account permanently'));
          await settle();
          final slide = find.byKey(const ValueKey('confirm-slide'));
          final start = tester.getTopLeft(slide) + const Offset(28, 28);
          await tester.dragFrom(start, const Offset(60, 0));
          await settle();
          expect(deleted, isEmpty);
          await tester.dragFrom(start, const Offset(900, 0));
          await settle();
          expect(deleted, ['account']);
          expect(AuthSession.token, isNull);
          expect(find.byType(SignInScreen), findsOneWidget);
          await tester.pump(const Duration(minutes: 5));
        },
      );
    });

    testWidgets('app lock settings: on, refused with a wrong PIN, off', (
      tester,
    ) async {
      await show(tester, const AppLockSettingsScreen());
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      Future<void> enter(String pin) async {
        for (final d in pin.split('')) {
          await tester.tap(find.text(d));
          await tester.pump();
        }
        await settle();
      }

      final sw = find.byKey(const ValueKey('app-lock-switch'));
      await tester.tap(sw);
      await settle();
      await enter('1234');
      expect(find.text('Enter it again'), findsOneWidget);
      await enter('1235');
      expect(AppLock.instance.enabled, isFalse, reason: 'PINs differ');
      await enter('1234');
      if (!AppLock.instance.enabled) await enter('1234');
      expect(AppLock.instance.enabled, isTrue);
      expect(find.text('Change PIN'), findsOneWidget);

      await tester.tap(sw);
      await settle();
      expect(find.text('Enter your current PIN'), findsOneWidget);
      await enter('0000');
      expect(AppLock.instance.enabled, isTrue);
      expect(find.text('Wrong PIN.'), findsOneWidget);

      await tester.tap(sw);
      await settle();
      await enter('1234');
      expect(AppLock.instance.enabled, isFalse);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
