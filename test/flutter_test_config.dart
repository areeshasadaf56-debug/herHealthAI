import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Runs before every test file (see `flutter_test_config.dart` in the
/// flutter_test docs).
///
/// google_fonts loads each face lazily, the first time a widget asks for
/// it. Loading a face makes the engine send a "fontsChange" message, and
/// newer Flutter versions answer that by scheduling a relayout frame for
/// every text widget on screen. When that happens inside a widget test,
/// the frame is still pending when the test ends and the test fails with
/// "An animation is still running even after the widget tree was
/// disposed", even though nothing in the app is wrong.
///
/// Loading every bundled face here, before any widget exists, means no
/// font load (and no extra frame) can land in the middle of a test.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const weights = [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ];
  for (final w in weights) {
    GoogleFonts.montserrat(fontWeight: w);
    GoogleFonts.notoNaskhArabic(fontWeight: w);
    GoogleFonts.playfairDisplay(fontWeight: w);
  }
  GoogleFonts.playfairDisplay(
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
  );
  GoogleFonts.playfairDisplay(
    fontWeight: FontWeight.w600,
    fontStyle: FontStyle.italic,
  );
  await GoogleFonts.pendingFonts();

  // A phone whose secure storage works, so every test runs with her data
  // encrypted, as in the real app.
  FlutterSecureStorage.setMockInitialValues({});

  await testMain();
}
