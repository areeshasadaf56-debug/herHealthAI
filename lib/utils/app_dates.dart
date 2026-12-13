/// Date helpers for cycle math (task 3.4) and date display formatting
/// (task 6.2).
///
/// All cycle-day arithmetic previously used raw
/// `DateTime.difference().inDays`, which is time-of-day sensitive: a
/// period logged at 11pm made "days since" jump a day early. These
/// helpers compare whole calendar days instead, so every consumer
/// (CycleData, calendar predictions, home cards) agrees on what
/// "one day later" means.
library;

import '../l10n/language_provider.dart';

/// [d] with the time-of-day stripped (midnight of that calendar day).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole calendar days from [from] to [to] (positive when [to] is
/// later). The y/m/d components are re-anchored in UTC before
/// differencing: DST transitions can make a local midnight-to-midnight
/// gap 23 or 25 real hours, which Duration.inDays truncates to the
/// wrong day count (measured on a Pacific-time machine: Mar 1 -> Mar
/// 10 2026 is 8 days locally but 9 calendar days). Anchoring in UTC is
/// transition-proof.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

// ---------------------------------------------------------------------------
// Display formatting (task 6.2).
//
// The single source for every date the UI shows. Each helper follows the
// app language: English output is byte-identical to what the screens
// produced before; in Urdu the same helpers return Urdu month and weekday
// names in Urdu word order ("پیر، 5 جنوری 2026"), so no screen has to
// build or translate a date itself.
// ---------------------------------------------------------------------------

/// Short English month names; index with `[d.month - 1]`.
const List<String> kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Full English month names; index with `[d.month - 1]`.
const List<String> kFullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Short English weekday names (Mon..Sun); index with `[d.weekday - 1]`.
const List<String> kShortWeekdays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Full English weekday names (Monday..Sunday); index with
/// `[d.weekday - 1]`.
const List<String> kFullWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Urdu month names (Urdu uses one form for short and full).
const List<String> kUrduMonths = [
  'جنوری',
  'فروری',
  'مارچ',
  'اپریل',
  'مئی',
  'جون',
  'جولائی',
  'اگست',
  'ستمبر',
  'اکتوبر',
  'نومبر',
  'دسمبر',
];

/// Urdu weekday names, Monday first.
const List<String> kUrduWeekdays = [
  'پیر',
  'منگل',
  'بدھ',
  'جمعرات',
  'جمعہ',
  'ہفتہ',
  'اتوار',
];

bool get _ur => LanguageProvider.urdu;

/// Month name in the app language (`full` only matters in English).
String monthName(int month, {bool full = false}) => _ur
    ? kUrduMonths[month - 1]
    : (full ? kFullMonths : kShortMonths)[month - 1];

/// Weekday name in the app language (`full` only matters in English).
String weekdayName(int weekday, {bool full = false}) => _ur
    ? kUrduWeekdays[weekday - 1]
    : (full ? kFullWeekdays : kShortWeekdays)[weekday - 1];

/// Calendar column headers: "MO".."SU" in English, the weekday names in
/// Urdu (Urdu has no two-letter abbreviations).
String weekdayInitials(int weekday) => _ur
    ? kUrduWeekdays[weekday - 1]
    : kShortWeekdays[weekday - 1].substring(0, 2).toUpperCase();

/// `'October 2026'` / `'اکتوبر 2026'` -- calendar month headers.
String formatMonthYear(DateTime d) =>
    '${monthName(d.month, full: true)} ${d.year}';

/// `'Mon, Jan 5'` — the tab-header date stamp (was duplicated in 5+ screens).
String formatShortDateStamp(DateTime d) => _ur
    ? '${weekdayName(d.weekday)}، ${d.day} ${monthName(d.month)}'
    : '${kShortWeekdays[d.weekday - 1]}, ${kShortMonths[d.month - 1]} ${d.day}';

/// `'Mon, January 5'` — the Protection tab's full-month variant.
String formatFullMonthDateStamp(DateTime d) => _ur
    ? formatShortDateStamp(d)
    : '${kShortWeekdays[d.weekday - 1]}, ${kFullMonths[d.month - 1]} ${d.day}';

/// `'Jan 5'` — compact month-day labels (status cards, ovulation date).
String formatMonthDay(DateTime d) => _ur
    ? '${d.day} ${monthName(d.month)}'
    : '${kShortMonths[d.month - 1]} ${d.day}';

/// `'Jan 5, 2026'` — dated list headers/timestamps.
String formatShortDate(DateTime d) => _ur
    ? '${d.day} ${monthName(d.month)} ${d.year}'
    : '${kShortMonths[d.month - 1]} ${d.day}, ${d.year}';

/// `'Monday, Jan 5, 2026'` — diary day headers.
String formatFullWeekdayDate(DateTime d) => _ur
    ? '${weekdayName(d.weekday)}، ${formatShortDate(d)}'
    : '${kFullWeekdays[d.weekday - 1]}, ${formatShortDate(d)}';

/// `'3:07 PM'` / `'سہ پہر 3:07'` — a clock time. Urdu names the part of
/// the day instead of AM/PM, the way people say it.
String formatTime(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final mm = d.minute.toString().padLeft(2, '0');
  if (!_ur) return '$hour:$mm ${d.hour >= 12 ? 'PM' : 'AM'}';
  final h = d.hour;
  final part = h < 4
      ? 'رات'
      : h < 12
      ? 'صبح'
      : h < 16
      ? 'دوپہر'
      : h < 19
      ? 'شام'
      : 'رات';
  return '$part $hour:$mm';
}

/// `'Jan 5, 2026 · 3:07 PM'` — timestamped timeline entries. The
/// 12-hour rendering (including the midnight/noon `% 12 == 0 -> 12`
/// rule) matches the formatter this replaces in the Health Diary.
String formatShortDateTime(DateTime d) =>
    '${formatShortDate(d)} · ${formatTime(d)}';
