import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cycle_insights.dart';
import '../providers/cycle_provider.dart';
import '../utils/app_dates.dart';
import '../widgets/mascot/kali_mascot.dart';
import 'app_lock.dart';
import 'auth_session.dart';
import 'pattern_insights.dart' show findPatterns;

/// One full-screen pop-up from Kali, the mascot.
///
/// Texts are English templates; the card translates them (see
/// ur_extra.dart). [key] decides "once": a moment with a key that was
/// already shown for this account never shows again.
@immutable
class MascotMoment {
  const MascotMoment({
    required this.key,
    required this.tag,
    required this.message,
    required this.button,
    this.args,
    this.secondary = 'Not now',
    this.mood = KaliMood.wave,
    this.prop = Icons.favorite_rounded,
    this.celebrate = false,
    this.navigateTo,
    this.onOpen = false,
  });

  final String key;

  /// Small label above the speech bubble, e.g. "Daily check-in".
  final String tag;
  final String message;
  final Map<String, Object?>? args;
  final String button;
  final String? secondary;
  final KaliMood mood;

  /// A little floating badge beside Kali (a drop for period days...).
  final IconData prop;

  /// Confetti when the card opens.
  final bool celebrate;

  /// Tab / tool name (HomeShell router) the main button opens.
  final String? navigateTo;

  /// An app-open moment: at most one of these per app run.
  final bool onOpen;

  // ---- The moments ----

  static String _day(DateTime d) => LoggingStreak.keyFor(d);

  /// Once a day, on opening the app, when nothing is logged yet today.
  factory MascotMoment.dailyCheckIn(DateTime today) => MascotMoment(
    key: 'checkin:${_day(today)}',
    tag: 'Daily check-in',
    message:
        "With each check-in, you'll understand your body a little better. "
        "Let's start with today!",
    button: "I'm ready!",
    secondary: 'Later',
    prop: Icons.wb_sunny_rounded,
    onOpen: true,
  );

  /// One to three days before the predicted period.
  factory MascotMoment.periodSoon(int days, DateTime due) => MascotMoment(
    key: 'period-soon:${_day(due)}',
    tag: 'Period coming up',
    message: days == 1
        ? 'Heads up! Your period may start tomorrow. Keep pads and a warm '
              'drink close.'
        : 'Heads up! Your period may start in about {n} days. Keep pads '
              'and a warm drink close.',
    args: {'n': days},
    button: 'Thanks, Kali!',
    secondary: null,
    prop: Icons.water_drop_rounded,
    onOpen: true,
  );

  /// The predicted start day.
  factory MascotMoment.periodDue(DateTime due) => MascotMoment(
    key: 'period-due:${_day(due)}',
    tag: 'Period predicted today',
    message:
        'Your period is predicted to start today. Tap below when it '
        'begins so I can learn your rhythm.',
    button: 'Open cycle tracker',
    prop: Icons.water_drop_rounded,
    navigateTo: 'ovulation',
    onOpen: true,
  );

  /// A period start was logged today or yesterday.
  factory MascotMoment.periodStarted(DateTime start) => MascotMoment(
    key: 'period-start:${_day(start)}',
    tag: 'Period started',
    message:
        'Your period has started. Be gentle with yourself today: rest, '
        'warmth and water all help.',
    button: "I'll take care",
    secondary: null,
    mood: KaliMood.cozy,
    prop: Icons.local_cafe_rounded,
  );

  /// Logging streak milestones.
  static const streakMilestones = [3, 7, 14, 30];

  factory MascotMoment.streak(int days, DateTime runStart) => MascotMoment(
    key: 'streak:$days:${_day(runStart)}',
    tag: '{n}-day streak',
    message:
        "{n} days in a row! You're really getting to know your body. "
        'Keep it up!',
    args: {'n': days},
    button: 'Yay!',
    secondary: null,
    mood: KaliMood.cheer,
    prop: Icons.local_fire_department_rounded,
    celebrate: true,
  );

  /// The very first diary entry on this account.
  factory MascotMoment.firstDiaryEntry() => const MascotMoment(
    key: 'first-diary',
    tag: 'First diary entry',
    message:
        'Your first diary entry! Writing things down helps you spot '
        'patterns over time.',
    button: 'Lovely!',
    secondary: null,
    mood: KaliMood.cheer,
    prop: Icons.auto_stories_rounded,
    celebrate: true,
  );

  /// The end of sign-up.
  factory MascotMoment.signUpFinished({String? name}) => MascotMoment(
    key: 'signup',
    tag: "You're all set!",
    message: (name ?? '').trim().isEmpty
        ? "Welcome to Wellness Saheli. I'm Kali, and I'll cheer you on "
              'along the way.'
        : "Welcome to Wellness Saheli, {name}. I'm Kali, and I'll cheer "
              'you on along the way.',
    args: {'name': name?.trim()},
    button: "Let's go",
    secondary: null,
    mood: KaliMood.cheer,
    prop: Icons.favorite_rounded,
    celebrate: true,
  );

