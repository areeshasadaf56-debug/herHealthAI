import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';

/// A rounded "hero" card: deep plum to charcoal-purple gradient with
/// soft floral illustrations — the same visual language used on the AI
/// welcome card, reused anywhere a "hero" surface is needed (streak
/// banners, phase highlight, check-in prompts).
///
/// Wrap it in a [GestureDetector]/[InkWell] yourself if it needs to be
/// tappable — this widget stays presentation-only.
class GradientCard extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showDecoration;

  const GradientCard({
    super.key,
    required this.child,
    this.colors,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.showDecoration = true,
  });

  @override
  Widget build(BuildContext context) {
    final gradientColors = colors ?? AppColors.heroGradient.colors;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          children: [
            if (showDecoration) const Positioned.fill(child: HeroFlorals()),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}
