import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../screens/premium_screen.dart';
import '../services/premium_service.dart';
import '../theme/app_theme.dart';
import 'micro_interactions.dart';

/// Rebuilds when Premium turns on or off.
class PremiumBuilder extends StatelessWidget {
  const PremiumBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool premium) builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PremiumService.instance,
      builder: (context, _) =>
          builder(context, PremiumService.instance.isPremium),
    );
  }
}

/// Opens the Premium page.
Future<void> openPremium(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const PremiumScreen()),
);

/// The friendly "this is a Premium feature" card shown where a locked
/// feature would be, with a button to the Premium page.
class PremiumLockCard extends StatelessWidget {
  const PremiumLockCard({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.workspace_premium_rounded,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('premium-lock'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF1F5), Color(0xFFF3D3E1), Color(0xFFE2CDEB)],
        ),
        border: Border.all(color: AppColors.highlight.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.plum, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.sans(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: AppColors.plum,
                  ),
                ),
              ),
              const PremiumBadge(),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: AppTextStyles.sans(
              size: 13,
              color: AppColors.textPrimary,
            ).copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            label: tr('See Premium'),
            excludeSemantics: true,
            child: GlowPressable(
              onTap: () => openPremium(context),
              child: Container(
                key: const ValueKey('premium-lock-open'),
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AppGradients.mainButton,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_open_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'See Premium',
                      style: AppTextStyles.sans(
                        size: 14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small gold "Premium" pill.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.highlight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_rounded, size: 11, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            'Premium',
            style: AppTextStyles.sans(
              size: 10.5,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