  /// Enough logs for this week's "Saheli noticed" read. Once a week
  /// (keyed by the week's Monday).
  factory MascotMoment.weeklyInsights(DateTime weekStart) => MascotMoment(
    key: 'insights:${_day(weekStart)}',
    tag: 'Weekly insights',
    message:
        'Your weekly insights are ready! Open "Saheli noticed" on Home '
        'to see the patterns in your week.',
    button: 'Show me',
    prop: Icons.auto_awesome_rounded,
    navigateTo: 'home',
    onOpen: true,
  );
}

/// Decides which Kali moment (if any) to show, and remembers which were
/// shown so each one appears once.
class MascotMoments {
  MascotMoments._();

  /// Off under `flutter test` (no surprise dialogs or timers in widget
  /// tests); tests that exercise Kali switch it on.
  static bool enabled = !_inFlutterTest;

  static bool get _inFlutterTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static bool _openMomentShown = false;
  static bool _showing = false;
  static DateTime? _lastShownAt;

  /// Test hook.
  @visibleForTesting
  static void resetRun() {
    _openMomentShown = false;
    _showing = false;
    _lastShownAt = null;
  }

  static String _prefKey(String key) {
    final user = AuthSession.userId;
    return 'kali_seen:${user ?? '_'}:$key';
  }

  static const _offKey = 'kali_popups_off';

  /// Her choice in App settings: "Kali's pop-ups" on or off.
  static Future<bool> popupsOn() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_offKey) ?? false);
  }

  static Future<void> setPopupsOn(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offKey, !on);
  }

  static Future<bool> seen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey(key)) ?? false;
  }

  static Future<void> markSeen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey(key), true);
  }

  /// Whether a moment may be shown right now (ignores "seen").
  static bool canShowNow(MascotMoment m, DateTime now) {
    if (!enabled || _showing) return false;
    if (AppLock.instance.locked) return false;
    if (m.onOpen && _openMomentShown) return false;
    // Never two cards back to back.
    final last = _lastShownAt;
    if (last != null && now.difference(last) < const Duration(seconds: 45)) {
      return false;
    }
    return true;
  }

  /// Shows [m] through [present] if it is allowed and not seen yet.
  /// Returns true when it was shown.
  static Future<bool> offer(
    MascotMoment m,
    Future<void> Function(MascotMoment) present,
  ) async {
    if (!canShowNow(m, DateTime.now())) return false;
    if (!await popupsOn()) return false;
    if (await seen(m.key)) return false;
    if (!canShowNow(m, DateTime.now())) return false;
    _showing = true;
    if (m.onOpen) _openMomentShown = true;
    // Marked before showing: closing the app mid-card still counts.
    await markSeen(m.key);
    try {
      await present(m);
    } finally {
      _showing = false;
      _lastShownAt = DateTime.now();
    }
    return true;
  }

  /// Moments her cycle data calls for right now, most important first.
  /// Pure: everything comes from [cycle] and [now].
  static List<MascotMoment> candidates(CycleProvider cycle, DateTime now) {
    final out = <MascotMoment>[];
    final today = dateOnly(now);

    final start = cycle.cycleData.lastPeriodStart;
    if (start != null) {
      final since = daysBetween(start, today);
      if (since >= 0 && since <= 1) {
        out.add(MascotMoment.periodStarted(dateOnly(start)));
      } else {
        final due = DateTime(
          start.year,
          start.month,
          start.day + cycle.cycleLength,
        );
        final until = daysBetween(today, due);
        if (until == 0) {
          out.add(MascotMoment.periodDue(due));
        } else if (until >= 1 && until <= 3) {
          out.add(MascotMoment.periodSoon(until, due));
        }
      }
    }

    final streak = LoggingStreak.fromLogs(cycle.dailyLogs, now);
    if (streak.loggedToday &&
        MascotMoment.streakMilestones.contains(streak.currentRun)) {
      final runStart = DateTime(
        today.year,
        today.month,
        today.day - streak.currentRun + 1,
      );
      out.add(MascotMoment.streak(streak.currentRun, runStart));
    }

    if (findPatterns(
      cycle: cycle.cycleData,
      logs: cycle.dailyLogs,
      periodStarts: cycle.periodStarts,
      now: now,
    ).hasEnoughData) {
      final monday = DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - DateTime.monday),
      );
      out.add(MascotMoment.weeklyInsights(monday));
    }

    if (cycle.isLoaded && !streak.loggedToday) {
      out.add(MascotMoment.dailyCheckIn(today));
    }
    return out;
  }
}
