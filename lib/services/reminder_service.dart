import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/cycle_insights.dart';
import 'health_store.dart';

/// Which reminders she wants. The master on/off switch stays
/// CycleProvider.remindersEnabled (the existing Settings toggle); these
/// are the individual kinds under it. Stored per device, since
/// notifications are a device thing.
class ReminderSettings {
  final bool dailyLog;
  final int dailyLogHour;
  final int dailyLogMinute;
  final bool periodHeadsUp;
  final bool fertileHeadsUp;
  final bool pill;
  final int pillHour;
  final int pillMinute;

  /// Hides cycle words on the lock screen: a shared phone is common,
  /// and "your period starts in 2 days" is nobody else's business.
  final bool discreet;

  const ReminderSettings({
    this.dailyLog = true,
    this.dailyLogHour = 20,
    this.dailyLogMinute = 0,
    this.periodHeadsUp = true,
    this.fertileHeadsUp = false,
    this.pill = false,
    this.pillHour = 21,
    this.pillMinute = 0,
    this.discreet = false,
  });

  ReminderSettings copyWith({
    bool? dailyLog,
    int? dailyLogHour,
    int? dailyLogMinute,
    bool? periodHeadsUp,
    bool? fertileHeadsUp,
    bool? pill,
    int? pillHour,
    int? pillMinute,
    bool? discreet,
  }) => ReminderSettings(
    dailyLog: dailyLog ?? this.dailyLog,
    dailyLogHour: dailyLogHour ?? this.dailyLogHour,
    dailyLogMinute: dailyLogMinute ?? this.dailyLogMinute,
    periodHeadsUp: periodHeadsUp ?? this.periodHeadsUp,
    fertileHeadsUp: fertileHeadsUp ?? this.fertileHeadsUp,
    pill: pill ?? this.pill,
    pillHour: pillHour ?? this.pillHour,
    pillMinute: pillMinute ?? this.pillMinute,
    discreet: discreet ?? this.discreet,
  );

  Map<String, dynamic> toJson() => {
    'dailyLog': dailyLog,
    'dailyLogHour': dailyLogHour,
    'dailyLogMinute': dailyLogMinute,
    'periodHeadsUp': periodHeadsUp,
    'fertileHeadsUp': fertileHeadsUp,
    'pill': pill,
    'pillHour': pillHour,
    'pillMinute': pillMinute,
    'discreet': discreet,
  };

  factory ReminderSettings.fromJson(Map<String, dynamic> j) {
    const d = ReminderSettings();
    return ReminderSettings(
      dailyLog: j['dailyLog'] as bool? ?? d.dailyLog,
      dailyLogHour: j['dailyLogHour'] as int? ?? d.dailyLogHour,
      dailyLogMinute: j['dailyLogMinute'] as int? ?? d.dailyLogMinute,
      periodHeadsUp: j['periodHeadsUp'] as bool? ?? d.periodHeadsUp,
      fertileHeadsUp: j['fertileHeadsUp'] as bool? ?? d.fertileHeadsUp,
      pill: j['pill'] as bool? ?? d.pill,
      pillHour: j['pillHour'] as int? ?? d.pillHour,
      pillMinute: j['pillMinute'] as int? ?? d.pillMinute,
      discreet: j['discreet'] as bool? ?? d.discreet,
    );
  }
}

/// One notification the app intends to show. Built by [planReminders],
/// a pure function, so the scheduling rules are unit-tested without a
/// device (test/reminder_plan_test.dart).
class PlannedReminder {
  final int id;
  final DateTime when;
  final String title;
  final String body;

  /// Repeats every day at the same time (pill reminder).
  final bool daily;

  const PlannedReminder({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    this.daily = false,
  });

  @override
  String toString() => 'PlannedReminder($id, $when, $title)';
}

/// Everything [planReminders] needs about her cycle, copied out of
/// CycleProvider so the planner has no Flutter dependencies.
class ReminderInputs {
  final DateTime now;
  final DateTime? lastPeriodStart;
  final int cycleLength;
  final int ovulationDay;
  final CyclePrediction prediction;
  final LoggingStreak streak;
  final bool urdu;

  const ReminderInputs({
    required this.now,
    required this.lastPeriodStart,
    required this.cycleLength,
    required this.ovulationDay,
    required this.prediction,
    required this.streak,
    required this.urdu,
  });
}

class ReminderIds {
  static const periodHeadsUp = 1;
  static const fertileHeadsUp = 2;
  static const dailyLogFirst = 10; // 10..16, one per day for a week
  static const dailyLogDays = 7;
  static const pill = 20;

  static final all = [
    periodHeadsUp,
    fertileHeadsUp,
    for (var i = 0; i < dailyLogDays; i++) dailyLogFirst + i,
    pill,
  ];
}

