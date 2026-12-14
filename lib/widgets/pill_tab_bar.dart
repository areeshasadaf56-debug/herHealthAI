import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import 'micro_interactions.dart';

/// One tab of the floating bar.
class PillTab {
  const PillTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.lotus = false,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool lotus;
}

/// Something the app can open: used by search, the full menu, the side
/// menu and long-press shortcuts so they all list the same places.
class AppDestination {
  const AppDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.open,
    this.keywords = const [],
  });

  final String id;
  final String label;
  final IconData icon;
  final VoidCallback open;

  /// Extra English words search should match ("period", "pin"...).
  final List<String> keywords;
}

/// The phone tab bar, reimagined (but still a normal 5-tab bar, so it
/// works like every other app: Jacob's law).
///
///   - floats like a pill above the content
///   - search sits at the bottom right, by the thumb (Fitts's law)
///   - icons bounce/wiggle when tapped
///   - shrinks while you scroll down ([collapsed])
///   - long-press a tab for its shortcuts ([onLongPressTab])
///   - drag the bar up to expand it into the full menu ([onExpand])
class PillTabBar extends StatelessWidget {
  const PillTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
    required this.onLongPressTab,
    required this.onSearch,
    required this.onExpand,
    this.collapsed = false,
  });

  final List<PillTab> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  final void Function(int index, BuildContext tabContext) onLongPressTab;
  final VoidCallback onSearch;
  final VoidCallback onExpand;
  final bool collapsed;

  static const double fullHeight = 66;
  static const double smallHeight = 50;

  /// Space the shell must leave under the content for the bar.
  static double reservedHeight(bool collapsed) =>
      (collapsed ? smallHeight : fullHeight) + 18;

  @override
  Widget build(BuildContext context) {
    final h = collapsed ? smallHeight : fullHeight;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        collapsed ? 40 : 14,
        0,
        collapsed ? 40 : 14,
        10,
      ),
      child: Row(
        children: [
          Expanded(
            child: _SwipeUp(
              // Drag the bar up and it grows into the full menu.
              onSwipeUp: onExpand,
              child: _Glass(
                height: h,
                radius: h / 2,
                child: Stack(
                  children: [
                    // A tiny grabber hints the bar can be pulled up.
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 26,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.plum.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          Expanded(
                            child: _PillTabButton(
                              tab: tabs[i],
                              active: i == selected,
                              collapsed: collapsed,
                              onTap: () => onSelect(i),
                              onLongPress: (ctx) => onLongPressTab(i, ctx),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: tr('Search'),
            child: GlowPressable(
              onTap: () {
                Haptics.light();
                onSearch();
              },
              child: _Glass(
                key: const ValueKey('nav-search'),
                height: h,
                width: h,
                radius: h / 2,
                child: Icon(
                  Icons.search_rounded,
                  color: AppColors.plum,
                  size: collapsed ? 22 : 26,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted, slightly translucent pill surface.
class _Glass extends StatelessWidget {
  const _Glass({
    super.key,
    required this.child,
    required this.height,
    required this.radius,
    this.width,
  });

  final Widget child;
  final double height;
  final double radius;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.paper.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _PillTabButton extends StatefulWidget {
  const _PillTabButton({
    required this.tab,
    required this.active,
    required this.collapsed,
    required this.onTap,
    required this.onLongPress,
  });

  final PillTab tab;
  final bool active;
  final bool collapsed;
  final VoidCallback onTap;
  final void Function(BuildContext) onLongPress;

  @override
  State<_PillTabButton> createState() => _PillTabButtonState();
}

class _PillTabButtonState extends State<_PillTabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final color = active ? AppColors.plum : AppColors.textSecondary;
    final tab = widget.tab;
    return Semantics(
      key: ValueKey('nav-${tab.label}'),
      button: true,
      selected: active,
      label: tab.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.tick();
          _c.forward(from: 0);
          widget.onTap();
        },
        onLongPress: () {
          Haptics.medium();
          widget.onLongPress(context);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                // Bounce up and wiggle; the lotus does a little twirl.
                final t = _c.value;
                final lift = math.sin(t * math.pi) * -6;
                final scale = 1 + math.sin(t * math.pi) * 0.25;
                final angle = tab.lotus
                    ? t * math.pi * 2 * (1 - t) * 1.2
                    : math.sin(t * math.pi * 3) * 0.22 * (1 - t);
                return Transform.translate(
                  offset: Offset(0, lift),
                  child: Transform.rotate(
                    angle: angle,
                    child: Transform.scale(scale: scale, child: child),
                  ),
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                padding: EdgeInsets.symmetric(
                  horizontal: active ? 14 : 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: active ? AppColors.blushPink : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SizedBox(
                  height: 24,
                  child: tab.lotus
                      ? Center(child: LotusMark(size: 26, color: color))
                      : Icon(
                          active ? tab.activeIcon : tab.icon,
                          size: 23,
                          color: color,
                        ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: widget.collapsed
                  ? const SizedBox(width: 0, height: 0)
                  : Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.sans(
                          size: 11,
                          weight: active ? FontWeight.w700 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Search sheet (opened from the bottom-right search button)
// ---------------------------------------------------------------------

Future<void> showAppSearch(
  BuildContext context,
  List<AppDestination> destinations,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SearchSheet(destinations: destinations),
  );
}

class _SearchSheet extends StatefulWidget {
  const _SearchSheet({required this.destinations});

  final List<AppDestination> destinations;

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  String _q = '';

  bool _matches(AppDestination d) {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay = [d.label, tr(d.label), ...d.keywords].join(' ').toLowerCase();
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.destinations.where(_matches).toList();
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: _SheetSurface(
        maxHeightFactor: 0.8,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _q = v),
                style: AppTextStyles.sans(size: 15),
                decoration: InputDecoration(
                  hintText: tr('Search the app'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.blush,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Flexible(
              child: results.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        'Nothing found. Try "period" or "diary".',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.sans(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                      itemCount: results.length,
                      itemBuilder: (context, i) {
                        final d = results[i];
                        return _StaggerIn(
                          index: i,
                          child: ListTile(
                            key: ValueKey('search-${d.id}'),
                            leading: _IconChip(icon: d.icon),
                            title: Text(
                              d.label,
                              style: AppTextStyles.sans(
                                size: 14,
                                weight: FontWeight.w600,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary,
                            ),
                            onTap: () {
                              Haptics.light();
                              Navigator.pop(context);
                              d.open();
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Full menu (the bottom bar expanded)
// ---------------------------------------------------------------------

Future<void> showFullMenu(
  BuildContext context,
  List<AppDestination> destinations,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    transitionAnimationController: AnimationController(
      vsync: Navigator.of(context),
      duration: const Duration(milliseconds: 420),
      reverseDuration: const Duration(milliseconds: 260),
    ),
    builder: (sheetContext) => _SheetSurface(
      maxHeightFactor: 0.85,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Everything in Wellness Saheli',
              style: AppTextStyles.serif(size: 20, color: AppColors.plum),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _StaggerIn(
                    index: i,
                    child: GlowPressable(
                      key: ValueKey('menu-${destinations[i].id}'),
                      onTap: () {
                        Haptics.light();
                        Navigator.pop(sheetContext);
                        destinations[i].open();
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.cardBorder),
                          boxShadow: AppShadows.soft,
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _IconChip(icon: destinations[i].icon, size: 44),
                            const SizedBox(height: 8),
                            Text(
                              destinations[i].label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sans(
                                size: 12,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------
// Long-press shortcuts for a tab
// ---------------------------------------------------------------------

Future<void> showTabShortcuts(
  BuildContext tabContext,
  String title,
  List<AppDestination> shortcuts,
) async {
  final box = tabContext.findRenderObject() as RenderBox?;
  final overlay =
      Overlay.of(tabContext).context.findRenderObject() as RenderBox?;
  if (box == null || overlay == null) return;
  final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
  final rect = RelativeRect.fromRect(
    Rect.fromLTWH(topLeft.dx, topLeft.dy - 8, box.size.width, 1),
    Offset.zero & overlay.size,
  );
  final picked = await showMenu<AppDestination>(
    context: tabContext,
    position: rect,
    color: AppColors.paper,
    elevation: 8,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    items: [
      PopupMenuItem<AppDestination>(
        enabled: false,
        height: 30,
        child: Text(
          title,
          style: AppTextStyles.sans(
            size: 11,
            weight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      ),
      for (final s in shortcuts)
        PopupMenuItem<AppDestination>(
          value: s,
          child: Row(
            children: [
              Icon(s.icon, size: 19, color: AppColors.plum),
              const SizedBox(width: 12),
              Text(s.label, style: AppTextStyles.sans(size: 14)),
            ],
          ),
        ),
    ],
  );
  if (picked != null) {
    Haptics.light();
    picked.open();
  }
}

// ---------------------------------------------------------------------
// Side menu panel (the whole screen slides over to reveal it)
// ---------------------------------------------------------------------

class SideMenuPanel extends StatelessWidget {
  const SideMenuPanel({
    super.key,
    required this.destinations,
    required this.onClose,
    required this.width,
  });

  final List<AppDestination> destinations;
  final VoidCallback onClose;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 12, 24),
          children: [
            Row(
              children: [
                const LotusMark(size: 34),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Wellness Saheli',
                    style: AppTextStyles.serif(size: 22, color: AppColors.plum),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            for (var i = 0; i < destinations.length; i++)
              ListTile(
                key: ValueKey('side-${destinations[i].id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(destinations[i].icon, color: AppColors.plum),
                title: Text(
                  destinations[i].label,
                  style: AppTextStyles.sans(
                    size: 14.5,
                    weight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Haptics.light();
                  onClose();
                  destinations[i].open();
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Shared bits
// ---------------------------------------------------------------------

class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.child, this.maxHeightFactor = 0.8});

  final Widget child;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.ivory,
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppShadows.hero,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.plum.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // Own Material so list rows can paint their ink splashes
              // above the sheet's coloured background.
              Flexible(
                child: Material(type: MaterialType.transparency, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({required this.icon, this.size = 38});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.blushPink,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(icon, color: AppColors.plum, size: size * 0.52),
    );
  }
}

/// Slides + fades children in one after another (playful entrance).
class _StaggerIn extends StatelessWidget {
  const _StaggerIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + 40 * math.min(index, 10)),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Calls [onSwipeUp] when the child is dragged upwards (by distance or
/// with a flick).
class _SwipeUp extends StatefulWidget {
  const _SwipeUp({required this.onSwipeUp, required this.child});

  final VoidCallback onSwipeUp;
  final Widget child;

  @override
  State<_SwipeUp> createState() => _SwipeUpState();
}

class _SwipeUpState extends State<_SwipeUp> {
  double _dy = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => _dy = 0,
      onVerticalDragUpdate: (d) => _dy += d.delta.dy,
      onVerticalDragEnd: (d) {
        if (_dy < -36 || (d.primaryVelocity ?? 0) < -250) widget.onSwipeUp();
        _dy = 0;
      },
      child: widget.child,
    );
  }
}
