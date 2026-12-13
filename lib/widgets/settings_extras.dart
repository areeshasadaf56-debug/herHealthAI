import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../services/premium_service.dart';
import 'micro_interactions.dart';

/// The gradient Premium banner at the top of Settings.
class PremiumBanner extends StatelessWidget {
  const PremiumBanner({super.key, required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PremiumService.instance,
      builder: (context, _) => _banner(context, PremiumService.instance),
    );
  }

  Widget _banner(BuildContext context, PremiumService premium) {
    final active = premium.isPremium;
    return GlowPressable(
      onTap: onGetStarted,
      child: Container(
        key: const ValueKey('premium-banner'),
        constraints: const BoxConstraints(minHeight: 150),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF1F5), Color(0xFFF6C9DA), Color(0xFFD6B4E4)],
            stops: [0, 0.55, 1],
          ),
          boxShadow: AppShadows.soft,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // The art sits on the trailing side, so it mirrors in Urdu.
            Positioned.fill(
              child: Transform.flip(
                flipX: Directionality.of(context) == TextDirection.rtl,
                child: const CustomPaint(painter: _BannerArtPainter()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.highlight,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        active
                            ? (premium.isDemo
                                  ? 'Premium is on (demo)'
                                  : 'Premium is on')
                            : 'Premium',
                        style: AppTextStyles.sans(
                          size: 12,
                          weight: FontWeight.w700,
                          color: AppColors.plum,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FractionallySizedBox(
                    widthFactor: 0.82,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      active
                          ? 'Weekly insights, the doctor report and '
                                'unlimited chats are unlocked.'
                          : "Build a better picture of what's happening "
                                'inside your body with Premium.',
                      style: AppTextStyles.sans(
                        size: 17,
                        weight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ).copyWith(height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.plum.withValues(alpha: 0.10),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      active ? 'Manage' : 'Get started',
                      style: AppTextStyles.sans(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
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
}

/// A large soft petal, a white swoosh and a sprinkle of dots.
class _BannerArtPainter extends CustomPainter {
  const _BannerArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final petal = Path()
      ..moveTo(w * 0.62, h * 1.1)
      ..quadraticBezierTo(w * 0.6, h * 0.2, w * 0.86, -h * 0.05)
      ..quadraticBezierTo(w * 1.05, h * 0.5, w * 0.62, h * 1.1)
      ..close();
    canvas.drawPath(
      petal,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            AppColors.dustyRose.withValues(alpha: 0.35),
          ],
        ).createShader(Offset.zero & size),
    );
    final swoosh = Path()
      ..moveTo(w * 0.5, h * 0.98)
      ..quadraticBezierTo(w * 0.82, h * 0.86, w * 0.98, h * 0.2);
    canvas.drawPath(
      swoosh,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.5);
    for (var i = 0; i < 18; i++) {
      final x = w * (0.55 + (i * 0.137) % 0.4);
      final y = h * ((i * 0.293) % 0.9 + 0.05);
      canvas.drawCircle(Offset(x, y), 1.6 + (i % 3) * 0.6, dot);
    }
  }

  @override
  bool shouldRepaint(_BannerArtPainter old) => false;
}

/// "Your data is protected" card at the bottom of Settings.
class DataProtectedCard extends StatelessWidget {
  const DataProtectedCard({super.key, required this.onLearnMore});

  final VoidCallback onLearnMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ShieldBadge(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your data is protected',
                      style: AppTextStyles.serif(
                        size: 19,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Your privacy is our top priority. We don't sell or "
                      'share your health data, and you can delete it at '
                      'any time.',
                      style: AppTextStyles.sans(
                        size: 13,
                        color: AppColors.textSecondary,
                      ).copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: tr('Learn more'),
            excludeSemantics: true,
            child: GlowPressable(
              onTap: onLearnMore,
              child: Container(
                height: 46,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.ivoryDeep,
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Text(
                  'Learn more',
                  style: AppTextStyles.sans(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldBadge extends StatelessWidget {
  const _ShieldBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.rose400, AppColors.plum],
            ).createShader(r),
            child: const Icon(
              Icons.shield_rounded,
              size: 72,
              color: Colors.white,
            ),
          ),
          const Icon(Icons.check_rounded, size: 32, color: Colors.white),
          const Positioned(
            top: 4,
            right: 2,
            child: Icon(
              Icons.auto_awesome,
              size: 18,
              color: AppColors.highlight,
            ),
          ),
          const Positioned(
            bottom: 10,
            left: 0,
            child: Icon(
              Icons.auto_awesome,
              size: 13,
              color: AppColors.rosePink,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Refer a friend": an invite message she can copy and send.
Future<void> showReferFriendSheet(BuildContext context) {
  final invite = tr(
    "I've been using Wellness Saheli to understand my cycle and health. "
    "It's private and free, and it speaks Urdu too. Try it!",
  );
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Refer a friend', style: AppTextStyles.serif(size: 22)),
            const SizedBox(height: 6),
            Text(
              'Know someone who would like Wellness Saheli? Copy this '
              'message and send it to her.',
              style: AppTextStyles.sans(
                size: 13,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.45),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                invite,
                style: AppTextStyles.sans(size: 14).copyWith(height: 1.45),
              ),
            ),
            const SizedBox(height: 16),
            GlowButton(
              label: 'Copy invite',
              icon: Icons.copy_rounded,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: invite));
                if (!sheetContext.mounted) return;
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invite copied. Paste it in any chat.'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
