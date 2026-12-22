import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import '../widgets/micro_interactions.dart';
import '../widgets/mascot/mascot_moments_host.dart';
import '../services/premium_service.dart';
import '../widgets/pill_tab_bar.dart';
import '../widgets/tool_page.dart';
import 'about_screen.dart';
import 'app_lock_settings_screen.dart';
import 'cycle_report_screen.dart';
import 'data_privacy_screen.dart';
import 'profile_edit_screen.dart';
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

class _HomeShellState extends State<HomeShell> with TickerProviderStateMixin {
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
    _menu.dispose();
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
      bottom: sideNav,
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
                      begin: Offset(0.04 * _swipeDirection, 0.012),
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
      return MascotMomentsHost(
        onNavigate: _navigateToTab,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
        ),
      );
    }

    return MascotMomentsHost(
      onNavigate: _navigateToTab,
      child: _phoneShell(context, body),
    );
  }

  // ---------------------------------------------------------------------
  // Phone shell: floating pill tab bar, tab swipes, slide-over side menu
  // ---------------------------------------------------------------------

  /// +1 when the last tab change moved right, -1 when it moved left;
  /// the incoming tab slides in from that side.
  double _swipeDirection = 0;

  /// The pill shrinks while the user scrolls down and comes back when
  /// they scroll up (or switch tabs).
  bool _barCollapsed = false;

  /// Side menu: 0 closed, 1 open. Driven by an edge drag.
  late final AnimationController _menu;

  @override
  void initState() {
    super.initState();
    _menu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    // Whose Premium status to show: the signed-in account's.
    PremiumService.instance.load();
  }

  /// Where the current horizontal drag started (edge = side menu).
  bool _dragFromEdge = false;
  double _dragDx = 0;

  static const double _menuWidth = 270;
  static const double _edge = 28;

  void _selectTab(int index) {
    _swipeDirection = index > _tabIndex ? 1 : -1;
    if (_barCollapsed) setState(() => _barCollapsed = false);
    _changeTab(index);
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final collapse = n.direction == ScrollDirection.reverse;
    final expand = n.direction == ScrollDirection.forward;
    if (collapse && !_barCollapsed) setState(() => _barCollapsed = true);
    if (expand && _barCollapsed) setState(() => _barCollapsed = false);
    return false;
  }

  void _closeMenu() => _menu.animateTo(0, curve: Curves.easeOutCubic);

  void _onDragStart(DragStartDetails d, bool rtl) {
    final w = MediaQuery.sizeOf(context).width;
    final x = d.globalPosition.dx;
    final fromStartEdge = rtl ? x > w - _edge : x < _edge;
    _dragFromEdge = fromStartEdge || _menu.value > 0;
    _dragDx = 0;
  }

  void _onDragUpdate(DragUpdateDetails d, bool rtl) {
    final dx = rtl ? -d.delta.dx : d.delta.dx;
    if (_dragFromEdge) {
      _menu.value = (_menu.value + dx / _menuWidth).clamp(0.0, 1.0);
    } else {
      _dragDx += dx;
    }
  }

  void _onDragEnd(DragEndDetails d, bool rtl) {
    final v = (rtl ? -1 : 1) * (d.primaryVelocity ?? 0);
    if (_dragFromEdge) {
      final open = v > 300 || (v > -300 && _menu.value > 0.5);
      if (open) Haptics.light();
      _menu.animateTo(open ? 1 : 0, curve: Curves.easeOutCubic);
      return;
    }
    // Swipe between tabs: left goes to the next tab, right to the
    // previous one (mirrored in Urdu).
    if (_dragDx.abs() < 60 && v.abs() < 500) return;
    final next = (_dragDx < 0 || v < -500) ? _tabIndex + 1 : _tabIndex - 1;
    if (next < 0 || next >= _navItems.length) return;
    Haptics.tick();
    _selectTab(next);
  }

  List<AppDestination> get _destinations => [
    AppDestination(
      id: 'home',
      label: 'Home',
      icon: Icons.home_rounded,
      open: () => _selectTab(0),
      keywords: const ['dashboard', 'today'],
    ),
    AppDestination(
      id: 'learn',
      label: 'Learn',
      icon: Icons.menu_book_rounded,
      open: () => _selectTab(1),
      keywords: const ['articles', 'read', 'guide'],
    ),
    AppDestination(
      id: 'saheli',
      label: 'Saheli',
      icon: Icons.spa_rounded,
      open: () => _selectTab(2),
      keywords: const ['chat', 'ai', 'ask', 'check-in'],
    ),
    AppDestination(
      id: 'diary',
      label: 'Diary',
      icon: Icons.edit_note_rounded,
      open: () => _selectTab(3),
      keywords: const ['journal', 'mood', 'write', 'symptoms'],
    ),
    AppDestination(
      id: 'cycle',
      label: 'Cycle Tracker',
      icon: Icons.water_drop_rounded,
      open: () => _navigateToTab('ovulation'),
      keywords: const ['period', 'ovulation', 'fertile', 'calendar'],
    ),
    AppDestination(
      id: 'cycle_data',
      label: 'Cycle data',
      icon: Icons.calendar_month_rounded,
      open: () => _navigateToTab('cycle_data'),
      keywords: const ['log period', 'history', 'dates'],
    ),
    AppDestination(
      id: 'report',
      label: 'Doctor report',
      icon: Icons.description_rounded,
      open: () => _push(const CycleReportScreen()),
      keywords: const ['pdf', 'share', 'doctor', 'report'],
    ),
    AppDestination(
      id: 'protection',
      label: 'Protection',
      icon: Icons.shield_rounded,
      open: () => _navigateToTab('protection'),
      keywords: const ['contraception', 'birth control'],
    ),
    AppDestination(
      id: 'pcos',
      label: 'PCOS',
      icon: Icons.health_and_safety_rounded,
      open: () => _navigateToTab('pcos'),
    ),
    AppDestination(
      id: 'endo',
      label: 'Endometriosis',
      icon: Icons.healing_rounded,
      open: () => _navigateToTab('endo'),
    ),
    AppDestination(
      id: 'profile',
      label: 'Profile',
      icon: Icons.person_rounded,
      open: () => _selectTab(4),
      keywords: const ['settings', 'account', 'reminders', 'language'],
    ),
    AppDestination(
      id: 'edit_profile',
      label: 'Edit profile',
      icon: Icons.manage_accounts_rounded,
      open: () => _push(const ProfileEditScreen()),
      keywords: const ['name', 'age', 'health profile'],
    ),
    AppDestination(
      id: 'app_lock',
      label: 'App lock',
      icon: Icons.lock_rounded,
      open: () => _push(const AppLockSettingsScreen()),
      keywords: const ['pin', 'fingerprint', 'security'],
    ),
    AppDestination(
      id: 'privacy',
      label: 'Data & privacy',
      icon: Icons.privacy_tip_rounded,
      open: () => _push(const DataPrivacyScreen()),
      keywords: const ['delete', 'memory', 'privacy'],
    ),
    AppDestination(
      id: 'about',
      label: 'About Wellness Saheli',
      icon: Icons.info_rounded,
      open: () => _push(const AboutScreen()),
    ),
  ];

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// Long-press shortcuts for each tab.
  List<AppDestination> _shortcutsFor(int tab) {
    final all = {for (final d in _destinations) d.id: d};
    const ids = [
      ['cycle', 'cycle_data', 'report'],
      ['protection', 'pcos', 'endo'],
      ['saheli', 'privacy'],
      ['diary', 'report', 'cycle_data'],
      ['edit_profile', 'app_lock', 'privacy'],
    ];
    return [for (final id in ids[tab]) all[id]!];
  }

  Widget _phoneShell(BuildContext context, Widget body) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final reserved = PillTabBar.reservedHeight(_barCollapsed) + bottomInset;
    final tabs = [
      for (final n in _navItems)
        PillTab(
          icon: n.icon,
          activeIcon: n.activeIcon,
          label: n.label,
          lotus: n.lotus,
        ),
    ];

    final content = Stack(
      children: [
        // Content sits above a strip reserved for the floating bar, so
        // nothing important is ever hidden under it.
        AnimatedPositioned(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          top: 0,
          bottom: reserved,
          child: NotificationListener<UserScrollNotification>(
            onNotification: _onScroll,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (d) => _onDragStart(d, rtl),
              onHorizontalDragUpdate: (d) => _onDragUpdate(d, rtl),
              onHorizontalDragEnd: (d) => _onDragEnd(d, rtl),
              child: body,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: PillTabBar(
              tabs: tabs,
              selected: _tabIndex,
              collapsed: _barCollapsed,
              onSelect: _selectTab,
              onSearch: () => showAppSearch(context, _destinations),
              onExpand: () {
                Haptics.medium();
                showFullMenu(context, _destinations);
              },
              onLongPressTab: (i, ctx) => showTabShortcuts(
                ctx,
                tr('{tab} shortcuts', {'tab': tr(_navItems[i].label)}),
                _shortcutsFor(i),
              ),
            ),
          ),
        ),
        // A plus on Home that opens up three shortcuts.
        if (_tabIndex == 0)
          PositionedDirectional(
            end: 16,
            bottom: reserved + 6,
            child: SpeedDialFab(
              key: const ValueKey('home-speed-dial'),
              actions: [
                SpeedDialAction(
                  icon: Icons.water_drop_rounded,
                  label: 'Log period',
                  color: AppColors.periodRed,
                  onTap: () => _navigateToTab('cycle_data'),
                ),
                SpeedDialAction(
                  icon: Icons.edit_note_rounded,
                  label: 'Write in diary',
                  onTap: () => _selectTab(3),
                ),
                SpeedDialAction(
                  icon: Icons.spa_rounded,
                  label: 'Ask Saheli',
                  color: AppColors.dustyRose,
                  onTap: () => _selectTab(2),
                ),
              ],
            ),
          ),
      ],
    );

    // The whole screen slides over (and tilts back a little) to reveal
    // the side menu underneath.
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: FadeTransition(
              opacity: _menu,
              child: SideMenuPanel(
                width: _menuWidth,
                destinations: _destinations,
                onClose: _closeMenu,
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _menu,
            child: content,
            builder: (context, child) {
              final t = Curves.easeOut.transform(_menu.value);
              final open = t > 0;
              // Same widget tree whether open or closed, so the tabs
              // never lose their state when the menu moves.
              return GestureDetector(
                onTap: open ? _closeMenu : null,
                onHorizontalDragStart: open
                    ? (d) => _onDragStart(d, rtl)
                    : null,
                onHorizontalDragUpdate: open
                    ? (d) => _onDragUpdate(d, rtl)
                    : null,
                onHorizontalDragEnd: open ? (d) => _onDragEnd(d, rtl) : null,
                child: Transform.translate(
                  offset: Offset((rtl ? -1 : 1) * _menuWidth * t, 0),
                  child: Transform.scale(
                    scale: 1 - 0.12 * t,
                    alignment: rtl
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28 * t),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.plum.withValues(alpha: 0.2 * t),
                            blurRadius: 30,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28 * t),
                        child: AbsorbPointer(
                          absorbing: open,
                          child: BotanicalBackground(child: child!),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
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
