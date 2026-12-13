import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/cycle_provider.dart';
import '../utils/app_dates.dart';

class MonthCalendar extends StatefulWidget {
  const MonthCalendar({super.key});

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  final ScrollController _scrollController = ScrollController();
  late DateTime _labelDate;

  // Wide range so the user can freely swipe back/forward through months.
  static const int _daysBefore = 180;
  static const int _daysAfter = 180;
  static const double _cellWidth = 44;
  static const double _cellSpacing = 8;

  @override
  void initState() {
    super.initState();
    _labelDate = DateTime.now();
    _scrollController.addListener(_updateLabel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        // Land on today, with a couple of days of context to the left
        final offset = (_daysBefore - 2) * (_cellWidth + _cellSpacing);
        _scrollController.jumpTo(offset);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateLabel);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateLabel() {
    if (!_scrollController.hasClients) return;
    final today = DateTime.now();
    final todayNormalized = DateTime(today.year, today.month, today.day);
    final index = (_scrollController.offset / (_cellWidth + _cellSpacing))
        .round();
    final visibleDate = todayNormalized.add(
      Duration(days: index - _daysBefore),
    );

    if (visibleDate.month != _labelDate.month ||
        visibleDate.year != _labelDate.year) {
      setState(() {
        _labelDate = visibleDate;
      });
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isPredictedPeriodDay(DateTime date, CycleProvider cycle) {
    final start = cycle.cycleData.lastPeriodStart;
    // Task 3.2: no period date recorded -> no predictions to mark.
    if (start == null) return false;
    final cycleLength = cycle.cycleLength;
    final periodDuration = cycle.periodDuration;

    // daysBetween is midnight-anchored (task 3.4) -- same as the old
    // hand-rolled normalization, minus the duplicated code.
    int daysSince = daysBetween(start, date);
    int cyclePos = daysSince % cycleLength;
    if (cyclePos < 0) cyclePos += cycleLength;

    return cyclePos < periodDuration;
  }

  /// A tap used to overwrite the last period date straight away, even
  /// for a future day or a stray tap while scrolling. Now future days
  /// are refused and any other day asks first.
  Future<void> _onDayTapped(
    BuildContext context,
    DateTime date,
    DateTime today,
  ) async {
    final provider = context.read<CycleProvider>();
    if (date.isAfter(today)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text("You can't log a period start in the future."),
          ),
        );
      return;
    }
    final selected = provider.selectedPeriodDate;
    final unmark = selected != null && _isSameDay(selected, date);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(unmark ? 'Unmark this day?' : 'Log period start?'),
        content: Text(
          unmark
              ? tr('{date} will no longer be marked as a period day.', {
                  'date': formatFullWeekdayDate(date),
                })
              : tr(
                  'Mark {date} as the first day of your period? Your '
                  'predictions will update.',
                  {'date': formatFullWeekdayDate(date)},
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(unmark ? 'Unmark' : 'Log period'),
          ),
        ],
      ),
    );
    if (ok == true) provider.selectPeriodDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final today = DateTime.now();
    final todayNormalized = DateTime(today.year, today.month, today.day);

    final totalDays = _daysBefore + _daysAfter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live month label — updates as you scroll the strip
        Text(
          formatMonthYear(_labelDate),
          style: AppTextStyles.sans(
            size: 12,
            weight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView.builder(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: totalDays,
            itemBuilder: (context, index) {
              final date = todayNormalized.add(
                Duration(days: index - _daysBefore),
              );
              final isToday = _isSameDay(date, todayNormalized);
              final isPeriodDay = _isPredictedPeriodDay(date, cycle);

              Color bgColor = AppColors.surface;
              Color borderColor = AppColors.cardBorder;

              if (isPeriodDay) {
                bgColor = AppColors.periodRed.withValues(alpha: 0.18);
                borderColor = AppColors.periodRed.withValues(alpha: 0.4);
              }
              if (isToday) {
                borderColor = AppColors.periodRed;
              }

              return GestureDetector(
                onTap: () => _onDayTapped(context, date, todayNormalized),
                child: Container(
                  width: _cellWidth,
                  margin: const EdgeInsets.only(right: _cellSpacing),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: borderColor,
                      width: isToday ? 1.5 : 1,
                    ),
                  ),
                  // scaleDown: Urdu's taller script or a large phone
                  // text size would otherwise overflow the fixed cell.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          weekdayInitials(date.weekday),
                          style: AppTextStyles.sans(
                            size: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}',
                          style: AppTextStyles.sans(
                            size: 15,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (isPeriodDay)
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.periodRed, // solid, fully opaque
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          const SizedBox(height: 5),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
