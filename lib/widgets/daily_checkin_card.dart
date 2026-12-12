import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../l10n/language_provider.dart';
import '../models/cycle_insights.dart';
import '../providers/cycle_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_dates.dart';

/// Picks English or Urdu for strings with numbers in them, which the
/// translation map can't hold. Watching LanguageProvider rebuilds the
/// card when she switches language.
String _t(BuildContext context, String en, String ur) =>
    context.watch<LanguageProvider>().isUrdu ? ur : en;

/// The 10-second daily check-in on Home: one tap for mood, one for
/// symptoms, and a gentle streak ("5 of the last 7 days") that never
/// drops to zero or scolds her for a missed day.
class DailyCheckInCard extends StatelessWidget {
  /// Opens the full symptom picker (owned by HomeScreen).
  final VoidCallback onAddSymptoms;

  const DailyCheckInCard({super.key, required this.onAddSymptoms});

  static const moods = [
    '😊 Happy',
    '😐 Neutral',
    '😢 Sad',
    '😠 Irritable',
    '😴 Tired',
    '😰 Anxious',
  ];

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final streak = cycle.streak;
    final todayLog = cycle.getLogFor(DateTime.now());
    final mood = todayLog.mood;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  streak.loggedToday
                      ? _t(context, 'Checked in today', 'آج کا چیک اِن ہو گیا')
                      : _t(context, 'How are you today?', 'آج آپ کیسی ہیں؟'),
                  style: AppTextStyles.sans(size: 15, weight: FontWeight.w600),
                ),
              ),
              _WeekDots(streak: streak),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _streakLine(context, streak),
            style: AppTextStyles.sans(size: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in moods)
                _MoodChip(
                  mood: m,
                  selected: mood == m,
                  onTap: () {
                    context.read<CycleProvider>().logMood(DateTime.now(), m);
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onAddSymptoms,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: Text(
                todayLog.symptoms.isEmpty
                    ? _t(context, 'Add symptoms', 'علامات شامل کریں')
                    : _t(
                        context,
                        'Symptoms: ${todayLog.symptoms.length} logged',
                        'علامات: ${todayLog.symptoms.length} درج',
                      ),
                style: AppTextStyles.sans(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _streakLine(BuildContext context, LoggingStreak s) {
    if (s.currentRun >= 3) {
      return _t(
        context,
        '${s.currentRun} days in a row. Your predictions get sharper with every log.',
        'مسلسل ${s.currentRun} دن۔ ہر اندراج سے آپ کی پیش گوئیاں بہتر ہوتی ہیں۔',
      );
    }
    if (s.daysThisWeek > 0) {
      return _t(
        context,
        'You checked in ${s.daysThisWeek} of the last 7 days.',
        'آپ نے پچھلے 7 میں سے ${s.daysThisWeek} دن چیک اِن کیا۔',
      );
    }
    return _t(
      context,
      'One tap a day helps Saheli learn your cycle.',
      'روزانہ ایک ٹیپ سے سہیلی آپ کا چکر سمجھتی ہے۔',
    );
  }
}

class _WeekDots extends StatelessWidget {
  final LoggingStreak streak;
  const _WeekDots({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${streak.daysThisWeek} of 7 days',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 7; i++)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsetsDirectional.only(start: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: streak.week[i] ? AppColors.primary : AppColors.blush,
                border: i == 6
                    ? Border.all(color: AppColors.primary, width: 1.2)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _MoodChip extends StatelessWidget {
  final String mood;
  final bool selected;
  final VoidCallback onTap;

  const _MoodChip({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final emoji = mood.split(' ').first;
    final label = mood.split(' ').skip(1).join(' ');
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      // GestureDetector, not InkWell: Home can render without a
      // Material ancestor (widget tests), and the chip animates anyway.
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.cardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTextStyles.sans(
                  size: 12,
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Predictions that learn": shows how sure the app is about her next
/// period, and how many more logged cycles until it learns her rhythm.
class PredictionCard extends StatelessWidget {
  /// Opens the screen where she logs or edits period dates.
  final VoidCallback onLogPeriod;

  const PredictionCard({super.key, required this.onLogPeriod});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final next = cycle.nextPeriodDate;
    if (next == null) return const SizedBox.shrink();
    final p = cycle.prediction;
    final range = p.isLearned ? p.rangeDays : 3;
    final from = DateTime(next.year, next.month, next.day - range);
    final to = DateTime(next.year, next.month, next.day + range);
    final urdu = context.watch<LanguageProvider>().isUrdu;
    String d(DateTime x) => urdu ? tr(formatMonthDay(x)) : formatMonthDay(x);

    final String headline = _t(
      context,
      'Next period: ${d(from)} – ${d(to)}',
      'اگلی ماہواری: ${d(from)} – ${d(to)}',
    );

    final String detail;
    if (p.isLearned) {
      detail = _t(
        context,
        'Learned from your last ${p.cyclesUsed} cycles (average ${p.learnedLength} days). '
            'The more you log, the tighter this gets.',
        'آپ کے پچھلے ${p.cyclesUsed} چکروں سے سیکھا گیا (اوسط ${p.learnedLength} دن)۔ '
            'جتنا زیادہ درج کریں گی، اتنا درست ہوگا۔',
      );
    } else {
      final left = p.cyclesUntilLearned;
      detail = _t(
        context,
        'Based on your settings for now. Log $left more period start${left == 1 ? '' : 's'} '
            'and predictions will learn your own rhythm.',
        'فی الحال آپ کی سیٹنگز پر مبنی۔ مزید $left ماہواری کی تاریخ درج کریں '
            'تو پیش گوئی آپ کے اپنے چکر سے سیکھے گی۔',
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                p.isLearned ? Icons.auto_graph : Icons.school_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  headline,
                  style: AppTextStyles.sans(size: 14, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.4),
          ),
          if (!p.isLearned) ...[
            const SizedBox(height: 8),
            _LearningBar(
              done: p.cyclesUsed,
              total: CyclePrediction.cyclesToLearn,
            ),
          ],
          if (p.isIrregular) ...[
            const SizedBox(height: 8),
            Text(
              _t(
                context,
                'Your cycles have varied quite a bit. That is common, but if it '
                    'keeps happening it is worth mentioning to a doctor. The PCOS '
                    'check on Home can help you prepare.',
                'آپ کے چکروں میں کافی فرق رہا ہے۔ یہ عام ہے، لیکن اگر ایسا ہوتا رہے '
                    'تو ڈاکٹر سے ذکر کریں۔ ہوم پر PCOS چیک تیاری میں مدد کر سکتا ہے۔',
              ),
              style: AppTextStyles.sans(
                size: 11.5,
                color: AppColors.textPrimary,
              ).copyWith(fontStyle: FontStyle.italic, height: 1.4),
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onLogPeriod,
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: Text(
                _t(context, 'Log a past period', 'پچھلی ماہواری درج کریں'),
                style: AppTextStyles.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LearningBar extends StatelessWidget {
  final int done;
  final int total;
  const _LearningBar({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 6,
              margin: EdgeInsetsDirectional.only(end: i == total - 1 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < done ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}
