import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import 'editorial.dart';

/// Cycle Tracker pieces from the mockup, all drawn from the user's real
/// cycle numbers (day, cycle length, period length, ovulation day).

/// Big progress ring: drop, "Day 12", "Follicular Phase", View Details.
class CycleRing extends StatelessWidget {
  final int day;
  final int cycleLength;
  final String phase;
  final VoidCallback onDetails;

  const CycleRing({
    super.key,
    required this.day,
    required this.cycleLength,
    required this.phase,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (day / cycleLength).clamp(0.0, 1.0);
    return Semantics(
      label: tr('Cycle day {day} of {length}, {phase} phase', {
        'day': day,
        'length': cycleLength,
        'phase': tr(phase),
      }),
      child: SizedBox(
        width: 250,
        height: 250,
        child: CustomPaint(
          painter: _RingPainter(progress),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.water_drop_rounded,
                  color: AppColors.lavenderDeep,
                  size: 34,
                ),
                const SizedBox(height: 6),
                Text(
                  'Day $day',
                  style: AppTextStyles.serif(size: 40, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '$phase Phase',
                  style: AppTextStyles.sans(
                    size: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                SoftPillButton(
                  label: 'View Details',
                  filled: true,
                  onPressed: onDetails,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 10;
    canvas.drawCircle(
      c,
      r + 4,
      Paint()..color = AppColors.paper.withValues(alpha: 0.55),
    );
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = AppColors.blushPink;
    canvas.drawCircle(c, r, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [AppColors.rosePink, AppColors.plum],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

/// "Your next period is expected in: 12 days" card.
class NextPeriodCard extends StatelessWidget {
  final int? daysUntil;
  final bool isLate;
  final int daysLate;
  final VoidCallback onTap;

  const NextPeriodCard({
    super.key,
    required this.daysUntil,
    required this.isLate,
    required this.daysLate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String value;
    if (isLate) {
      value = '$daysLate days late';
    } else if (daysUntil == null) {
      value = 'Add your last period date';
    } else if (daysUntil == 0) {
      value = 'Today';
    } else if (daysUntil == 1) {
      value = '1 day';
    } else {
      value = '$daysUntil days';
    }
    return SoftCard(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.plum, size: 24),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your next period is expected in:',
                  style: AppTextStyles.sans(
                    size: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: AppTextStyles.serif(size: 21, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.calendar_month_outlined,
            color: AppColors.plum,
            size: 24,
          ),
        ],
      ),
    );
  }
}

/// The small "Cycle Overview" chart: a line across the cycle that
/// rises toward ovulation, with coloured dots for the period days, the
/// fertile window and ovulation, a marker for today, and a legend.
class CycleOverviewChart extends StatelessWidget {
  final int day;
  final int cycleLength;
  final int periodDuration;
  final int ovulationDay;

  const CycleOverviewChart({
    super.key,
    required this.day,
    required this.cycleLength,
    required this.periodDuration,
    required this.ovulationDay,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      child: Column(
        children: [
          Semantics(
            label: tr(
              'Cycle overview: period days 1 to $periodDuration, fertile '
              'window days ${math.max(1, ovulationDay - 5)} to $ovulationDay, '
              'ovulation day $ovulationDay, today is day $day',
            ),
            child: SizedBox(
              height: 92,
              width: double.infinity,
              child: CustomPaint(
                painter: CycleOverviewPainter(
                  day: day,
                  cycleLength: cycleLength,
                  periodDuration: periodDuration,
                  ovulationDay: ovulationDay,
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Day 1',
                style: AppTextStyles.sans(
                  size: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                'Day $cycleLength',
                style: AppTextStyles.sans(
                  size: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 14,
            runSpacing: 6,
            children: const [
              _Legend(color: AppColors.periodRed, label: 'Period'),
              _Legend(color: AppColors.lavenderDeep, label: 'Fertile Window'),
              _Legend(color: AppColors.highlight, label: 'Ovulation'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.sans(size: 11.5, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

class CycleOverviewPainter extends CustomPainter {
  final int day;
  final int cycleLength;
  final int periodDuration;
  final int ovulationDay;
  final bool rtl;

  CycleOverviewPainter({
    required this.day,
    required this.cycleLength,
    required this.periodDuration,
    required this.ovulationDay,
    this.rtl = false,
  });

  /// Relative fertility (0..1) for a cycle day, the same idea the
  /// fertility meter on this screen uses: lowest during the period,
  /// peaking on ovulation day, then easing off.
  double level(int d) {
    if (d <= periodDuration) return 0.12 + 0.04 * (d / periodDuration);
    if (d <= ovulationDay) {
      final t =
          (d - periodDuration) / math.max(1, ovulationDay - periodDuration);
      return 0.16 + 0.84 * math.pow(t, 1.6);
    }
    final t = (d - ovulationDay) / math.max(1, cycleLength - ovulationDay);
    // Sharp fall after ovulation, a gentle luteal rise, then down again.
    return 0.22 +
        0.5 * math.exp(-8 * t) +
        0.18 * math.sin(t * math.pi) * (1 - t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 8.0;
    const padTop = 10.0;
    const padBottom = 10.0;
    final w = size.width - padX * 2;
    final h = size.height - padTop - padBottom;
    Offset at(int d) {
      final fx = (d - 1) / math.max(1, cycleLength - 1);
      final x = padX + (rtl ? 1 - fx : fx) * w;
      return Offset(x, padTop + (1 - level(d)) * h);
    }

    // Soft band behind the fertile window.
    final fwStart = math.max(1, ovulationDay - 5);
    final a = at(fwStart).dx;
    final b = at(ovulationDay).dx;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(math.min(a, b) - 4, 0, math.max(a, b) + 4, size.height),
        const Radius.circular(10),
      ),
      Paint()..color = AppColors.blushPink.withValues(alpha: 0.7),
    );

    // Today marker.
    final today = at(day.clamp(1, cycleLength));
    final dash = Paint()
      ..color = AppColors.plum.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(today.dx, y),
        Offset(today.dx, math.min(y + 3, size.height)),
        dash,
      );
    }

    // The curve.
    final path = Path()..moveTo(at(1).dx, at(1).dy);
    for (var d = 2; d <= cycleLength; d++) {
      final p0 = at(d - 1);
      final p1 = at(d);
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    path.lineTo(at(cycleLength).dx, at(cycleLength).dy);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = AppColors.plum.withValues(alpha: 0.75),
    );

    void dot(int d, Color c, {double r = 4}) {
      final p = at(d);
      canvas.drawCircle(p, r + 2, Paint()..color = AppColors.paper);
      canvas.drawCircle(p, r, Paint()..color = c);
    }

    for (var d = 1; d <= periodDuration; d += 2) {
      dot(d, AppColors.periodRed);
    }
    for (var d = fwStart; d < ovulationDay; d += 2) {
      dot(d, AppColors.lavenderDeep);
    }
    dot(ovulationDay, AppColors.highlight, r: 5);
    // A few quiet dots through the luteal phase so the line reads.
    final lutealStep = math.max(3, (cycleLength - ovulationDay) ~/ 3);
    for (var d = ovulationDay + lutealStep; d < cycleLength; d += lutealStep) {
      dot(d, AppColors.plum, r: 3);
    }
    // Today.
    canvas.drawCircle(today, 7, Paint()..color = AppColors.plum);
    canvas.drawCircle(today, 3, Paint()..color = AppColors.paper);
  }

  @override
  bool shouldRepaint(CycleOverviewPainter old) =>
      old.day != day ||
      old.cycleLength != cycleLength ||
      old.periodDuration != periodDuration ||
      old.ovulationDay != ovulationDay ||
      old.rtl != rtl;
}
