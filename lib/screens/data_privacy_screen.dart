import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';
import '../l10n/app_text.dart';
import '../utils/app_dates.dart';
import '../theme/app_theme.dart';
import '../config/disclosures.dart';
import '../models/health_profile.dart';
import '../providers/cycle_provider.dart';
import '../services/auth_session.dart';
import '../services/health_profile_service.dart';
import '../widgets/privacy_policy_link.dart';
import '../widgets/collapsing_title.dart';
import '../widgets/micro_interactions.dart';
import 'sign_in_screen.dart';

class DataPrivacyScreen extends StatefulWidget {
  const DataPrivacyScreen({super.key});

  @override
  State<DataPrivacyScreen> createState() => _DataPrivacyScreenState();
}

class _DataPrivacyScreenState extends State<DataPrivacyScreen> {
  final HealthProfileService _service = HealthProfileService();
  HealthProfile? _profile;
  bool _loading = true;

  /// Whether a usable session exists. Only a signed-in account has data
  /// on the server (anonymous, device-only usage never uploads), so the
  /// server-deletion section is shown only in that case.
  bool _signedIn = false;

  /// True while the server deletion request is in flight.
  bool _deletingServerData = false;

  /// True while the full account-deletion request is in flight.
  bool _deletingAccount = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await AuthSession.ensureLoaded();
    final signedIn = AuthSession.isValid;
    final profile = await _service.loadProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _loading = false;
      _signedIn = signedIn;
    });
  }

  Future<void> _setAiCanAccessDiary(bool value) async {
    final updated = await _service.updateProfile(
      (p) => p.copyWith(
        privacySettings: p.privacySettings.copyWith(aiCanAccessDiary: value),
      ),
    );
    if (!mounted) return;
    setState(() => _profile = updated);
  }

  Future<void> _setAiMemoryEnabled(bool value) async {
    final updated = await _service.updateProfile(
      (p) => p.copyWith(
        privacySettings: p.privacySettings.copyWith(aiMemoryEnabled: value),
      ),
    );
    if (!mounted) return;
    setState(() => _profile = updated);
  }

  Future<void> _confirmAndClearAiMemory() async {
    final confirmed = await _showConfirmDialog(
      title: 'Clear AI conversation memory?',
      body:
          'This deletes every past check-in conversation Saheli AI has '
          'recorded. It does not affect your diary entries, PCOS checks, '
          'or contraception history. This can\'t be undone.',
      confirmLabel: 'Clear memory',
    );
    if (confirmed != true) return;

    final updated = await _service.updateProfile(
      (p) => p.copyWith(conversationLog: const []),
    );
    if (!mounted) return;
    setState(() => _profile = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI conversation memory cleared')),
    );
  }

  Future<void> _confirmAndDeleteDiaryEntries() async {
    final confirmed = await _showConfirmDialog(
      title: 'Delete all diary entries?',
      body:
          'This permanently deletes everything you\'ve written in your '
          'diary. It does not affect your cycle logs, PCOS checks, or AI '
          'conversation history. This can\'t be undone.',
      confirmLabel: 'Delete entries',
    );
    if (confirmed != true) return;

    final updated = await _service.updateProfile(
      (p) => p.copyWith(diaryEntries: const []),
    );
    if (!mounted) return;
    setState(() => _profile = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('All diary entries deleted')));
  }

  /// Deletes the account's server-side profile copy, then clears the
  /// on-device data and signs the user out.
  ///
  /// The local wipe is part of the success path on purpose: with the
  /// server copy gone, any remaining local data would be re-uploaded by
  /// the next background sync. Failure keeps everything (server and
  /// local) exactly as it was and just reports why.
  Future<void> _deleteServerData() async {
    // Capture everything needed across the awaits BEFORE the first one,
    // so no deactivated-widget access happens after the dialog closes
    // (same pattern as the Settings logout flow).
    final provider = context.read<CycleProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await _showConfirmDialog(
      title: 'Delete my data from the server?',
      body:
          'This permanently deletes the server copy of your health '
          'profile — including your period dates, diary entries, AI '
          'conversation history, PCOS and eligibility check results, and '
          'the profile details you\'ve entered. The app\'s local data is '
          'removed too, and you\'ll be signed out. Your account itself '
          'stays registered. This can\'t be undone.',
      confirmLabel: 'Delete my data',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingServerData = true);
    try {
      await provider.pausePeriodSync();
      final error = await _service.deleteServerProfile();
      if (error != null) provider.resumePeriodSync();
      if (!mounted) return;
      if (error != null) {
        setState(() => _deletingServerData = false);
        messenger.showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      // Server copy is gone: clear the on-device data and session too,
      // so nothing local can be synced back up afterwards.
      await provider.logout(removeData: true);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Your data has been deleted from the server and this device',
          ),
        ),
      );
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    } finally {
      if (mounted) setState(() => _deletingServerData = false);
    }
  }

  /// Permanently deletes the account itself, not just its data. Google
  /// Play's data-deletion policy requires this whenever an app offers
  /// account creation.
  Future<void> _deleteAccount() async {
    final provider = context.read<CycleProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await _showConfirmDialog(
      title: 'Delete my account?',
      body:
          'This permanently deletes your account and everything stored on '
          'the Wellness Saheli server: your profile, period dates, diary '
          'entries, AI conversation history, PCOS and eligibility check '
          'results, and your login details. Your data on this device is '
          'removed too and you\'ll be signed out. This can\'t be undone.',
      confirmLabel: 'Delete my account',
      slide: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingAccount = true);
    try {
      await provider.pausePeriodSync();
      final error = await _service.deleteAccount();
      if (error != null) provider.resumePeriodSync();
      if (!mounted) return;
      if (error != null) {
        setState(() => _deletingAccount = false);
        messenger.showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      await provider.logout(removeData: true);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Your account and all its data have been deleted'),
        ),
      );
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  /// "Clear memory" -> "clear memory" so it reads well after
  /// "Hold to" (Urdu has no capitals, so it is left as is).
  static String _verb(String label) {
    final t = tr(label);
    if (isUrdu || t.isEmpty) return t;
    return t[0].toLowerCase() + t.substring(1);
  }

  /// Destructive confirmations never use a plain tap: you hold the
  /// button until it fills ("hold to confirm"), or for the account
  /// itself you slide to the end ([slide]), so nothing is deleted by an
  /// accidental tap.
  Future<bool?> _showConfirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
    bool slide = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          title,
          style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
        ),
        // A set width, because the dialog can't measure the hold and slide
        // controls itself: without it the dialog fails to draw.
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                body,
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textSecondary,
                ).copyWith(height: 1.5),
              ),
              const SizedBox(height: 18),
              if (slide)
                SlideToConfirm(
                  key: const ValueKey('confirm-slide'),
                  label: tr('Slide to {action}', {
                    'action': _verb(confirmLabel),
                  }),
                  onConfirmed: () => Navigator.pop(dialogContext, true),
                )
              else
                HoldToConfirmButton(
                  key: const ValueKey('confirm-hold'),
                  label: tr('Hold to {action}', {
                    'action': _verb(confirmLabel),
                  }),
                  onConfirmed: () => Navigator.pop(dialogContext, true),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        // Big title that collapses into the top bar as you scroll.
        child: CollapsingTitlePage(
          title: 'Data & Privacy',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_loading) ...[
                _aiPrivacySection(),
                const SizedBox(height: 24),
              ],
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.ovulationTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.ovulationTeal.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Text('🔒', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'When you\'re signed in, your period dates, daily '
                        'logs, profile and AI conversations are saved on the '
                        'Wellness Saheli server, and check-in '
                        'messages are processed by $kAiProviderName. '
                        'Exactly what goes where is described below.',
                        style: AppTextStyles.sans(
                          size: 12,
                          color: AppColors.textPrimary,
                        ).copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _section(
                'What Stays on This Device',
                'Your reminder settings, your app lock PIN and your notes '
                    'for PCOS doctor visits are saved only on this phone. '
                    'They are not uploaded anywhere. If you use the app '
                    'without signing in, everything you log stays on this '
                    'phone too.',
              ),
              _section(
                'What Syncs to the Server',
                'When you\'re signed in, the app keeps a private copy of '
                    'your health profile on the Wellness Saheli server so '
                    'your data follows you across devices. Your period '
                    'dates, cycle length, period length and the symptoms, '
                    'moods and flow you log are saved there too, once you have accepted the data notice. The copy '
                    'includes: the profile details you enter (name, age, '
                    'demographics), lifestyle and contraception history, '
                    'cycle settings, your PCOS check results, your '
                    'eligibility check results, mental-health check answers, '
                    'your diary entries, and your AI conversation history. '
                    'The PCOS screening check and the contraceptive '
                    'eligibility checker also send the specific values you '
                    'enter on those screens to calculate a result — and that '
                    'result is saved in your profile history.',
              ),
              _section(
                'AI Check-Ins',
                'When you message Saheli AI, your message is sent to the '
                    'Wellness Saheli server and processed by $kAiProviderName. '
                    'If "AI remembers past conversations" is on, earlier '
                    'check-in messages are included as context; if "AI can '
                    'read my diary" is on, your recent diary entries are '
                    'included too. Everything you exchange stays in your AI '
                    'conversation history — part of the synced profile '
                    'described above — until you delete it with "Clear AI '
                    'memory", the per-message delete in the AI check-in, or '
                    '"Delete my data from the server".',
              ),
              _section(
                'Account & Login',
                'Creating an account stores your name, email, and login '
                    'credentials on the Wellness Saheli server, so you can '
                    'sign in again later. Signing up requires verifying your '
                    'email with a 6-digit code. Your sign-in session itself '
                    'is kept on this device, and signing out invalidates it.',
              ),
              _section(
                'What We Don\'t Do',
                // OWNER: these are business-policy promises an owner must
                // stand behind; the code review can only verify that the
                // app and backend make no analytics/ad calls.
                'We don\'t run advertising or third-party analytics in '
                    'the app, and we don\'t sell or share your health data '
                    'with advertisers.',
              ),
              _section(
                'Why We Ask for This Data',
                'Cycle dates, symptoms, and moods you log power the '
                    'predictions and insights inside the app — your current '
                    'cycle day, upcoming period estimate, and fertility '
                    'window — and those are computed on this device. What '
                    'else can read that data is described above (the AI '
                    'check-in, only when you turn its toggles on).',
              ),
              _section(
                'Your Control',
                'You can edit or delete your cycle data any time from '
                    'Settings → Cycle Data, and delete individual entries '
                    'from the Health Diary timeline. Here you can clear the '
                    'AI memory and delete diary entries. If you\'re signed '
                    'in, "Delete my data from the server" below erases the '
                    'server copy of your profile and clears this device\'s '
                    'data too. Uninstalling the app removes what\'s stored '
                    'on this device.',
              ),
              _section(
                'How Your Data Is Protected',
                // Verified: health_store.dart on the phone, field_crypto.py
                // and "health_data_encryption": "on" on the live server.
                'Your health data is encrypted on this phone, with a key '
                    'kept in the phone\'s own secure storage. The copy on '
                    'the Wellness Saheli server is encrypted too, and '
                    'everything sent between them uses a secure connection. '
                    'The server holds the key to its own copy, because it '
                    'needs to read it to keep your devices in step.',
              ),
              _section(
                'If You Share Your Device',
                'Because data is stored locally, anyone with access to your unlocked phone could open the app and see your logs. If that\'s a concern, consider using your phone\'s built-in app lock or biometric lock features for extra privacy.',
              ),
              if (_signedIn) ...[
                const SizedBox(height: 24),
                _serverDataSection(),
              ],
              const SizedBox(height: 12),
              const Center(child: PrivacyPolicyLink()),
              Center(
                child: Text(
                  tr('Privacy summary last updated {date}', {
                    'date': formatShortDate(DateTime.parse(kPolicyLastUpdated)),
                  }),
                  style: AppTextStyles.sans(
                    size: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Danger zone: erase the account's server-side profile copy. Only
  /// shown when a session exists -- anonymous, device-only usage never
  /// uploads anything, so there'd be nothing on the server to delete.
  Widget _serverDataSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Data on the Server',
            style: AppTextStyles.sans(size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Your account syncs a private copy of your health profile to '
            'the Wellness Saheli server — what that includes is described '
            'above. You can erase that server copy at any time. Deleting '
            'it also removes this app\'s locally stored data and signs '
            'you out. Your account itself stays registered. To delete the '
            'account and all its data, choose "Delete my account '
            'permanently" below.',
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.5),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _deletingServerData ? null : _deleteServerData,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _deletingServerData
                    ? AppColors.danger.withValues(alpha: 0.5)
                    : AppColors.danger,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _deletingServerData
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Delete my data from the server',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _deletingAccount ? null : _deleteAccount,
              child: _deletingAccount
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Delete my account permanently',
                      style: AppTextStyles.sans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- AI & Diary privacy controls ----------------

  Widget _aiPrivacySection() {
    final settings = _profile!.privacySettings;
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
            'AI & Diary Privacy',
            style: AppTextStyles.sans(size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Control what Saheli AI is allowed to remember and read about '
            'you. Check-in messages are sent to the Wellness Saheli '
            'server and processed by $kAiProviderName.',
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.4),
          ),
          const SizedBox(height: 16),
          _privacyToggleRow(
            emoji: '📖',
            title: 'AI can read my diary',
            subtitle:
                'When on, Saheli AI may reference your diary entries during '
                'check-ins to give more relevant guidance.',
            value: settings.aiCanAccessDiary,
            onChanged: _setAiCanAccessDiary,
          ),
          const SizedBox(height: 12),
          _privacyToggleRow(
            emoji: '🧠',
            title: 'AI remembers past conversations',
            subtitle:
                'When off, every check-in starts fresh with no memory of '
                'earlier conversations.',
            value: settings.aiMemoryEnabled,
            onChanged: _setAiMemoryEnabled,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _confirmAndClearAiMemory,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.cardBorder),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Clear AI memory',
                    style: AppTextStyles.sans(
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _confirmAndDeleteDiaryEntries,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Delete diary entries',
                    style: AppTextStyles.sans(
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _privacyToggleRow({
    required String emoji,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.sans(size: 13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.sans(
                    size: 11,
                    color: AppColors.textSecondary,
                  ).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BouncySwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _section(String heading, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: AppTextStyles.sans(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: AppTextStyles.sans(
              size: 13,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
