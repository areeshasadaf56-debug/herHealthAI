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
            saheliMessage: saheliMsg,
            onTalk: onTap,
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

/// The Good Morning hero from the design pack: greeting and subtitle on
/// the leading side, the illustrated woman on the trailing side, then
/// Saheli's personalised opener in a frosted row and a cream "Talk to
/// Saheli" button across the bottom. Dark plum, the app's hero colours.
class _HeroGreeting extends StatelessWidget {
  final String greeting;
  final String name;
  final String saheliMessage;
  final VoidCallback onTalk;

  const _HeroGreeting({
    required this.greeting,
    required this.name,
    required this.saheliMessage,
    required this.onTalk,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      key: const ValueKey('home-hero'),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              // No name yet: "there ♡" (translated).
                              name == 'there' ? 'there ♡' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.display(
                                size: 26,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _greetingIcon(greeting),
                            size: 22,
                            color: AppColors.highlight,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Take care of yourself today ♡',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w500,
                          color: AppColors.lilac.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                // Saheli's opener, in a frosted row.
                Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: InkWell(
                    key: const ValueKey('home-hero-opener'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: onTalk,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 22,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              saheliMessage,
                              style: AppTextStyles.serif(
                                size: 14.5,
                                weight: FontWeight.w500,
                                color: Colors.white,
                              ).copyWith(height: 1.3),
                            ),
                          ),
                          Icon(
                            rtl
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Cream "Talk to Saheli" pill.
                Material(
                  color: const Color(0xFFFBF1E8),
                  shape: const StadiumBorder(),
                  child: InkWell(
                    key: const ValueKey('home-talk-to-saheli'),
                    customBorder: const StadiumBorder(),
                    onTap: onTalk,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 18,
                            color: AppColors.plumDeep,
                          ),
                          const SizedBox(width: 10),
                          // Shrinks a little rather than overflow when
                          // the Urdu label is wider than a small phone.
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Talk to Saheli',
                                maxLines: 1,
                                style: AppTextStyles.serif(
                                  size: 16,
                                  weight: FontWeight.w600,
                                  color: AppColors.plumDeep,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _greetingIcon(String greeting) {
    if (greeting == 'Good evening') return Icons.nightlight_round;
    return Icons.wb_sunny_rounded;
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
        final width = (w < 600 ? w * 0.56 : h * 0.83).toDouble();
        Widget image = Image.asset(
          'assets/brand/hero_lady.png',
          width: width,
          height: constraints.maxHeight.isFinite ? constraints.maxHeight : null,
          fit: BoxFit.cover,
          // Anchored at her face, so a narrow card trims hair, not face.
          alignment: Alignment.topLeft,
          filterQuality: FilterQuality.high,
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
            stops: const [0.0, 0.26],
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