/// Morning time for cycle heads-ups: early enough to plan the day,
/// late enough not to wake anyone.
const int _headsUpHour = 9;

List<PlannedReminder> planReminders(ReminderSettings s, ReminderInputs i) {
  String t(String en, String ur) => i.urdu ? ur : en;
  final out = <PlannedReminder>[];
  final now = i.now;
  final today = DateTime(now.year, now.month, now.day);
  DateTime at(DateTime day, int h, [int m = 0]) =>
      DateTime(day.year, day.month, day.day, h, m);

  const discreetTitle = 'Wellness Saheli';

  // --- Period heads-up: 2 days before the predicted start ---------------
  final start = i.lastPeriodStart;
  // However long ago the last period was logged (a pregnancy, a long
  // break), the loops below step forward until a date is still ahead: the
  // phone refuses a reminder in the past.
  final cycleLength = max(1, i.cycleLength);
  if (s.periodHeadsUp && start != null) {
    // The next due date that is still ahead (skip cycles already past).
    DateTime fireFor(DateTime due) =>
        at(DateTime(due.year, due.month, due.day - 2), _headsUpHour);
    var due = DateTime(start.year, start.month, start.day + cycleLength);
    while (!fireFor(due).isAfter(now)) {
      due = DateTime(due.year, due.month, due.day + cycleLength);
    }
    final fire = fireFor(due);
    final range = i.prediction.isLearned ? i.prediction.rangeDays : 3;
    out.add(
      PlannedReminder(
        id: ReminderIds.periodHeadsUp,
        when: fire,
        title: s.discreet
            ? discreetTitle
            : t('Period in about 2 days', 'تقریباً 2 دن میں ماہواری'),
        body: s.discreet
            ? t(
                'A gentle heads-up for the next few days. Open the app for details.',
                'اگلے چند دنوں کے لیے ایک یاد دہانی۔ تفصیل کے لیے ایپ کھولیں۔',
              )
            : t(
                'Expected within ±$range days. Pads, a warm drink and some rest might help you plan ahead.',
                'متوقع ±$range دن کے اندر۔ پیڈز، گرم مشروب اور آرام کی تیاری کر لیں۔',
              ),
      ),
    );
  }

  // --- Fertile window: the evening before it opens ----------------------
  if (s.fertileHeadsUp && start != null) {
    // Fertile window = ovulation day - 5 .. ovulation day + 1 (cycle days).
    final windowStartDay = (i.ovulationDay - 5).clamp(1, cycleLength);
    var cycleStart = DateTime(start.year, start.month, start.day);
    while (true) {
      final opens = DateTime(
        cycleStart.year,
        cycleStart.month,
        cycleStart.day + windowStartDay - 1,
      );
      final fire = at(DateTime(opens.year, opens.month, opens.day - 1), 19);
      if (fire.isAfter(now)) {
        out.add(
          PlannedReminder(
            id: ReminderIds.fertileHeadsUp,
            when: fire,
            title: s.discreet
                ? discreetTitle
                : t('Fertile window starts tomorrow', 'زرخیز دن کل سے شروع'),
            body: s.discreet
                ? t(
                    'You have a new update in the app.',
                    'ایپ میں آپ کے لیے نئی اپ ڈیٹ ہے۔',
                  )
                : t(
                    'Your most fertile days begin tomorrow, based on your cycle.',
                    'آپ کے چکر کے مطابق سب سے زیادہ زرخیز دن کل سے شروع ہو رہے ہیں۔',
                  ),
          ),
        );
        break;
      }
      cycleStart = DateTime(
        cycleStart.year,
        cycleStart.month,
        cycleStart.day + cycleLength,
      );
    }
  }

  // --- Daily log nudge: one per day for the next week -------------------
  // Scheduled one by one (not a repeating alarm) so today's is skipped
  // once she has already logged, and the wording can change.
  if (s.dailyLog) {
    final days = i.streak.daysThisWeek;
    final run = i.streak.currentRun;
    final toLearn = i.prediction.cyclesUntilLearned;
    final bodies = <String>[
      if (run >= 2)
        t(
          '$run days in a row. Keep it going with a 10-second check-in.',
          'مسلسل $run دن۔ 10 سیکنڈ کا چیک اِن کر کے جاری رکھیں۔',
        ),
      if (days > 0)
        t(
          "You've checked in $days of the last 7 days. How are you feeling today?",
          'آپ نے پچھلے 7 میں سے $days دن چیک اِن کیا۔ آج آپ کیسا محسوس کر رہی ہیں؟',
        ),
      if (toLearn > 0 && !s.discreet)
        t(
          'Every log helps Saheli learn your cycle. Just one tap for today.',
          'ہر اندراج سے سہیلی آپ کا چکر بہتر سمجھتی ہے۔ آج کے لیے بس ایک ٹیپ۔',
        ),
      t(
        'How was your day? One tap to log your mood.',
        'آج کا دن کیسا رہا؟ اپنا موڈ درج کرنے کے لیے ایک ٹیپ۔',
      ),
    ];
    for (var d = 0; d < ReminderIds.dailyLogDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final fire = at(day, s.dailyLogHour, s.dailyLogMinute);
      if (!fire.isAfter(now)) continue;
      if (d == 0 && i.streak.loggedToday) continue;
      out.add(
        PlannedReminder(
          id: ReminderIds.dailyLogFirst + d,
          when: fire,
          title: s.discreet
              ? discreetTitle
              : t('Daily check-in', 'روزانہ چیک اِن'),
          body: bodies[d % bodies.length],
        ),
      );
    }
  }

  // --- Pill: same time every day -----------------------------------------
  if (s.pill) {
    var fire = at(today, s.pillHour, s.pillMinute);
    if (!fire.isAfter(now)) {
      fire = at(
        DateTime(today.year, today.month, today.day + 1),
        s.pillHour,
        s.pillMinute,
      );
    }
    out.add(
      PlannedReminder(
        id: ReminderIds.pill,
        when: fire,
        title: s.discreet ? discreetTitle : t('Pill time', 'گولی کا وقت'),
        body: s.discreet
            ? t('Your daily reminder.', 'آپ کی روزانہ یاد دہانی۔')
            : t(
                "Time for today's pill. Taking it at the same time each day works best.",
                'آج کی گولی کا وقت۔ ہر روز ایک ہی وقت پر لینا بہترین ہے۔',
              ),
        daily: true,
      ),
    );
  }

  return out;
}

