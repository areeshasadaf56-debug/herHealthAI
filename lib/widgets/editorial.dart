import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import 'brand_art.dart';

/// Shared building blocks for the mockup screens: soft paper cards,
/// "Title ... See more ->" section headers, chevron list rows and the
/// illustrated hero used on PCOS and Endometriosis. Keeping them here
/// means every screen draws the same card radius, border and type.

/// A paper card with the soft border and shadow used across the app.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.paper.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppShadows.soft,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: card,
      ),
    );
  }
}

/// "Cycle Overview          See more ->"
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.serif(size: 19, weight: FontWeight.w600),
          ),
        ),
        if (actionLabel != null)
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: AppTextStyles.sans(
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.arrow_back
                          : Icons.arrow_forward,
                      size: 15,
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A list row: plum outline icon, label, chevron. Used for symptom
/// lists on PCOS / Endometriosis and the Settings menu.
class ChevronRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;

  const ChevronRow({
    super.key,
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: onTap,
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 21, color: iconColor ?? AppColors.plum),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.sans(
                      size: 14,
                      weight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppTextStyles.sans(
                        size: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left
                      : Icons.chevron_right,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
          ],
        ),
      ),
    );
  }
}

/// The illustrated intro from the PCOS / Endometriosis mockups: a big
/// serif headline ("Understand. Manage. Thrive."), a short explainer
/// and an illustration sitting in a soft lilac arch.
class IllustratedHero extends StatelessWidget {
  final String headline;
  final String body;
  final String imageAsset;

  /// true: illustration beside the text (Endometriosis ribbon).
  /// false: illustration below the text (PCOS uterus).
  final bool imageBeside;
  final Widget? action;

  const IllustratedHero({
    super.key,
    required this.headline,
    required this.body,
    required this.imageAsset,
    this.imageBeside = false,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          headline,
          style: AppTextStyles.serif(
            size: 30,
            weight: FontWeight.w600,
          ).copyWith(height: 1.15),
        ),
        const SizedBox(height: 14),
        Text(
          body,
          style: AppTextStyles.sans(
            size: 13,
            color: AppColors.textSecondary,
          ).copyWith(height: 1.55),
        ),
        if (action != null) ...[const SizedBox(height: 22), action!],
      ],
    );

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const RadialGradient(
          radius: 0.75,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.7, 1],
        ).createShader(r),
        child: brandImage(imageAsset),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 16, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.paper.withValues(alpha: 0.65),
            AppColors.blushPink.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: imageBeside
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: text),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: image),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                const SizedBox(height: 18),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: image,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Soft outline pill button ("Explore More ->", "View Details ->").
class SoftPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  const SoftPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: filled
          ? AppColors.blushPink
          : AppColors.paper.withValues(alpha: 0.9),
      shape: StadiumBorder(
        side: BorderSide(
          color: filled ? Colors.transparent : AppColors.cardBorder,
        ),
      ),
      elevation: filled ? 0 : 1,
      shadowColor: AppColors.plum.withValues(alpha: 0.15),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Flexible: on narrow phones a long label wraps instead of
              // overflowing the pill.
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.sans(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                rtl ? Icons.arrow_back : Icons.arrow_forward,
                size: 15,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Page title row for pushed tool screens: back arrow at the start (when
/// the route can pop) and the title centred, as in the mockups.
class ScreenTitleBar extends StatelessWidget {
  final String title;
  const ScreenTitleBar({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (canPop)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: tr('Back'),
                color: AppColors.textPrimary,
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          Text(
            title,
            style: AppTextStyles.serif(size: 22, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
