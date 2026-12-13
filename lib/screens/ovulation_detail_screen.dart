import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../providers/cycle_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_dates.dart';
import '../widgets/design_pack/playful.dart';
import '../widgets/tool_page.dart';

/// Ovulation (design pack screen 05): the fertile window, the predicted
/// ovulation day, a conception-chance note for today, and a Cycle
/// Insight sheet. Opened from the Cycle Tracker's fertile-window card.
class OvulationDetailScreen extends StatelessWidget {
  const OvulationDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ToolPage(title: 'Ovulation', child: _OvulationBody());
  }
}

class _OvulationBody extends StatelessWidget {
  const _OvulationBody();

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final day = cycle.currentCycleDay;
    if (day == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Set your last period start date to see fertility and '
            'phase predictions here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(size: 14),
          ),
        ),
      );
    }
    final now = DateTime.now();
    final toOvulation = cycle.ovulationDay - day;
    final ovulation = DateTime(now.year, now.month, now.day + toOvulation);
    final start = DateTime(ovulation.year, ovulation.month, ovulation.day - 5);
    final inWindow = toOvulation >= 0 && toOvulation <= 5;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        children: [
          const PopIn(child: _Bloom()),
          const SizedBox(height: 18),
          Text(
            'Fertile Window',
            style: AppTextStyles.serif(size: 19, weight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Text(
            '${formatMonthDay(start)} – ${formatMonthDay(ovulation)}',
            style: AppTextStyles.display(size: 30),
          ),
          const SizedBox(height: 20),
          PopIn(
            index: 1,
            child: Container(
              width: 240,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.blushPink, AppColors.rosePink],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                children: [
                  Text(
                    'Ovulation Day',
                    style: AppTextStyles.serif(
                      size: 16,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMonthDay(ovulation),
                    style: AppTextStyles.display(size: 28),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          PopIn(
            index: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: blushCard(),
              child: Row(
                children: [
                  IconBubble(
                    inWindow
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none_rounded,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      inWindow
                          ? 'High chance of conception during this window.'
                          : 'Lower chance of conception outside this window.',
                      style: AppTextStyles.sans(size: 14).copyWith(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          PopIn(
            index: 3,
            child: SquishTap(
              key: const ValueKey('ovulation-insight'),
              onTap: () => _showInsight(context, cycle, toOvulation),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                decoration: blushCard(),
                child: Row(
                  children: [
                    const Icon(
                      Icons.bar_chart_rounded,
                      color: AppColors.plum,
                      size: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Cycle Insight',
                        style: AppTextStyles.sans(
                          size: 15,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Predictions are estimates, not contraception.',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(
              size: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _showInsight(BuildContext context, CycleProvider cycle, int toOv) {
    final rows = <(String, String)>[
      ('Cycle length', tr('{n} days', {'n': cycle.cycleLength})),
      ('Ovulation day of cycle', tr('Day {n}', {'n': cycle.ovulationDay})),
      (
        'Days until ovulation',
        toOv > 0
            ? tr('{n} days', {'n': toOv})
            : (toOv == 0 ? tr('Today') : tr('Passed')),
      ),
      ('Period length', tr('{n} days', {'n': cycle.periodDuration})),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cycle Insight', style: AppTextStyles.serif(size: 20)),
              const SizedBox(height: 12),
              for (final (label, value) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: AppTextStyles.sans(
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        value,
                        style: AppTextStyles.sans(
                          size: 14,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A soft pink bloom: a big flower on a blush halo, with leaves.
class _Bloom extends StatelessWidget {
  const _Bloom();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      width: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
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
          Positioned(
            left: 30,
            bottom: 18,
            child: Transform.rotate(
              angle: -0.6,
              child: const Icon(
                Icons.eco_rounded,
                size: 44,
                color: AppColors.rosePink,
              ),
            ),
          ),
          Positioned(
            right: 30,
            top: 10,
            child: Transform.rotate(
              angle: 0.5,
              child: const Icon(
                Icons.eco_rounded,
                size: 50,
                color: AppColors.rosePink,
              ),
            ),
          ),
          const Icon(
            Icons.local_florist_rounded,
            size: 84,
            color: AppColors.dustyRose,
          ),
        ],
      ),
    );
  }
}
