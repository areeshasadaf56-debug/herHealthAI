import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import '../widgets/tool_page.dart';
import 'home_screen.dart';
import 'ovulation_screen.dart';
import 'protection_screen.dart';
import 'pcos_screen.dart';
import 'endo_screen.dart';
import 'learn_screen.dart';
import 'settings_screen.dart';
import 'ai_checkin_screen.dart';
import 'health_diary_screen.dart';
import 'cycle_data_screen.dart';

// The app's main shell after sign-in. Five primary destinations -- Home,
// Learn, Saheli (AI chat), Diary and Profile -- each kept alive in an
// IndexedStack so switching doesn't rebuild/reset their state.
//
// Phones get a bottom bar; tablets a slim side rail; desktop / web a
// labelled side navigation with the wordmark (redesign phase 2).
//
// Tools without a tab -- Ovulation (Cycle Tracker), Protection, Cycle
// Data, PCOS, Endometriosis -- are opened from Home (Quick Actions,
// Health Tools) and from AI chat nav hints ("Take me to PCOS"), which all
// route through _navigateToTab and are pushed as full-screen pages.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Route name the shell is pushed with. Pushed pages are centred in a
  /// readable column on wide screens; the shell is the one route that
  /// must stay full width because it draws its own side navigation.
  static const String routeName = '/home';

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

  @override
  void dispose() {
    _switchController.dispose();
    super.dispose();
  }

  void _changeTab(int index) {
    if (index == _tabIndex) return;
    setState(() => _tabIndex = index);
    _switchController.forward(from: 0);
  }

  /// Navigate to a destination by name: switch tabs, or push a tool that
  /// has no tab. The name map stays the single router so AI chat hints
  /// and Home's Quick Actions keep working. Old names ('cycle',
  /// 'checkin', 'settings') still resolve to their new homes.
  void _navigateToTab(String tabName) {
    const tabMap = {
      'home': 0,
      'cycle': 0,
      'learn': 1,
      'checkin': 2,
      'saheli': 2,
      'diary': 3,
      'settings': 4,
      'profile': 4,
    };

    switch (tabName) {
      case 'pcos':
        _openTool(const PcosScreen());
        return;
      case 'endo':
        _openTool(const EndoScreen());
        return;
      case 'ovulation':
        _openTool(
          const OvulationScreen(),
          title: 'Cycle Tracker',
          actions: [
            Builder(
              builder: (ctx) => IconButton(
                tooltip: tr('Cycle data'),
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => const CycleDataScreen()),
                ),
              ),
            ),
          ],
        );
        return;
      case 'protection':
        _openTool(const ProtectionScreen(), title: 'Protection');
        return;
      case 'cycle_data':
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CycleDataScreen()));
        return;
    }

    final newIndex = tabMap[tabName] ?? 0;
    _changeTab(newIndex);
  }

  /// Pushes a tab-less tool as a full-screen route. Screens that draw no
  /// back arrow of their own get a [title] bar with one.
  void _openTool(Widget tool, {String? title, List<Widget>? actions}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ToolPage(title: title, actions: actions, child: tool),
      ),
    );
  }

  final List<_NavItem> _navItems = const [
    _NavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    _NavItem(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Learn',
    ),
    _NavItem(
      icon: Icons.spa_outlined,
      activeIcon: Icons.spa_rounded,
      label: 'Saheli',
      lotus: true,
    ),
    _NavItem(
      icon: Icons.edit_note_outlined,
      activeIcon: Icons.edit_note_rounded,
      label: 'Diary',
    ),
    _NavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Build tabs here in build() so _navigateToTab is available
    final tabs = [
      HomeScreen(onNavigateToTab: _navigateToTab),
      const LearnScreen(),
      AiCheckinScreen(onNavigateToTab: _navigateToTab),
      const HealthDiaryScreen(),
      const SettingsScreen(),
    ];

    final width = MediaQuery.sizeOf(context).width;
    final sideNav = width >= AppBreakpoints.medium;
    final extended = width >= AppBreakpoints.expanded;

    final body = SafeArea(
      // A tab body with no bounded height renders blank -- the nav bar
      // still paints, but the content silently collapses to nothing.
      // SafeArea does not always pass a finite height down (web, and
      // some parent layouts, hand the body unbounded constraints), so
      // pin the content to the real viewport height here. This is the
      // blank-screen fix (ported from e87c7fd); test/shell_nav_test.dart
      // asserts a non-zero height.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableHeight = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : MediaQuery.of(context).size.height;

          // Readable column: phones fill the width; wider screens
          // centre the content instead of stretching it edge to edge.
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: extended ? 820 : 680),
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
    );

    if (sideNav) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Row(
          children: [
            _SideNav(
              items: _navItems,
              selected: _tabIndex,
              extended: extended,
              onSelect: _changeTab,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: body,
      bottomNavigationBar: _BottomNav(
        items: _navItems,
        selected: _tabIndex,
        onSelect: _changeTab,
      ),
    );
  }
}

