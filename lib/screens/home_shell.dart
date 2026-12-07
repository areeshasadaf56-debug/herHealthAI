import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/tool_page.dart';
import 'home_screen.dart';
import 'ovulation_screen.dart';
import 'protection_screen.dart';
import 'pcos_screen.dart';
import 'endo_screen.dart';
import 'learn_screen.dart';
import 'settings_screen.dart';
import 'ai_checkin_screen.dart';

// The app's main shell after sign-in: a bottom nav bar switching between
// the 6 primary tabs. Each tab's screen is kept alive in an IndexedStack
// so switching tabs doesn't rebuild/reset their state.
//
// Task 8.1 (Phase 7 navigation decision): PCOS and Endometriosis no
// longer own tabs. They are opened from Home's "health tools" cards (or
// the More sheet), and nav hints from the AI chat ("Take me to PCOS")
// route through _navigateToTab, which pushes them as full-screen tools.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;

  // Replays a short fade+lift every time the active tab changes, so the
  // state-preserving IndexedStack (which can't cross-fade by itself)
  // still feels animated instead of cutting instantly.
  late final AnimationController _switchController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1.0, // fully "settled" on first build so the app opens visible
  );

  late final Animation<double> _switchAnimation = CurvedAnimation(
    parent: _switchController,
    curve: Curves.easeOutCubic,
  );

  void _changeTab(int index) {
    if (index == _tabIndex) return;
    setState(() => _tabIndex = index);
    _switchController.forward(from: 0);
  }

  /// Navigate to a specific tab by name, or push a tool that no longer
  /// has its own tab (PCOS, Endo -- task 8.1). The name map stays the
  /// single router so AI chat hints ("Take me to PCOS") keep working.
  void _navigateToTab(String tabName) {
    final tabMap = {
      'cycle': 0,
      'ovulation': 1,
      'protection': 2,
      'learn': 3,
      'settings': 4,
      'checkin': 5,
    };

    switch (tabName) {
      case 'pcos':
        _openTool(const PcosScreen());
        return;
      case 'endo':
        _openTool(const EndoScreen());
        return;
    }

    final newIndex = tabMap[tabName] ?? 0;
    _changeTab(newIndex);
  }

  /// Pushes a tab-less tool (PCOS / Endo) as a full-screen route.
  void _openTool(Widget tool) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ToolPage(child: tool)));
  }

  final List<_NavItem> _navItems = [
    const _NavItem(
      icon: Icons.nightlight_round,
      label: 'Cycle',
      shortLabel: 'Cycle',
    ),
    const _NavItem(
      icon: Icons.egg_outlined,
      label: 'Ovulation',
      shortLabel: 'Ovu',
    ),
    const _NavItem(
      icon: Icons.shield_outlined,
      label: 'Protection',
      shortLabel: 'Prot',
    ),
    const _NavItem(
      icon: Icons.menu_book_outlined,
      label: 'Learn',
      shortLabel: 'Learn',
    ),
    const _NavItem(
      icon: Icons.settings_outlined,
      label: 'Settings',
      shortLabel: 'Set',
    ),
    const _NavItem(
      icon: Icons.favorite_rounded,
      label: 'Check-in',
      shortLabel: 'Chat',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Build tabs here in build() so _navigateToTab is available
    final tabs = [
      HomeScreen(onNavigateToTab: _navigateToTab),
      const OvulationScreen(),
      const ProtectionScreen(),
      const LearnScreen(),
      const SettingsScreen(),
      AiCheckinScreen(onNavigateToTab: _navigateToTab),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        // A tab body with no bounded height renders blank -- the nav bar
        // still paints, but the content silently collapses to nothing.
        // SafeArea does not always pass a finite height down (web, and
        // some parent layouts, hand the body unbounded constraints), so
        // pin the content to the real viewport height here. This is the
        // blank-screen fix (ported from e87c7fd) on top of the 6-tab
        // shell; test/shell_nav_test.dart asserts a non-zero height.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : MediaQuery.of(context).size.height;

            // Task 2.3: content cap. On phones (and anything narrower)
            // the screens keep filling the available width; on
            // tablets/desktop the readable column is centered at 640px
            // instead of stretching edge to edge.
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SizedBox(
                  height: availableHeight,
                  width: double.infinity,
                  child: FadeTransition(
                    opacity: Tween<double>(
                      begin: 0.55,
                      end: 1.0,
                    ).animate(_switchAnimation),
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.012),
                        end: Offset.zero,
                      ).animate(_switchAnimation),
                      child: IndexedStack(index: _tabIndex, children: tabs),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.cardBorder)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SafeArea(
          top: false,
          // Same 640px cap as the body so the nav row doesn't smear one
          // item into every corner of a desktop window.
          //
          // heightFactor: 1.0 is load-bearing. A bare Center expands to
          // the biggest allowed size, and Scaffold hands the bottom bar
          // a full-height bound -- so the bar grew to the whole screen
          // and squeezed the body to 0px (the blank-screen bug).
          // Shrink-wrapping the height keeps the bar as tall as its row.
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Phones (6 tabs in ~360dp) only fit the short labels;
                  // tablets/desktop have room for the full tab name.
                  final perItem = constraints.maxWidth / _navItems.length;
                  final showFullLabel = perItem >= 78;
                  return Row(
                    children: List.generate(_navItems.length, (i) {
                      final item = _navItems[i];
                      final active = _tabIndex == i;
                      return Expanded(
                        // Task 2.4: screen readers get the FULL tab name and
                        // a button+selected state, not a raw icon glyph.
                        child: Semantics(
                          key: ValueKey('nav-${item.shortLabel}'),
                          button: true,
                          selected: active,
                          label: item.label,
                          child: GestureDetector(
                            onTap: () => _changeTab(i),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 6,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                // 7px vertical padding + 20px icon + 4px gap +
                                // 14px label + another 7px = ~66dp tall item,
                                // comfortably above the 48dp minimum.
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.primary.withValues(
                                          alpha: 0.10,
                                        )
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      scale: active ? 1.12 : 1.0,
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      curve: Curves.easeOut,
                                      child: Icon(
                                        item.icon,
                                        size: 20,
                                        color: active
                                            ? AppColors.primary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    // 11sp is the app's readable floor for
                                    // text (task 2.7); this label was 7.5sp.
                                    Text(
                                      showFullLabel
                                          ? item.label
                                          : item.shortLabel,
                                      style: AppTextStyles.sans(
                                        size: 11,
                                        weight: active
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: active
                                            ? AppColors.primary
                                            : AppColors.textSecondary,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String shortLabel;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.shortLabel,
  });
}
