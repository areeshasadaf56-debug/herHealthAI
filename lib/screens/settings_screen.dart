import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/cycle_provider.dart';
import '../services/app_lock.dart';
import '../services/auth_session.dart';
import '../theme/app_theme.dart';
import 'cycle_data_screen.dart';
import 'cycle_report_screen.dart';
import 'data_privacy_screen.dart';
import 'sign_in_screen.dart';
import 'health_diary_screen.dart'; // ← NEW IMPORT
import 'profile_edit_screen.dart';
import '../widgets/micro_interactions.dart';
import '../widgets/settings_tiles.dart';
import '../widgets/settings_extras.dart';
import 'premium_screen.dart';
import 'settings_pages.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _userName = 'Your Name';

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    // Read through the same per-account scoping the provider writes:
    // the bare legacy key until an account claims it, then
    // `userName:<account id>` for whoever is signed in.
    await AuthSession.ensureLoaded();
    final userId = AuthSession.userId;
    final prefs = await SharedPreferences.getInstance();
    var savedName = (userId != null && userId.isNotEmpty)
        ? prefs.getString('userName:$userId')
        : null;
    savedName ??= prefs.getString('userName');
    if (savedName != null && savedName.isNotEmpty && mounted) {
      final name = savedName; // capture for the closure (no promotion)
      setState(() => _userName = name);
    }
  }

  Future<void> _saveUserName(String name) async {
    // Writes the scoped key (falls back to the bare key when signed
    // out) and notifies the whole app -- bypassing the provider here
    // would leave a second account reading the previous account's name.
    context.read<CycleProvider>().updateUserName(name);
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    'Settings',
                    style: AppTextStyles.serif(
                      size: 22,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _profileCard(),
              const SizedBox(height: 16),
              PremiumBanner(onGetStarted: () => _open(const PremiumScreen())),
              const SizedBox(height: 16),
              SettingsGroup(
                children: [
                  SettingsTile(
                    key: const ValueKey('settings-gift'),
                    icon: Icons.card_giftcard_outlined,
                    title: 'Gift Premium',
                    onTap: () => _open(const PremiumScreen(gift: true)),
                  ),
                  SettingsTile(
                    key: const ValueKey('settings-refer'),
                    icon: Icons.person_add_alt_1_outlined,
                    title: 'Refer a friend',
                    onTap: () => showReferFriendSheet(context),
                  ),
                ],
              ),
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.settings_outlined,
                    title: 'App settings',
                    value: isUrdu ? 'اردو' : 'English',
                    onTap: () => _open(const AppSettingsScreen()),
                  ),
                  ListenableBuilder(
                    listenable: AppLock.instance,
                    builder: (context, _) => SettingsTile(
                      icon: Icons.visibility_off_outlined,
                      title: 'Hide content',
                      value: AppLock.instance.enabled ? 'On' : null,
                      onTap: () => _open(const HideContentScreen()),
                    ),
                  ),
                  SettingsTile(
                    icon: Icons.show_chart_rounded,
                    title: 'Graphs & reports',
                    subtitle: 'Doctor report (PDF)',
                    onTap: () => _open(const CycleReportScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.donut_large_rounded,
                    title: 'Cycle and ovulation',
                    onTap: () => _open(const CycleDataScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Reminders',
                    value: cycle.remindersEnabled ? 'On' : 'Off',
                    onTap: () => _open(const RemindersScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.shield_outlined,
                    title: 'Privacy settings',
                    onTap: () => _open(const DataPrivacyScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help',
                    onTap: () => _open(
                      HelpScreen(onRate: () => _showRateDialog(context)),
                    ),
                  ),
                ],
              ),
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.auto_stories_outlined,
                    title: 'My Health Diary',
                    onTap: () => _open(const HealthDiaryScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Health Profile',
                    onTap: () => _open(const ProfileEditScreen()),
                  ),
                ],
              ),
              DataProtectedCard(
                onLearnMore: () => _open(const DataPrivacyScreen()),
              ),
              const SizedBox(height: 16),
              _logoutButton(context),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Profile header from the design: plum initial avatar, name, and a
  /// "View Profile" link to the health profile editor. Tapping the name
  /// still edits it, as before.
  Widget _profileCard() {
    final initial = _userName.trim().isEmpty || _userName == 'Your Name'
        ? '♡'
        : _userName.trim()[0].toUpperCase();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paper.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.highlight.withValues(alpha: 0.7),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: AppTextStyles.serif(size: 26, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: tr('Edit Name'),
                  child: GestureDetector(
                    onTap: () => _showEditNameDialog(context),
                    child: Text(
                      _userName,
                      style: AppTextStyles.serif(
                        size: 20,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileEditScreen(),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View Profile',
                          style: AppTextStyles.sans(
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          rtl ? Icons.arrow_back : Icons.arrow_forward,
                          size: 14,
                          color: AppColors.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('Edit Name'),
            onPressed: () => _showEditNameDialog(context),
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final controller = TextEditingController(
      text: _userName == 'Your Name' ? '' : _userName,
    );
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Edit Name',
          style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTextStyles.sans(size: 14),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: tr('Enter your name'),
            hintStyle: AppTextStyles.sans(
              size: 14,
              color: AppColors.textSecondary,
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.cardBorder),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.primary),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final newName = controller.text.trim();
              final finalName = newName.isEmpty ? 'Your Name' : newName;
              setState(() => _userName = finalName);
              _saveUserName(finalName);
              Navigator.pop(dialogContext);
            },
            child: Text(
              'Save',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () => _showLogoutDialog(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEBEE),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          'Log Out',
          style: AppTextStyles.sans(
            size: 14,
            weight: FontWeight.w600,
            // Darker red: the old #E57373 on pink failed contrast (2.6:1).
            color: const Color(0xFFC62828),
          ),
        ),
      ),
    );
  }

  /// Three honest outcomes (task 1.1): the old dialog pretended "log
  /// out" meant one thing while silently keeping data; now the user
  /// explicitly chooses between keeping data on the device and erasing
  /// it before leaving.
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Log Out',
          style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          'Sign out and keep your cycle data on this device, or erase it '
          'from the device too? Your account and anything already synced '
          'to the server are not deleted.',
          style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                _finishLogout(context, dialogContext, removeData: false),
            child: Text(
              'Keep data on device',
              style: AppTextStyles.sans(
                size: 13,
                weight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                _finishLogout(context, dialogContext, removeData: true),
            child: Text(
              'Remove cycle data & log out',
              style: AppTextStyles.sans(
                size: 13,
                weight: FontWeight.w600,
                color: const Color(0xFFE57373),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Closes the dialog, performs the actual logout (awaited, so the
  /// local wipe finishes before navigation) and returns the user to
  /// Sign In with the whole stack cleared behind it.
  Future<void> _finishLogout(
    BuildContext context,
    BuildContext dialogContext, {
    required bool removeData,
  }) async {
    // Capture everything needed across the await BEFORE it, so no
    // widget/deactivated-context access happens after the dialog closes.
    final provider = context.read<CycleProvider>();
    final navigator = Navigator.of(context);
    Navigator.pop(dialogContext); // close the confirmation dialog first

    // The server token invalidation inside logout() is best-effort, but
    // the local session/data wipe completes before we navigate on.
    await provider.logout(removeData: removeData);
    // With the data gone there's nothing left to lock.
    if (removeData) await AppLock.instance.disable();

    if (context.mounted) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    }
  }

  /// Rate the app with five liquid-glass stars. Picking a rating gets
  /// a thank-you and a little confetti.
  void _showRateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => const _RateDialog(),
    );
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog();

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  int _stars = 0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        'Rate the App',
        style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'How is Wellness Saheli treating you?',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GlassStarButton(
                    key: ValueKey('rate-star-$i'),
                    size: 42,
                    semanticLabel: tr('{n} stars', {'n': i}),
                    selected: i <= _stars,
                    onChanged: (_) {
                      setState(() => _stars = i);
                      if (i >= 4) showConfetti(context, count: 30);
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _stars == 0
                  ? 'App store rating will be available once the app is published.'
                  : 'Thank you! Your rating means a lot.',
              key: ValueKey(_stars == 0),
              textAlign: TextAlign.center,
              style: AppTextStyles.sans(
                size: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