/// Phone bottom bar: ivory paper, plum active icon with a small gold
/// petal mark above it.
class _BottomNav extends StatelessWidget {
  final List<_NavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  const _BottomNav({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
        boxShadow: AppShadows.soft,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
          child: Row(
            children: List.generate(items.length, (i) {
              return Expanded(
                child: _NavButton(
                  item: items[i],
                  active: selected == i,
                  onTap: () => onSelect(i),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.plum : AppColors.textSecondary;
    // Task 2.4: screen readers get the full tab name and a
    // button+selected state, not a raw icon glyph.
    return Semantics(
      key: ValueKey('nav-${item.label}'),
      button: true,
      selected: active,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PetalMark(visible: active),
            const SizedBox(height: 6),
            AnimatedScale(
              scale: active ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: SizedBox(
                height: 24,
                child: item.lotus
                    ? Center(child: LotusMark(size: 26, color: color))
                    : Icon(
                        active ? item.activeIcon : item.icon,
                        size: 23,
                        color: color,
                      ),
              ),
            ),
            const SizedBox(height: 4),
            // 11sp is the app's readable floor for text (task 2.7).
            Text(
              item.label,
              style: AppTextStyles.sans(
                size: 11.5,
                weight: active ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

/// The small gold petal that marks the active destination.
class _PetalMark extends StatelessWidget {
  final bool visible;
  const _PetalMark({required this.visible});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: 22,
        height: 4,
        decoration: const BoxDecoration(
          color: AppColors.highlight,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(6)),
        ),
      ),
    );
  }
}

/// Tablet rail / desktop side navigation.
class _SideNav extends StatelessWidget {
  final List<_NavItem> items;
  final int selected;
  final bool extended;
  final ValueChanged<int> onSelect;

  const _SideNav({
    required this.items,
    required this.selected,
    required this.extended,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 232 : 92,
      decoration: BoxDecoration(
        color: AppColors.paper.withValues(alpha: 0.92),
        border: BorderDirectional(end: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        // Scrolls when the screen is short (a phone turned sideways is
        // wide enough for the rail but only ~390 px tall).
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: extended
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(extended ? 24 : 0, 28, 16, 28),
                child: extended
                    ? Row(
                        children: [
                          const LotusMark(size: 30),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Wellness Saheli',
                              style: AppTextStyles.serif(
                                size: 20,
                                color: AppColors.plum,
                              ),
                            ),
                          ),
                        ],
                      )
                    : const LotusMark(size: 32),
              ),
              for (var i = 0; i < items.length; i++)
                _SideNavButton(
                  item: items[i],
                  active: selected == i,
                  extended: extended,
                  onTap: () => onSelect(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavButton extends StatelessWidget {
  final _NavItem item;
  final bool active;
  final bool extended;
  final VoidCallback onTap;

  const _SideNavButton({
    required this.item,
    required this.active,
    required this.extended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.plum : AppColors.textSecondary;
    final icon = item.lotus
        ? LotusMark(size: 24, color: color)
        : Icon(active ? item.activeIcon : item.icon, size: 22, color: color);
    return Semantics(
      key: ValueKey('nav-${item.label}'),
      button: true,
      selected: active,
      label: item.label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        child: Material(
          color: active ? AppColors.blushPink : Colors.transparent,
          shape: StadiumBorder(
            side: active
                ? BorderSide(color: AppColors.highlight.withValues(alpha: 0.6))
                : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: extended ? 16 : 0,
                vertical: extended ? 12 : 10,
              ),
              child: extended
                  ? Row(
                      children: [
                        SizedBox(width: 26, child: Center(child: icon)),
                        const SizedBox(width: 14),
                        Text(
                          item.label,
                          style: AppTextStyles.sans(
                            size: 14.5,
                            weight: active ? FontWeight.w600 : FontWeight.w500,
                            color: color,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        icon,
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: AppTextStyles.sans(
                            size: 11,
                            weight: active ? FontWeight.w600 : FontWeight.w500,
                            color: color,
                          ),
                        ),
                      ],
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
  final IconData activeIcon;
  final String label;
  final bool lotus;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.lotus = false,
  });
}
