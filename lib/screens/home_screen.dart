import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../config/disclosures.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial.dart';
import '../theme/botanical.dart';
import '../providers/cycle_provider.dart';
import '../models/health_profile.dart';
import '../services/auth_session.dart';
import '../services/health_profile_service.dart';
import '../utils/app_dates.dart';
import '../widgets/month_calendar.dart';
import '../widgets/tool_page.dart';
import 'pcos_screen.dart';
import 'endo_screen.dart';
import '../widgets/ai_welcome_card.dart';
import '../widgets/ai_suggestion_card.dart';
import '../widgets/daily_checkin_card.dart';
import 'cycle_data_screen.dart';
import 'learn_screen.dart';

class HomeScreen extends StatefulWidget {
  /// Called with a tab name ('checkin', 'pcos', 'protection', etc.) when
  /// something on this screen should switch the shell's selected bottom
  /// -nav tab. Wired from HomeShell:
  ///   HomeScreen(onNavigateToTab: (tab) => _navigateToTab(tab))
  final void Function(String tabName)? onNavigateToTab;

  const HomeScreen({super.key, this.onNavigateToTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey _healthToolsKey = GlobalKey();

  /// Shown at most once per app run (per isolate), so dismissing it
  /// never becomes a nag loop within one session.
  static bool _consentDialogShownThisRun = false;

  HealthProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    // Live profile updates: a diary entry saved from another screen, a
    // privacy toggle, or a background cross-device sync refreshes the
    // Home snapshot immediately instead of only on the next remount.
    HealthProfileService().profileUpdated.addListener(_onExternalProfileUpdate);
  }

  void _onExternalProfileUpdate() {
    if (!mounted) return;
    final updated = HealthProfileService().profileUpdated.value;
    if (updated == null) return;
    if (_profile != null && updated.userId != _profile!.userId) {
      return; // another account's document; not for this screen
    }
    setState(() => _profile = updated);
  }

  @override
  void dispose() {
    HealthProfileService().profileUpdated.removeListener(
      _onExternalProfileUpdate,
    );
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await HealthProfileService().loadProfile();
    if (!mounted) return;
    setState(() => _profile = profile);
    await _maybeShowConsentDialog(profile);
  }

  /// One-time consent notice (task 4.2): accounts created before the
  /// sign-up checkbox existed -- or whose signup consent write didn't
  /// complete -- get one clear disclosure on their first signed-in Home
  /// visit. Only shown when a usable session exists (anonymous,
  /// device-only usage sends nothing anywhere) and no consent timestamp
  /// is recorded yet.
  Future<void> _maybeShowConsentDialog(HealthProfile profile) async {
    if (_consentDialogShownThisRun) return;
    await AuthSession.ensureLoaded();
    if (!AuthSession.isValid) return;
    if (profile.privacySettings.consentAcceptedAt != null) return;
    _consentDialogShownThisRun = true;
    if (!mounted) return;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'How Wellness Saheli handles your data',
          style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          'Your daily logs stay on this device. When you\'re signed in, '
          'a private copy of your health profile — including your diary '
          'entries and AI conversations — syncs to the Wellness Saheli '
          'server so your data follows you across devices. AI check-in '
          'messages are processed by $kAiProviderName. You can '
          'review or delete your data any time in Settings → Data & '
          'Privacy.',
          style: AppTextStyles.sans(
            size: 13,
            color: AppColors.textSecondary,
          ).copyWith(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'I understand',
              style: AppTextStyles.sans(
                size: 13,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
    if (accepted != true) return; // asked again next launch
    if (!mounted) return;

    await HealthProfileService().updateProfile(
      (p) => p.copyWith(
        privacySettings: p.privacySettings.copyWith(
          consentAcceptedAt: DateTime.now(),
        ),
      ),
    );
  }

  /// Navigate to AI Check-in via the shell's tab navigation
  void _openAiCheckin() {
    widget.onNavigateToTab?.call('checkin');
  }

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with title and utility icons
            _buildHeader(context),
            const SizedBox(height: 20),

            // ===== PRIMARY FEATURE: AI Welcome Card =====
            AiWelcomeCard(
              userName: cycle.userName,
              onTap: _openAiCheckin,
              currentPhase: cycle.currentPhase,
              currentCycleDay: cycle.currentCycleDay,
              lastCheckIn: _profile?.mentalHealth.lastCheckIn,
              selfReportedStressLevel:
                  _profile?.mentalHealth.selfReportedStressLevel,
              latestDiaryMood:
                  _profile != null && _profile!.diaryEntries.isNotEmpty
                  ? _profile!.diaryEntries.last.mood
                  : null,
              daysUntilNextPeriod: cycle.daysUntilNextPeriod,
              onNextPeriodTap: () => widget.onNavigateToTab?.call(
                cycle.hasPeriodData ? 'ovulation' : 'cycle_data',
              ),
              showSaheli: false,
            ),
            const SizedBox(height: 24),

            // ===== QUICK ACTIONS (redesign): every tool one tap away =====
            _buildQuickActions(),
            const SizedBox(height: 16),
            _buildEncouragement(cycle),
            const SizedBox(height: 20),

            // Saheli's personalised opener + Talk to Saheli.
            AiWelcomeCard(
              userName: cycle.userName,
              onTap: _openAiCheckin,
              currentPhase: cycle.currentPhase,
              currentCycleDay: cycle.currentCycleDay,
              lastCheckIn: _profile?.mentalHealth.lastCheckIn,
              selfReportedStressLevel:
                  _profile?.mentalHealth.selfReportedStressLevel,
              latestDiaryMood:
                  _profile != null && _profile!.diaryEntries.isNotEmpty
                  ? _profile!.diaryEntries.last.mood
                  : null,
              showHero: false,
            ),
            const SizedBox(height: 16),

            // ===== DAILY CHECK-IN: one tap for mood, gentle streak =====
            DailyCheckInCard(
              onAddSymptoms: () => _showSymptomPicker(context, DateTime.now()),
            ),
            const SizedBox(height: 24),

            // ===== CONTEXTUAL SUGGESTIONS =====
            _buildContextualSuggestions(cycle),
            const SizedBox(height: 28),

            // ===== HEALTH TOOLS (task 8.2) =====
            // PCOS and Endo lost their bottom tabs in the Phase 7 nav
            // decision; these cards are now their primary entry point.
            KeyedSubtree(key: _healthToolsKey, child: _buildHealthTools()),
            const SizedBox(height: 24),

            // Cycle dial - moved down (secondary feature now)
            _buildCycleDial(cycle),
            const SizedBox(height: 24),

            // Status cards
            _buildStatusCards(cycle),
            const SizedBox(height: 12),

            // How sure the next-period prediction is, and how it learns
            PredictionCard(onLogPeriod: () => _pickPastPeriod(context)),
            if (cycle.hasPeriodData) const SizedBox(height: 24),

            // Today's mood + recent symptoms
            ..._withGap(_buildTodaySnapshot(cycle)),

            // Symptom/mood trends from the last 30 days
            ..._withGap(_buildTrendsCard(cycle)),

            // Calendar
            _sectionLabel('THIS WEEK'),
            const SizedBox(height: 10),
            const MonthCalendar(),
            const SizedBox(height: 24),

            // Quick logging
            _sectionLabel('LOG TODAY'),
            const SizedBox(height: 10),
            _buildLogButtons(context),
            const SizedBox(height: 24),

            // Insight
            _sectionLabel("TODAY'S INSIGHT"),
            const SizedBox(height: 10),
            _buildInsightCard(cycle),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// "Log a past period": adds an earlier start date to the history
  /// predictions learn from, without moving the current cycle.
  Future<void> _pickPastPeriod(BuildContext context) async {
    final cycle = context.read<CycleProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final current = cycle.cycleData.lastPeriodStart ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate:
          DateTime(
            current.year,
            current.month,
            current.day - cycle.cycleLength,
          ).isBefore(DateTime(now.year - 1, now.month, now.day))
          ? now
          : DateTime(
              current.year,
              current.month,
              current.day - cycle.cycleLength,
            ),
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now,
      helpText: tr('When did that period start?'),
    );
    if (picked == null) return;
    cycle.addPastPeriodStart(picked);
    messenger.showSnackBar(
      SnackBar(content: Text('Period start saved. Predictions updated.')),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        const LotusMark(size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Wellness Saheli',
            style: AppTextStyles.serif(
              size: 22,
              weight: FontWeight.w600,
              color: AppColors.plum,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // Leaves room for the floating EN / Urdu switch.
        const SizedBox(width: 112),
      ],
    );
  }

  /// The six Quick Actions from the design, each wired to a real screen.
  Widget _buildQuickActions() {
    final actions = <(IconData, String, String)>[
      (Icons.favorite_border_rounded, 'Cycle', 'cycle_data'),
      (Icons.water_drop_outlined, 'Ovulation', 'ovulation'),
      (Icons.shield_outlined, 'Protection', 'protection'),
      (Icons.menu_book_outlined, 'Learn', 'learn'),
      (Icons.settings_outlined, 'Settings', 'settings'),
      (Icons.chat_bubble_outline_rounded, 'Check-in', 'checkin'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Quick Actions',
          actionLabel: 'See all',
          onAction: () {
            final ctx = _healthToolsKey.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(
                ctx,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
              );
            }
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            // 3 across on phones, 6 across when there's room.
            final perRow = constraints.maxWidth >= 640 ? 6 : 3;
            const gap = 12.0;
            final tileWidth =
                (constraints.maxWidth - gap * (perRow - 1)) / perRow;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (icon, label, target) in actions)
                  SizedBox(
                    width: tileWidth,
                    child: _QuickActionTile(
                      key: ValueKey('quick-$target'),
                      icon: icon,
                      label: label,
                      onTap: () => widget.onNavigateToTab?.call(target),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Soft lilac banner under Quick Actions. It reflects whether today is
  /// logged instead of showing a fixed message.
  Widget _buildEncouragement(CycleProvider cycle) {
    final today = cycle.getLogFor(DateTime.now());
    final loggedToday =
        today.mood != null || today.symptoms.isNotEmpty || today.isPeriodDay;
    final title = loggedToday ? "You're doing great!" : 'How are you today?';
    final body = loggedToday
        ? 'Keep going on your wellness journey.'
        : 'Log your mood or talk to Saheli in a tap.';
    return Material(
      color: AppColors.blushPink,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _openAiCheckin,
        child: Stack(
          children: [
            const Positioned.fill(child: _BannerFlorals()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.highlight.withValues(alpha: 0.6),
                      ),
                    ),
                    child: const Center(child: LotusMark(size: 22)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.serif(
                            size: 16,
                            color: AppColors.plum,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: AppTextStyles.sans(
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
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

  /// Contextual suggestions based on cycle phase or user data
  /// For now: show relevant suggestion cards
  Widget _buildContextualSuggestions(CycleProvider cycle) {
    // Example: Show different suggestions based on cycle phase
    final phase = cycle.currentPhase;
    String suggestionTitle = '';
    String suggestionDesc = '';
    IconData suggestionIcon = Icons.lightbulb_outline;
    Color suggestionColor = AppColors.primary;

    if (phase == 'Menstrual') {
      suggestionTitle = 'Self-Care During Period';
      suggestionDesc = 'Tips for managing discomfort and boosting energy';
      suggestionIcon = Icons.favorite_border;
      suggestionColor = AppColors.periodRed;
    } else if (phase == 'Ovulation') {
      suggestionTitle = 'Fertility Window Guide';
      suggestionDesc = 'Understanding ovulation and your most fertile days';
      suggestionIcon = Icons.wb_sunny;
      suggestionColor = AppColors.accent;
    } else if (phase == 'Luteal') {
      suggestionTitle = 'Managing Luteal Phase';
      suggestionDesc = 'Nutrition and exercise for this phase';
      suggestionIcon = Icons.nightlife_outlined;
      suggestionColor = AppColors.primary;
    } else {
      suggestionTitle = 'Explore Your Cycle';
      suggestionDesc = 'Learn more about your follicular phase';
      suggestionIcon = Icons.local_florist_outlined;
      suggestionColor = AppColors.primary;
    }

    return AiSuggestionCard(
      title: suggestionTitle,
      description: suggestionDesc,
      actionText: 'Learn More',
      icon: suggestionIcon,
      accentColor: suggestionColor,
      prominent: false,
      onTap: () {
        // Open the matching guide in the Learn tab
        LearnScreen.openTopic(suggestionTitle);
        widget.onNavigateToTab?.call('learn');
      },
    );
  }

  /// A section plus the gap below it, or nothing when the section has
  /// nothing to show. Empty sections used to leave a 48 px hole.
  List<Widget> _withGap(Widget section) {
    if (section is SizedBox && section.width == 0 && section.height == 0) {
      return const [];
    }
    return [section, const SizedBox(height: 24)];
  }

  Widget _buildTodaySnapshot(CycleProvider cycle) {
    final today = cycle.getLogFor(DateTime.now());
    final hasMood = today.mood != null;
    final hasSymptoms = today.symptoms.isNotEmpty;

    if (!hasMood && !hasSymptoms) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          if (hasMood) ...[
            Text(
              today.mood!.split(' ').first,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 8),
            Text(
              today.mood!.split(' ').skip(1).join(' '),
              style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
            ),
          ],
          if (hasMood && hasSymptoms) ...[
            const SizedBox(width: 12),
            Container(width: 1, height: 16, color: AppColors.cardBorder),
            const SizedBox(width: 12),
          ],
          if (hasSymptoms)
            Expanded(
              child: Text(
                today.symptoms.join(', '),
                style: AppTextStyles.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTrendsCard(CycleProvider cycle) {
    final now = DateTime.now();
    final logs = cycle.dailyLogs;

    final symptomCounts = <String, int>{};
    final moodCounts = <String, int>{};
    int loggedDays = 0;

    for (int i = 0; i < 30; i++) {
      final date = now.subtract(Duration(days: i));
      final key =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final log = logs[key];
      if (log == null) continue;
      if (log.symptoms.isNotEmpty || log.mood != null) loggedDays++;
      for (final s in log.symptoms) {
        symptomCounts[s] = (symptomCounts[s] ?? 0) + 1;
      }
      if (log.mood != null) {
        moodCounts[log.mood!] = (moodCounts[log.mood!] ?? 0) + 1;
      }
    }

    if (loggedDays < 3) return const SizedBox.shrink();

    final topSymptoms = symptomCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topMood = moodCounts.entries.isEmpty
        ? null
        : (moodCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LAST 30 DAYS',
            style: AppTextStyles.sans(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          if (topMood != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'You most often felt ${topMood.key.split(' ').skip(1).join(' ').toLowerCase()} '
                '(${topMood.value} of $loggedDays logged days).',
                style: AppTextStyles.sans(
                  size: 12.5,
                  color: AppColors.textPrimary,
                ).copyWith(height: 1.4),
              ),
            ),
          if (topSymptoms.isNotEmpty)
            Text(
              'Most reported: ${topSymptoms.take(3).map((e) => '${e.key} (${e.value}x)').join(', ')}.',
              style: AppTextStyles.sans(
                size: 12.5,
                color: AppColors.textPrimary,
              ).copyWith(height: 1.4),
            ),
          const SizedBox(height: 8),
          Text(
            'This is an observation based on your logs, not a diagnosis. If a '
            'pattern is affecting your daily life, consider mentioning it to a '
            'healthcare professional.',
            style: AppTextStyles.sans(
              size: 11,
              color: AppColors.textSecondary,
            ).copyWith(fontStyle: FontStyle.italic, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: AppTextStyles.sans(
        size: 11,
        weight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }

  /// Task 8.2: the health tools that used to own bottom tabs.
  ///
  /// Owner decision (Phase 7): PCOS and Endometriosis moved under Home
  /// as cards, with a "More" sheet as the fallback list, so the bottom
  /// bar stays at six labelled tabs.
  Widget _buildHealthTools() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionLabel('HEALTH TOOLS'),
            TextButton(
              key: const ValueKey('home-tools-more'),
              onPressed: _showHealthToolsSheet,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.primary,
              ),
              child: Text(
                'More',
                style: AppTextStyles.sans(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _toolCard(
                key: const ValueKey('home-tool-pcos'),
                icon: Icons.bubble_chart_outlined,
                title: 'PCOS',
                subtitle: 'Symptoms & risk check',
                onTap: () => _openTool(const PcosScreen()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _toolCard(
                key: const ValueKey('home-tool-endo'),
                icon: Icons.local_florist_outlined,
                title: 'Endometriosis',
                subtitle: 'Information & detection',
                onTap: () => _openTool(const EndoScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _toolCard({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.sans(
                      size: 13,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sans(
                      size: 11,
                      color: AppColors.textSecondary,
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

  /// Opens a tab-less tool as a full-screen pushed page (task 8.1).
  void _openTool(Widget tool) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ToolPage(child: tool)),
    );
  }

  Future<void> _showHealthToolsSheet() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _sectionLabel('MORE HEALTH TOOLS'),
              ),
            ),
            ListTile(
              key: const ValueKey('sheet-pcos'),
              leading: const Icon(
                Icons.bubble_chart_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                'PCOS',
                style: AppTextStyles.sans(size: 14, weight: FontWeight.w600),
              ),
              subtitle: Text(
                'Symptoms, detection & results',
                style: AppTextStyles.sans(
                  size: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _openTool(const PcosScreen());
              },
            ),
            ListTile(
              key: const ValueKey('sheet-endo'),
              leading: const Icon(
                Icons.local_florist_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                'Endometriosis',
                style: AppTextStyles.sans(size: 14, weight: FontWeight.w600),
              ),
              subtitle: Text(
                'Information & detection',
                style: AppTextStyles.sans(
                  size: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _openTool(const EndoScreen());
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleDial(CycleProvider cycle) {
    return Center(
      child: SizedBox(
        width: 200,
        height: 200,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder, width: 3),
              ),
            ),
            Positioned(
              top: -3,
              child: Container(
                width: 28,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Task 3.2: no period date recorded yet -> no
                // invented day number; the chip below becomes the way
                // to set it.
                Text(
                  cycle.hasPeriodData ? '${cycle.currentCycleDay}' : '–',
                  style: AppTextStyles.serif(
                    size: 42,
                    color: AppColors.periodRed,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'CYCLE DAY',
                  style: AppTextStyles.sans(
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  // Task 3.2: unset state prompts for the date; once
                  // set, the chip shows lateness (task 3.3) or phase.
                  onTap: cycle.hasPeriodData
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CycleDataScreen(),
                            ),
                          );
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.periodRed.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cycle.isLate
                          ? '${cycle.daysLate} days late'
                          : cycle.hasPeriodData
                          ? cycle.currentPhase!
                          : 'Set period date',
                      style: AppTextStyles.sans(
                        size: 11,
                        color: AppColors.periodRed,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCards(CycleProvider cycle) {
    // Calendar-day arithmetic (task 3.4): raw Duration addition can
    // drift across a DST transition.
    final now = DateTime.now();
    String dateLabel(int daysAhead) {
      final d = DateTime(now.year, now.month, now.day + daysAhead);
      return formatMonthDay(d);
    }

    // Task 3.3: the wrapped countdown lies once the period is due or
    // overdue (it restarts at "28d" on the due day), so those states
    // get their own honest display. Task 3.2: with no period date at
    // all, the cards say so instead of showing wrapped garbage.
    final String nextPeriodValue;
    final String nextPeriodSub;
    final String fertilityValue;
    final String fertilitySub;
    if (!cycle.hasPeriodData) {
      nextPeriodValue = '–';
      nextPeriodSub = 'Not set yet';
      fertilityValue = '–';
      fertilitySub = 'Set your period date';
    } else {
      final since = cycle.daysSinceLastPeriodStart;
      final lateDays = cycle.daysLate;
      if (lateDays > 0) {
        nextPeriodValue = 'Late';
        nextPeriodSub = '$lateDays days late';
      } else if (since != null && since >= cycle.cycleLength) {
        nextPeriodValue = 'Today';
        nextPeriodSub = dateLabel(0);
      } else {
        nextPeriodValue = '${cycle.daysUntilNextPeriod}d';
        nextPeriodSub = dateLabel(cycle.daysUntilNextPeriod ?? 0);
      }

      final isOvulation = cycle.currentPhase == 'Ovulation';
      final ovu = cycle.daysUntilOvulation;
      fertilityValue = isOvulation ? 'High' : 'Low';
      fertilitySub = isOvulation
          ? 'Fertile window'
          : ovu == null
          ? 'Set your period date'
          : 'Ovulation in ${ovu}d';
    }

    return Row(
      children: [
        Expanded(
          child: _statusCard(
            label: 'NEXT PERIOD',
            value: nextPeriodValue,
            subLabel: nextPeriodSub,
            accentColor: AppColors.periodRed,
            useAccent: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statusCard(
            label: 'FERTILITY',
            value: fertilityValue,
            subLabel: fertilitySub,
            accentColor: AppColors.textPrimary,
            useAccent: false,
          ),
        ),
      ],
    );
  }

  Widget _statusCard({
    required String label,
    required String value,
    required String subLabel,
    required Color accentColor,
    required bool useAccent,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: useAccent
              ? accentColor.withValues(alpha: 0.35)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.sans(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.serif(
              size: 22,
              color: useAccent ? accentColor : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            style: AppTextStyles.sans(size: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildLogButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _logButton(
            context,
            Icons.water_drop,
            'Period Flow',
            AppColors.periodRed,
            () => _showFlowInfoDialog(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _logButton(
            context,
            Icons.nightlight_round,
            'Mood',
            AppColors.moodYellow,
            () => _showMoodPicker(context, DateTime.now()),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _logButton(
            context,
            Icons.assignment_outlined,
            'Symptoms',
            AppColors.symptomOrange,
            () => _showSymptomPicker(context, DateTime.now()),
          ),
        ),
      ],
    );
  }

  Widget _logButton(
    BuildContext context,
    IconData icon,
    String label,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Center(child: Icon(icon, size: 18, color: iconColor)),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTextStyles.sans(
                size: 11,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showFlowInfoDialog(BuildContext context) {
    final options = [
      {'label': 'None', 'desc': 'No flow today'},
      {'label': 'Spotting', 'desc': 'Very light, occasional drops'},
      {'label': 'Light', 'desc': 'Light flow, pad/tampon change every 4-6 hrs'},
      {'label': 'Medium', 'desc': 'Regular flow, change every 3-4 hrs'},
      {'label': 'Heavy', 'desc': 'Heavy flow, change every 1-2 hrs'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's Flow",
                    style: AppTextStyles.sans(
                      size: 16,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'How heavy is your flow today?',
                    style: AppTextStyles.sans(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...options.map((opt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GestureDetector(
                        onTap: () {
                          context.read<CycleProvider>().logFlowIntensity(
                            DateTime.now(),
                            opt['label']!,
                          );
                          Navigator.pop(sheetContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Flow logged: ${opt['label']}'),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt['label']!,
                                style: AppTextStyles.sans(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                opt['desc']!,
                                style: AppTextStyles.sans(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showMoodPicker(BuildContext context, DateTime date) {
    final moods = [
      '😊 Happy',
      '😐 Neutral',
      '😢 Sad',
      '😠 Irritable',
      '😴 Tired',
      '😰 Anxious',
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How are you feeling?',
                    style: AppTextStyles.sans(
                      size: 16,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: moods.map((m) {
                      return GestureDetector(
                        onTap: () {
                          context.read<CycleProvider>().logMood(date, m);
                          Navigator.pop(sheetContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Mood logged: $m')),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Text(m, style: AppTextStyles.sans(size: 13)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSymptomPicker(BuildContext context, DateTime date) {
    final allSymptoms = [
      'Cramps',
      'Headache',
      'Bloating',
      'Fatigue',
      'Nausea',
      'Back Pain',
      'Breast Tenderness',
      'Acne',
    ];
    final existing = context.read<CycleProvider>().getLogFor(date).symptoms;
    final selected = List<String>.from(existing);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Log Symptoms',
                        style: AppTextStyles.sans(
                          size: 16,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allSymptoms.map((s) {
                          final isSelected = selected.contains(s);
                          return GestureDetector(
                            onTap: () {
                              setModalState(() {
                                if (isSelected) {
                                  selected.remove(s);
                                } else {
                                  selected.add(s);
                                }
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.2)
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.cardBorder,
                                ),
                              ),
                              child: Text(
                                s,
                                style: AppTextStyles.sans(
                                  size: 13,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: () {
                            context.read<CycleProvider>().logSymptoms(
                              date,
                              selected,
                            );
                            Navigator.pop(sheetContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Symptoms saved')),
                            );
                          },
                          child: const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Map<String, dynamic> _phaseIconData(String phase) {
    switch (phase) {
      case 'Menstrual':
        return {'icon': Icons.water_drop, 'color': AppColors.periodRed};
      case 'Follicular':
        return {'icon': Icons.local_florist, 'color': AppColors.primary};
      case 'Ovulation':
        return {'icon': Icons.wb_sunny, 'color': AppColors.accent};
      case 'Luteal':
        return {'icon': Icons.nightlight_round, 'color': AppColors.primary};
      default:
        return {'icon': Icons.info_outline, 'color': AppColors.textSecondary};
    }
  }

  Widget _buildInsightCard(CycleProvider cycle) {
    final phase = cycle.currentPhase;
    // Task 3.2: with no period date there is no phase to describe --
    // a quiet hint instead of a fabricated "null Phase" card.
    if (phase == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: Icon(
                  Icons.info_outline,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No cycle data yet',
                    style: AppTextStyles.sans(
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Set your last period start date in Settings to see '
                    'phase insights here.',
                    style: AppTextStyles.sans(
                      size: 12,
                      color: AppColors.textSecondary,
                    ).copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final phaseInfo = _phaseDetails(phase);
    final iconData = _phaseIconData(phase);
    final IconData phaseIcon = iconData['icon'] as IconData;
    final Color phaseColor = iconData['color'] as Color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: phaseColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: Icon(phaseIcon, size: 18, color: phaseColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$phase Phase',
                  style: AppTextStyles.sans(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  phaseInfo,
                  style: AppTextStyles.sans(
                    size: 12,
                    color: AppColors.textSecondary,
                  ).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _phaseDetails(String phase) {
    switch (phase) {
      case 'Menstrual':
        return 'Your uterine lining is shedding, which is why energy tends to run low right now. Rest when you can and don\'t feel guilty about slowing down. Iron-rich foods like spinach, lentils[...]';
      case 'Follicular':
        return 'Estrogen is climbing steadily, and most people feel their energy, mood, and focus lifting day by day. This is usually the best window for starting new projects, tackling harder wo[...]';
      case 'Ovulation':
        return 'This is your most fertile window, typically lasting about 24 hours around the release of an egg, though sperm can survive several days beforehand. Estrogen peaks and testosterone [...]';
      case 'Luteal':
        return 'Progesterone rises after ovulation and then drops sharply if pregnancy doesn\'t occur, which is what drives PMS symptoms like irritability, bloating, breast tenderness, and food c[...]';
      default:
        return 'Track your cycle regularly to get personalized insights about each phase.';
    }
  }
}

/// A Quick Actions tile: paper card, lilac icon circle, label.
class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.lavender,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 21, color: AppColors.plum),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: AppTextStyles.sans(
                    size: 12,
                    weight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Faint florals on the trailing edge of the encouragement banner.
class _BannerFlorals extends StatelessWidget {
  const _BannerFlorals();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(widthFactor: 0.45, child: HeroFlorals()),
    );
  }
}
