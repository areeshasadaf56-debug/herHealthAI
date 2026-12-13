import 'package:flutter/material.dart' hide Text;

import '../../l10n/app_text.dart';
import '../../theme/app_theme.dart';
import 'playful.dart';

/// The PCOS / Endometriosis intro from the design pack: a centred
/// illustration on a blush halo, the name, an optional long name, a
/// one-line description and four topic rows that jump to the matching
/// part of the guide below.
class ConditionIntro extends StatelessWidget {
  final String image;
  final String title;
  final String? subtitle;
  final String description;
  final List<(IconData, String, VoidCallback)> rows;

  const ConditionIntro({
    super.key,
    required this.image,
    required this.title,
    this.subtitle,
    required this.description,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      children: [
        PopIn(
          child: SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 170,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.blushPink,
                        AppColors.blushPink.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  bottom: 6,
                  child: Transform.rotate(
                    angle: -0.5,
                    child: Icon(
                      Icons.eco_rounded,
                      size: 54,
                      color: AppColors.rosePink.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                Image.asset(
                  image,
                  height: 130,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.display(size: 28),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppTextStyles.serif(size: 15, weight: FontWeight.w500),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          description,
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(
            size: 14,
            color: AppColors.textPrimary,
          ).copyWith(height: 1.5),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PopIn(
              index: 1 + i,
              child: SquishTap(
                key: ValueKey('condition-row-$i'),
                onTap: rows[i].$3,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  decoration: blushCard(radius: 20),
                  child: Row(
                    children: [
                      Icon(rows[i].$1, color: AppColors.plum, size: 22),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          rows[i].$2,
                          style: AppTextStyles.sans(
                            size: 15,
                            weight: FontWeight.w600,
                          ),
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
    );
  }
}
