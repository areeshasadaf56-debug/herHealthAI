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

  /// Home shows the illustrated hero at the very top (as in the design)
  /// and Saheli's personalised opener further down, so each part can be
  /// switched off independently.
  final bool showHero;
  final bool showSaheli;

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
    this.showHero = true,
    this.showSaheli = true,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHero)
          _HeroGreeting(
            greeting: greeting,
            name: displayName,
            daysUntilNextPeriod: daysUntilNextPeriod,
            onNextPeriodTap: onNextPeriodTap,
          ),
        if (showHero && showSaheli) const SizedBox(height: 12),
        // Saheli's personalised opener + the main CTA.
        if (showSaheli)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: AppShadows.soft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.lavender,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.highlight.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Center(
                        child: LotusMark(size: 22, color: AppColors.plum),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (currentPhase != null &&
                              currentCycleDay != null) ...[
                            Row(
                              children: [
                                Icon(
                                  _getPhaseIcon(currentPhase!),
                                  size: 12,
                                  color: AppColors.highlight,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Day $currentCycleDay • $currentPhase',
                                  style: AppTextStyles.label(
                                    size: 10.5,
                                    color: AppColors.lavenderDeep,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            saheliMsg,
                            style: AppTextStyles.sans(
                              size: 14,
                              weight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.auto_awesome, size: 16),
                  label: Text(
                    'Talk to Saheli',
                    style: AppTextStyles.sans(
                      size: 14,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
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

/// The dark plum hero from the design: greeting on the leading side, the
/// illustrated woman on the trailing side, and a light next-period pill
/// across the bottom.
class _HeroGreeting extends StatelessWidget {
  final String greeting;
  final String name;
  final int? daysUntilNextPeriod;
  final VoidCallback? onNextPeriodTap;

  const _HeroGreeting({
    required this.greeting,
    required this.name,
    required this.daysUntilNextPeriod,
    required this.onNextPeriodTap,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.hero,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Illustration, faded into the plum on its inner and lower
          // edges so it blends with the card. Mirrored in RTL so she
          // still faces the greeting.
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            child: _FadedIllustration(mirror: rtl),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.66,
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr(greeting)}${isUrdu ? '،' : ','}',
                        style: AppTextStyles.display(
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '$name ♡',
                        style: AppTextStyles.display(
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Take care of yourself today',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w500,
                          color: AppColors.lilac.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 46),
                _NextPeriodPill(
                  days: daysUntilNextPeriod,
                  onTap: onNextPeriodTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FadedIllustration extends StatelessWidget {
  final bool mirror;
  const _FadedIllustration({required this.mirror});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Takes roughly the trailing half of the card.
        final w = MediaQuery.sizeOf(context).width;
        final h = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 260.0;
        // Phones: the trailing half. Wider cards: sized from the height
        // so her face is never cropped.
        final width = (w < 600 ? w * 0.58 : h * 0.83).toDouble();
        Widget image = Image.asset(
          'assets/brand/hero_lady.png',
          width: width,
          height: constraints.maxHeight.isFinite ? constraints.maxHeight : null,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        );
        if (mirror) {
          image = Transform.flip(flipX: true, child: image);
        }
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            begin: mirror ? Alignment.centerRight : Alignment.centerLeft,
            end: mirror ? Alignment.centerLeft : Alignment.centerRight,
            colors: const [Colors.transparent, Colors.black],
            stops: const [0.0, 0.22],
          ).createShader(rect),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black, Colors.transparent],
              stops: [0.62, 0.95],
            ).createShader(rect),
            child: image,
          ),
        );
      },
    );
  }
}

/// "Your next period is expected in: N days" -- the light pill along the
/// bottom of the hero. Without a period date it invites her to add one
/// instead of showing a made-up number.
class _NextPeriodPill extends StatelessWidget {
  final int? days;
  final VoidCallback? onTap;

  const _NextPeriodPill({required this.days, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasDays = days != null;
    return Material(
      color: const Color(0xFFF1E6F0).withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 26,
                color: AppColors.plum,
              ),
              const SizedBox(width: 14),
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
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (hasDays) ...[
                      const SizedBox(height: 2),
                      Text(
                        days == 1 ? '1 day' : '$days days',
                        style: AppTextStyles.serif(
                          size: 19,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
