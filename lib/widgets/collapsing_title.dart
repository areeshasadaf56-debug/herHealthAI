import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import 'micro_interactions.dart';

/// A page whose big serif title collapses into a small title in the top
/// bar as you scroll (the iOS "large title" pattern people already
/// know). The back button stays put the whole time.
class CollapsingTitlePage extends StatelessWidget {
  const CollapsingTitlePage({
    super.key,
    required this.title,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
  });

  final String title;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _TitleDelegate(title: title, topInset: top),
        ),
        SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(child: child),
        ),
      ],
    );
  }
}

class _TitleDelegate extends SliverPersistentHeaderDelegate {
  _TitleDelegate({required this.title, required this.topInset});

  final String title;
  final double topInset;

  static const double _bar = 56;
  static const double _big = 116;

  @override
  double get minExtent => topInset + _bar;

  @override
  double get maxExtent => topInset + _big;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final canPop = Navigator.of(context).canPop();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ivory.withValues(alpha: 0.7 + 0.3 * t),
        border: Border(
          bottom: BorderSide(color: AppColors.cardBorder.withValues(alpha: t)),
        ),
      ),
      padding: EdgeInsets.only(top: topInset),
      child: Stack(
        children: [
          if (canPop)
            PositionedDirectional(
              start: 12,
              top: 8,
              child: Semantics(
                button: true,
                label: tr('Back'),
                child: GlowPressable(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Icon(
                      rtl
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          // The title glides from big + left-aligned under the back
          // button to small + centred in the bar.
          Align(
            alignment: Alignment.lerp(
              rtl ? Alignment.bottomRight : Alignment.bottomLeft,
              Alignment.center,
              t,
            )!,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20 + 40 * t,
                0,
                20 + 40 * t,
                14 * (1 - t) + 2 * t,
              ),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.serif(
                  size: 30 - 13 * t,
                  color: AppColors.plum,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TitleDelegate old) =>
      old.title != title || old.topInset != topInset;
}