/// Talks to the phone's notification system. A no-op on the web build
/// and in tests, where there is nothing to schedule against.
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  static const _settingsKey = 'reminderSettings';
  static const _permissionAskedKey = 'reminderPermissionAsked';

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<bool>? _initFuture;

  /// Current settings, for the Settings screen to show.
  final ValueNotifier<ReminderSettings> settings = ValueNotifier(
    const ReminderSettings(),
  );

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> loadSettings() async {
    final prefs = await HealthStore.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return;
    try {
      settings.value = ReminderSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {}
  }

  Future<void> saveSettings(ReminderSettings s) async {
    settings.value = s;
    final prefs = await HealthStore.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(s.toJson()));
  }

  Future<bool> _init() async {
    if (!supported) return false;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Most users are in Pakistan; better than UTC if lookup fails.
        tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Permission is asked in context (see requestPermission), not
          // on first launch.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('ReminderService init failed: $e');
      _ready = false;
    }
    return _ready;
  }

  Future<bool> _ensureReady() => _initFuture ??= _init();

  /// Asks the OS for permission once. Returns false if she said no.
  Future<bool> requestPermission({bool force = false}) async {
    if (!await _ensureReady()) return false;
    final prefs = await HealthStore.getInstance();
    if (!force && (prefs.getBool(_permissionAskedKey) ?? false)) return true;
    await prefs.setBool(_permissionAskedKey, true);
    bool? granted;
    if (defaultTargetPlatform == TargetPlatform.android) {
      granted = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } else {
      granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
    return granted ?? true;
  }

  /// Cancels every reminder this app owns and schedules the current
  /// plan. Safe to call often: it is cheap and idempotent.
  Future<void> sync({required bool enabled, ReminderInputs? inputs}) async {
    if (!await _ensureReady()) return;
    try {
      for (final id in ReminderIds.all) {
        await _plugin.cancel(id: id);
      }
      if (!enabled || inputs == null) return;
      await requestPermission();

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'saheli_reminders',
          'Reminders',
          channelDescription:
              'Period heads-ups, daily check-in and pill reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          // Lock screen shows only the app name; the text appears once
          // the phone is unlocked.
          visibility: NotificationVisibility.private,
        ),
        iOS: DarwinNotificationDetails(),
      );

      for (final r in planReminders(settings.value, inputs)) {
        try {
          await _plugin.zonedSchedule(
            id: r.id,
            title: r.title,
            body: r.body,
            scheduledDate: tz.TZDateTime.from(r.when, tz.local),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: r.daily ? DateTimeComponents.time : null,
          );
        } catch (e) {
          // One that can't be set must not cost her the others.
          debugPrint('ReminderService: reminder ${r.id} not set: $e');
        }
      }
    } catch (e) {
      debugPrint('ReminderService sync failed: $e');
    }
  }
}
