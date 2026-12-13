import 'package:flutter/material.dart' hide Text;

import '../../l10n/app_text.dart';
import '../../models/health_profile.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_dates.dart';
import 'playful.dart';

/// The Diary month view from the design pack: a month calendar (days
/// with an entry get a rose dot, today is filled), a big "Add Entry"
/// button, and the three most recent entries.
class DiaryMonthCard extends StatefulWidget {
  final List<DiaryEntry> entries;
  final VoidCallback onAdd;

  const DiaryMonthCard({super.key, required this.entries, required this.onAdd});

  @override
  State<DiaryMonthCard> createState() => _DiaryMonthCardState();
}

class _DiaryMonthCardState extends State<DiaryMonthCard> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  List<DiaryEntry> _on(DateTime d) => widget.entries
      .where(
        (e) =>
            e.date.year == d.year &&
            e.date.month == d.month &&
            e.date.day == d.day,
      )
      .toList();

  void _showDay(DateTime day) {
    final list = _on(day);
    if (list.isEmpty) return;
    _showEntries(list);
  }

  void _showEntries(List<DiaryEntry> list) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              for (final e in list) ...[
                Text(
                  formatFullWeekdayDate(e.date),
                  style: AppTextStyles.serif(size: 18),
                ),
                if (e.mood != null && e.mood!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    e.mood!,
                    style: AppTextStyles.sans(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                // Her own words: shown as written, never translated.
                Text(e.text, style: AppTextStyles.sans(size: 14)),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final now = DateTime.now();
    final first = DateTime(_month.year, _month.month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1; // Monday first, as in the design
    final cells = <DateTime?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        DateTime(_month.year, _month.month, d),
    ];
    final recent = [...widget.entries]
      ..sort((a, b) => b.date.compareTo(a.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PopIn(
          child: Container(
            key: const ValueKey('diary-month'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            decoration: blushCard(),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('Previous month'),
                      onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month - 1),
                      ),
                      icon: Icon(
                        rtl
                            ? Icons.chevron_right_rounded
                            : Icons.chevron_left_rounded,
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          formatMonthYear(_month),
                          key: ValueKey(_month),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.serif(size: 18),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Next month'),
                      onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      ),
                      icon: Icon(
                        rtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (var w = 1; w <= 7; w++)
                      Expanded(
                        child: Text(
                          weekdayName(w),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: AppTextStyles.sans(
                            size: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.05,
                  children: [
                    for (final d in cells)
                      if (d == null)
                        const SizedBox()
                      else
                        _DayCell(
                          day: d,
                          today:
                              d.year == now.year &&
                              d.month == now.month &&
                              d.day == now.day,
                          hasEntry: _on(d).isNotEmpty,
                          onTap: () => _showDay(d),
                        ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        // The page's one main action: big, distinct, thumb-friendly.
        Center(
          child: PopIn(
            index: 1,
            child: SquishTap(
              key: const ValueKey('diary-add-entry'),
              onTap: widget.onAdd,
              child: Container(
                width: 260,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.dustyRose, AppColors.plum],
                  ),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.plum.withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      'Add Entry',
                      style: AppTextStyles.sans(
                        size: 16,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text('Recent Entries', style: AppTextStyles.serif(size: 19)),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: blushCard(radius: 18),
            child: Text(
              'No entries yet. Tap Add Entry to write your first one.',
              style: AppTextStyles.sans(
                size: 13,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (var i = 0; i < recent.length && i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PopIn(
                index: 2 + i,
                child: SquishTap(
                  onTap: () => _showEntries([recent[i]]),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: blushCard(radius: 18),
                    child: Row(
                      children: [
                        const IconBubble(Icons.edit_note_rounded, size: 42),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatMonthDay(recent[i].date),
                                style: AppTextStyles.sans(
                                  size: 14,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                recent[i].text.isEmpty
                                    ? (recent[i].mood ?? '')
                                    : recent[i].text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.sans(
                                  size: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          rtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool today;
  final bool hasEntry;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.today,
    required this.hasEntry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: today ? AppColors.dustyRose : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '${day.day}',
                style: AppTextStyles.sans(
                  size: 14,
                  weight: today || hasEntry ? FontWeight.w700 : FontWeight.w500,
                  color: today ? Colors.white : AppColors.textPrimary,
                ),
              ),
              if (hasEntry)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: today ? Colors.white : AppColors.periodRed,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
