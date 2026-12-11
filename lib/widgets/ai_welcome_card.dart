import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';

/// AI Welcome Card
///
/// A beautiful, premium-looking AI companion introduction card that appears
/// at the top of the home dashboard. Designed to make users feel like they
/// have a personal health companion available.
class AiWelcomeCard extends StatelessWidget {
  final String userName;
  final VoidCallback onTap;
  final String? currentPhase;
  final int? currentCycleDay;
  final DateTime? lastCheckIn;
  final int? selfReportedStressLevel;
  final String? latestDiaryMood;

  /// Days until the predicted next period; null when no period date is
  /// set yet (the card then invites her to add one).
  final int? daysUntilNextPeriod;

  /// Opens the cycle tracker / cycle data from the next-period row.
  final VoidCallback? onNextPeriodTap;

  const AiWelcomeCard({
    super.key,
    required this.userName,
    required this.onTap,
    this.currentPhase,
    this.currentCycleDay,
    this.lastCheckIn,
    this.selfReportedStressLevel,
    this.latestDiaryMood,
    this.daysUntilNextPeriod,
    this.onNextPeriodTap,
  });

  String _getGreetingByTime() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _getSaheliGreeting() {
    // Personalize using what we actually know about her, most specific
    // signal first -- falls back to a generic time-based line only when
    // there's nothing to go on yet.
    if (selfReportedStressLevel != null && selfReportedStressLevel! >= 4) {
      return 'Things have seemed heavy lately -- want to talk? 💛';
    }

    if (lastCheckIn != null) {
      final daysSince = DateTime.now().difference(lastCheckIn!).inDays;
      if (daysSince >= 7) {
        return 'It\'s been a while -- how have you really been? ✨';
      }
    } else {
      return 'Haven\'t met yet -- I\'d love to get to know you 🌸';
    }

    if (latestDiaryMood != null) {
      final moodWord = latestDiaryMood!
          .split(' ')
          .skip(1)
          .join(' ')
          .toLowerCase();
      if (moodWord == 'sad' ||
          moodWord == 'irritable' ||
          moodWord == 'anxious') {
        return 'Last time you mentioned feeling $moodWord -- how\'s that now?';
      }
    }

    final greeting = _getGreetingByTime();
    final time = greeting.replaceAll('Good ', '').toLowerCase();

    switch (time) {
      case 'morning':
        return 'Starting your day strong? 🌸';
      case 'afternoon':
        return 'How\'s your day been? ✨';
      case 'evening':
        return 'Time to check in? 🌙';
      default:
        return 'How are you feeling today? ✨';
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = userName.isNotEmpty ? userName : 'there';
    final greeting = _getGreetingByTime();
    final saheliMsg = _getSaheliGreeting();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppShadows.hero,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Soft florals on the trailing side, with gold centres.
            const Positioned.fill(child: HeroFlorals()),
            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cycle day + phase as a small gold eyebrow
                  if (currentPhase != null && currentCycleDay != null) ...[
                    Row(
                      children: [
                        Icon(
                          _getPhaseIcon(currentPhase!),
                          size: 13,
                          color: AppColors.highlight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Day $currentCycleDay • $currentPhase',
                          style: AppTextStyles.label(
                            size: 11,
                            color: AppColors.highlight,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  // Header: greeting + Saheli mark
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${tr(greeting)},',
                              style: AppTextStyles.display(
                                size: 27,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '$displayName ♡',
                              style: AppTextStyles.display(
                                size: 27,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Take care of yourself today',
                              style: AppTextStyles.sans(
                                size: 13,
                                weight: FontWeight.w500,
                                color: AppColors.lilac.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                          border: Border.all(
                            color: AppColors.highlight.withValues(alpha: 0.7),
                            width: 1.2,
                          ),
                        ),
                        child: const Center(child: LotusMark(size: 30)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Next period, from her real cycle data
                  _NextPeriodRow(
                    days: daysUntilNextPeriod,
                    onTap: onNextPeriodTap,
                  ),
                  const SizedBox(height: 12),
                  // Conversation starter
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            saheliMsg,
                            style: AppTextStyles.sans(
                              size: 14,
                              weight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ivory,
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.auto_awesome, size: 16),
                      label: Text(
                        'Talk to Saheli',
                        style: AppTextStyles.sans(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getPhaseIcon(String phase) {
    switch (phase) {
      case 'Menstrual':
        return Icons.water_drop;
      case 'Follicular':
        return Icons.local_florist;
      case 'Ovulation':
        return Icons.wb_sunny;
      case 'Luteal':
        return Icons.nightlight_round;
      default:
        return Icons.info_outline;
    }
  }
}

/// "Your next period is expected in: N days" -- a translucent row inside
/// the hero, as in the design. Without a period date it invites her to
/// add one instead of showing a made-up number.
class _NextPeriodRow extends StatelessWidget {
  final int? days;
  final VoidCallback? onTap;

  const _NextPeriodRow({required this.days, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasDays = days != null;
    return Material(
      color: Colors.white.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.highlight.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.lilac.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 19,
                  color: AppColors.lilac,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDays
                          ? 'Your next period is expected in:'
                          : 'Add your last period date',
                      style: AppTextStyles.sans(
                        size: 12,
                        color: AppColors.lilac.withValues(alpha: 0.9),
                      ),
                    ),
                    if (hasDays) ...[
                      const SizedBox(height: 2),
                      Text(
                        days == 1 ? '1 day' : '$days days',
                        style: AppTextStyles.serif(
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
