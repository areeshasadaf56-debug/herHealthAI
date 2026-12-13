import 'package:flutter/material.dart' hide Text;

import '../../l10n/app_text.dart';
import '../../theme/app_theme.dart';
import 'playful.dart';

/// Protection landing (design pack screen 06): three topic cards.
/// Contraceptive Options opens the existing contraception guide and
/// planner; Safe Practices and Reproductive Health open short guides.
class ProtectionLanding extends StatelessWidget {
  final VoidCallback onContraception;

  const ProtectionLanding({super.key, required this.onContraception});

  static const _safe = <String>[
    'Condoms are the only method that protects against both pregnancy and sexually transmitted infections (STIs).',
    'Use a new condom every time, from start to finish, and check the expiry date.',
    'Regular STI testing is a normal part of sexual health, even without symptoms.',
    'The HPV vaccine helps prevent cervical cancer. Ask your doctor if you are eligible.',
    'Emergency contraception works best the sooner it is taken after unprotected sex. A pharmacist or doctor can advise.',
    'Talking openly with your partner about protection is a sign of care, not mistrust.',
  ];

  static const _repro = <String>[
    'A cycle anywhere from 21 to 35 days is common. Tracking helps you notice what is normal for you.',
    'See a doctor for very heavy bleeding, pain that stops daily life, bleeding between periods or after sex, or no period for 3 months.',
    'Cervical screening (a Pap or HPV test) is usually advised every 3 to 5 years from your twenties. Ask what applies to you.',
    'Iron-rich food, sleep and movement help with tiredness around your period.',
    'Unusual discharge, itching or a strong smell can be an infection and is easy to treat. Do not feel shy to ask.',
    'Stress, weight changes and illness can all shift your cycle for a month or two.',
  ];

  void _openGuide(
    BuildContext context,
    String title,
    IconData icon,
    List<String> points,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Row(
                children: [
                  IconBubble(icon, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title, style: AppTextStyles.serif(size: 20)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < points.length; i++)
                PopIn(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(
                            Icons.favorite_rounded,
                            size: 12,
                            color: AppColors.dustyRose,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            points[i],
                            style: AppTextStyles.sans(
                              size: 14,
                            ).copyWith(height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                'General information, not a diagnosis. Please see a doctor for advice about you.',
                style: AppTextStyles.sans(
                  size: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = <(String, String, IconData, VoidCallback)>[
      (
        'Contraceptive Options',
        'Learn about safe and effective methods',
        Icons.shield_outlined,
        onContraception,
      ),
      (
        'Safe Practices',
        'Tips for protection and prevention',
        Icons.lock_outline_rounded,
        () => _openGuide(
          context,
          'Safe Practices',
          Icons.lock_outline_rounded,
          _safe,
        ),
      ),
      (
        'Reproductive Health',
        'General guidance and care',
        Icons.favorite_border_rounded,
        () => _openGuide(
          context,
          'Reproductive Health',
          Icons.favorite_border_rounded,
          _repro,
        ),
      ),
    ];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      children: [
        // Pink leaves in the lower corner, as in the design.
        PositionedDirectional(
          end: -10,
          bottom: 20,
          child: Transform.rotate(
            angle: -0.4,
            child: Icon(
              Icons.eco_rounded,
              size: 130,
              color: AppColors.rosePink.withValues(alpha: 0.45),
            ),
          ),
        ),
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          children: [
            const PopIn(child: _StayProtectedHero()),
            const SizedBox(height: 22),
            for (var i = 0; i < cards.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PopIn(
                  index: i,
                  child: SquishTap(
                    key: ValueKey('protection-card-$i'),
                    onTap: cards[i].$4,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 20, 12, 20),
                      decoration: blushCard(),
                      child: Row(
                        children: [
                          IconBubble(cards[i].$3, size: 58),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cards[i].$1,
                                  style: AppTextStyles.serif(
                                    size: 17,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cards[i].$2,
                                  style: AppTextStyles.sans(
                                    size: 13,
                                    color: AppColors.textSecondary,
                                  ).copyWith(height: 1.35),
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
        ),
      ],
    );
  }
}

/// The intro from the enhanced mockup: a shield-and-heart on a blush
/// circle, "Stay Protected" and a one-line reassurance.
class _StayProtectedHero extends StatelessWidget {
  const _StayProtectedHero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.rosePink.withValues(alpha: 0.75),
                AppColors.blushPink,
              ],
            ),
          ),
          child: const Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.shield_rounded, size: 60, color: AppColors.plum),
              Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(
                  Icons.favorite_rounded,
                  size: 24,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Stay Protected',
          textAlign: TextAlign.center,
          style: AppTextStyles.display(size: 28, color: AppColors.plumDeep),
        ),
        const SizedBox(height: 6),
        Text(
          'Your health and comfort always come first.',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(
            size: 14,
            color: AppColors.textSecondary,
          ).copyWith(height: 1.45),
        ),
      ],
    );
  }
}
