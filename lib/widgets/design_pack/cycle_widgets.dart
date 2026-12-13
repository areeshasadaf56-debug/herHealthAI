import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../../l10n/app_text.dart';
import '../../providers/cycle_provider.dart';
import '../../services/period_flow.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_dates.dart';
import 'playful.dart';

/// The Cycle Tracker pieces from the design pack: the big day ring, the
/// fertile-window card, the week strip, the Period Flow graph (with
/// today's flow logger) and the symptom grid.

/// Big ring: a drop, "Day N", the phase and a "date • Next Period" pill.
class DesignCycleRing extends StatelessWidget {
  final int day;
  final int cycleLength;
  final String phase;
  final DateTime? nextPeriod;
  final VoidCallback? onTap;

  const DesignCycleRing({
    super.key,
    required this.day,
    required this.cycleLength,
    required this.phase,
    required this.nextPeriod,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SquishTap(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // A soft blush glow behind the ring.
          Container(
            width: 236,
            height: 236,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.blushPink,
                  AppColors.blushPink.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          AnimatedRing(
            progress: day / cycleLength,
            size: 224,
            stroke: 14,
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.water_drop_rounded,
                  color: AppColors.dustyRose,
                  size: 30,
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Day {n}', {'n': day}),
                  style: AppTextStyles.display(
                    size: 36,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('{phase} Phase', {'phase': tr(phase)}),
                  style: AppTextStyles.sans(
                    size: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (nextPeriod != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: AppShadows.soft,
                    ),
                    child: Text(
                      tr('{date} • Next Period', {
                        'date': formatMonthDay(nextPeriod!),
                      }),
                      style: AppTextStyles.sans(
                        size: 12,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Your fertile window is 17 – 22 Oct" with a gold sparkle.
class FertileWindowCard extends StatelessWidget {
  final DateTime start;
  final DateTime end;
  final VoidCallback onTap;

  const FertileWindowCard({
    super.key,
    required this.start,
    required this.end,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return SquishTap(
      key: const ValueKey('cycle-fertile-card'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.blushPink, AppColors.blush],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            const _Twinkle(),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your fertile window is',
                    style: AppTextStyles.sans(size: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatMonthDay(start)} – ${formatMonthDay(end)}',
                    style: AppTextStyles.sans(
                      size: 15.5,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A gold sparkle that gently pulses.
class _Twinkle extends StatefulWidget {
  const _Twinkle();

  @override
  State<_Twinkle> createState() => _TwinkleState();
}

class _TwinkleState extends State<_Twinkle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    // Only a few pulses, then rest (no endless animation).
    _c.repeat(reverse: true, count: 3);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 0.86,
        end: 1.12,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: const Icon(
        Icons.auto_awesome,
        color: AppColors.symptomOrange,
        size: 30,
      ),
    );
  }
}

/// Five days around today (two before, two after), today highlighted.
/// Period days get a small rose dot.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final now = DateTime.now();
    final days = [
      for (var i = -2; i <= 2; i++) DateTime(now.year, now.month, now.day + i),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: blushCard(radius: 20),
      child: Row(
        children: [
          for (final d in days)
            Expanded(
              child: _DayChip(
                date: d,
                today: d.day == now.day && d.month == now.month,
                period:
                    cycle.getLogFor(d).isPeriodDay ||
                    flowLevel(cycle.getLogFor(d).flowIntensity) > 0,
              ),
            ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime date;
  final bool today;
  final bool period;
  const _DayChip({
    required this.date,
    required this.today,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          weekdayName(date.weekday),
          style: AppTextStyles.sans(size: 12.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: today ? AppColors.rosePink : AppColors.blush,
            border: today
                ? Border.all(color: AppColors.dustyRose, width: 1.5)
                : null,
          ),
          child: Text(
            '${date.day}',
            style: AppTextStyles.sans(
              size: 15,
              weight: today ? FontWeight.w700 : FontWeight.w500,
              color: today ? AppColors.plumDeep : AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: period ? AppColors.periodRed : Colors.transparent,
          ),
        ),
      ],
    );
  }
}

/// Period Flow: log today's flow with one tap, and a bar graph of flow
/// by period day for the last three periods.
class PeriodFlowCard extends StatelessWidget {
  const PeriodFlowCard({super.key});

  static const _seriesColors = [
    AppColors.rosePink,
    AppColors.dustyRose,
    AppColors.plum,
  ];

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final today = DateTime.now();
    final todayFlow = cycle.getLogFor(today).flowIntensity ?? 'None';
    final periods = periodFlows(cycle.dailyLogs);
    final colors = _seriesColors.sublist(_seriesColors.length - periods.length);

    return Container(
      key: const ValueKey('period-flow-card'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: blushCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Today's flow",
            style: AppTextStyles.sans(
              size: 12.5,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < kFlowLevels.length; i++)
                _FlowChip(
                  label: kFlowLevels[i],
                  level: i,
                  selected: todayFlow == kFlowLevels[i],
                  onTap: () => cycle.logFlowIntensity(today, kFlowLevels[i]),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (periods.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.bar_chart_rounded,
                    color: AppColors.dustyRose,
                    size: 30,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Log your flow on period days to see your graph here.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.sans(
                      size: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            SizedBox(
              height: 170,
              child: _FlowChart(periods: periods, colors: colors),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (var i = 0; i < periods.length; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colors[i],
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatMonthDay(periods[i].start),
                        style: AppTextStyles.sans(
                          size: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              periods.last.length == 1
                  ? tr('Heaviest on day {n} • last period lasted 1 day', {
                      'n': periods.last.heaviestDay,
                    })
                  : tr('Heaviest on day {n} • last period lasted {m} days', {
                      'n': periods.last.heaviestDay,
                      'm': periods.last.length,
                    }),
              style: AppTextStyles.sans(size: 12.5, weight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowChip extends StatelessWidget {
  final String label;
  final int level;
  final bool selected;
  final VoidCallback onTap;

  const _FlowChip({
    required this.label,
    required this.level,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SquishTap(
      key: ValueKey('flow-$label'),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.plum : AppColors.blush,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.plum : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 0-4 little drops show the strength at a glance.
            for (var i = 0; i < (level == 0 ? 1 : level); i++)
              Icon(
                level == 0 ? Icons.block_rounded : Icons.water_drop_rounded,
                size: 11,
                color: selected
                    ? Colors.white
                    : (level == 0
                          ? AppColors.textSecondary
                          : AppColors.periodRed),
              ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.sans(
                size: 12.5,
                weight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grouped bars: x = period day, y = flow level, one colour per period.
/// Bars grow up when the card appears.
class _FlowChart extends StatelessWidget {
  final List<PeriodFlow> periods;
  final List<Color> colors;
  const _FlowChart({required this.periods, required this.colors});

  @override
  Widget build(BuildContext context) {
    final days = periods
        .map((p) => p.length)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, 10);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final labelStyle = AppTextStyles.sans(
      size: 10.5,
      color: AppColors.textSecondary,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, t, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Y axis: Heavy .. Spotting.
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final l in kFlowLevels.reversed.take(4))
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Text(l, style: labelStyle),
                  ),
                ),
              const SizedBox(height: 18),
            ],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final h = box.maxHeight;
                      return Stack(
                        children: [
                          for (var g = 0; g < 4; g++)
                            Positioned(
                              top: h * g / 4,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 1,
                                color: AppColors.cardBorder,
                              ),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var d = 0; d < days; d++)
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      for (var p = 0; p < periods.length; p++)
                                        Container(
                                          width: 6,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1,
                                          ),
                                          height:
                                              (d < periods[p].length
                                                  ? periods[p].levels[d] / 4
                                                  : 0) *
                                              h *
                                              t.clamp(0.0, 1.2),
                                          decoration: BoxDecoration(
                                            color: colors[p],
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(4),
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 14,
                  child: Row(
                    children: [
                      for (var d = 0; d < days; d++)
                        Expanded(
                          child: Text(
                            '${d + 1}',
                            textAlign: TextAlign.center,
                            style: labelStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fifteen symptoms to tap on or off for today, with a counter.
class SymptomGrid extends StatelessWidget {
  const SymptomGrid({super.key});

  static const Map<String, IconData> icons = {
    'Cramps': Icons.flash_on_rounded,
    'Headache': Icons.psychology_alt_outlined,
    'Bloating': Icons.bubble_chart_outlined,
    'Fatigue': Icons.battery_2_bar_rounded,
    'Nausea': Icons.sick_outlined,
    'Back Pain': Icons.accessibility_new_rounded,
    'Breast Tenderness': Icons.favorite_border_rounded,
    'Acne': Icons.face_retouching_natural_outlined,
    'Mood Swings': Icons.theater_comedy_outlined,
    'Food Cravings': Icons.icecream_outlined,
    'Insomnia': Icons.bedtime_outlined,
    'Dizziness': Icons.cyclone_rounded,
    'Constipation': Icons.do_not_disturb_on_outlined,
    'Hot Flashes': Icons.local_fire_department_outlined,
    'Anxiety': Icons.air_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final today = DateTime.now();
    final selected = cycle.getLogFor(today).symptoms.toSet();
    return Container(
      key: const ValueKey('symptom-grid'),
      padding: const EdgeInsets.all(16),
      decoration: blushCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tap everything you feel today',
                  style: AppTextStyles.sans(
                    size: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: Container(
                  key: ValueKey(selected.length),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected.isEmpty
                        ? AppColors.blush
                        : AppColors.rosePink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tr('{n} logged', {'n': selected.length}),
                    style: AppTextStyles.sans(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: AppColors.plumDeep,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final perRow = box.maxWidth >= 520 ? 5 : 3;
              const gap = 8.0;
              final w = (box.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final s in kCycleSymptoms)
                    SizedBox(
                      width: w,
                      child: _SymptomTile(
                        label: s,
                        icon: icons[s] ?? Icons.circle_outlined,
                        on: selected.contains(s),
                        onTap: () {
                          final next = Set<String>.from(selected);
                          if (!next.add(s)) next.remove(s);
                          cycle.logSymptoms(
                            today,
                            kCycleSymptoms.where(next.contains).toList(),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SymptomTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool on;
  final VoidCallback onTap;

  const _SymptomTile({
    required this.label,
    required this.icon,
    required this.on,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: on,
      label: tr(label),
      child: SquishTap(
        key: ValueKey('symptom-$label'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            gradient: on
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.dustyRose, AppColors.plum],
                  )
                : null,
            color: on ? null : AppColors.blush,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? Colors.transparent : AppColors.cardBorder,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: on ? 1.18 : 1,
                duration: const Duration(milliseconds: 260),
                curve: Curves.elasticOut,
                child: Icon(
                  icon,
                  size: 22,
                  color: on ? Colors.white : AppColors.dustyRose,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sans(
                  size: 11,
                  weight: FontWeight.w600,
                  color: on ? Colors.white : AppColors.textPrimary,
                ).copyWith(height: 1.15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
