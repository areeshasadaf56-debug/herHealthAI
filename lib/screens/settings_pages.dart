import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../l10n/language_switch.dart';
import '../providers/cycle_provider.dart';
import '../services/app_lock.dart';
import '../services/mascot_moments.dart';
import '../services/reminder_service.dart';
import '../theme/app_theme.dart';
import '../widgets/mascot/kali_mascot.dart';
import '../widgets/mascot/mascot_moment_card.dart';
import '../widgets/settings_tiles.dart';
import 'about_screen.dart';
import 'app_lock_settings_screen.dart';
import 'profile_edit_screen.dart';
import 'terms_screen.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

/// App settings: language, health profile and Kali's pop-ups.
class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool _kali = true;

  @override
  void initState() {
    super.initState();
    MascotMoments.popupsOn().then((on) {
      if (mounted) setState(() => _kali = on);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'App settings',
      children: [
        SettingsGroup(
          children: [
            const SettingsTile(
              icon: Icons.translate_rounded,
              title: 'App language',
              subtitle: 'Saheli replies in this language too.',
              trailing: LanguageSwitch(large: true),
            ),
            SettingsTile(
              icon: Icons.person_outline_rounded,
              title: 'Health Profile',
              onTap: () => _push(context, const ProfileEditScreen()),
            ),
          ],
        ),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.emoji_emotions_outlined,
              title: "Kali's pop-ups",
              subtitle:
                  'Cheerful cards for check-ins, period days and streaks. '
                  'Each one shows only once.',
              value: _kali,
              onChanged: (v) {
                setState(() => _kali = v);
                MascotMoments.setPopupsOn(v);
              },
            ),
            SettingsTile(
              icon: Icons.play_circle_outline_rounded,
              title: 'Say hi to Kali',
              onTap: () => showMascotMomentCard(
                context,
                const MascotMoment(
                  key: 'preview',
                  tag: 'Meet Kali',
                  message:
                      "Hi, I'm Kali! I'll pop in now and then to cheer you "
                      'on and give you a heads-up before your period.',
                  button: 'Nice to meet you!',
                  secondary: null,
                  mood: KaliMood.wave,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Hide content: app lock and discreet notifications.
class HideContentScreen extends StatelessWidget {
  const HideContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'Hide content',
      children: [
        const SettingsCaption(
          'Keep your health details private on a shared or borrowed phone.',
        ),
        SettingsGroup(
          children: [
            ListenableBuilder(
              listenable: AppLock.instance,
              builder: (context, _) => SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'App lock',
                subtitle: 'Ask for a PIN when the app opens',
                value: AppLock.instance.enabled ? 'On' : 'Off',
                onTap: () => _push(context, const AppLockSettingsScreen()),
              ),
            ),
            if (ReminderService.supported)
              ValueListenableBuilder<ReminderSettings>(
                valueListenable: ReminderService.instance.settings,
                builder: (context, s, _) => SettingsSwitchTile(
                  icon: Icons.notifications_off_outlined,
                  title: 'Discreet notifications',
                  subtitle:
                      "Hide words like 'period' and 'pill' in notifications",
                  value: s.discreet,
                  onChanged: (v) => ReminderService.instance.saveSettings(
                    s.copyWith(discreet: v),
                  ),
                ),
              )
            else
              const SettingsTile(
                icon: Icons.notifications_off_outlined,
                title: 'Discreet notifications',
                subtitle: 'Reminders work in the Android and iPhone app.',
                trailing: SizedBox.shrink(),
              ),
          ],
        ),
      ],
    );
  }
}

/// Reminders: the master switch and each reminder.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    return SettingsSubPage(
      title: 'Reminders',
      children: [
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.notifications_outlined,
              title: 'Reminders',
              subtitle: ReminderService.supported
                  ? 'Gentle nudges, at most one or two a day. Choose which '
                        'ones below.'
                  : 'Reminders work in the Android and iPhone app.',
              value: cycle.remindersEnabled,
              onChanged: (v) =>
                  context.read<CycleProvider>().toggleReminders(v),
            ),
          ],
        ),
        if (cycle.remindersEnabled) const ReminderOptions(),
      ],
    );
  }
}

/// Help: about the app, terms, and a rating.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, this.onRate});

  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'Help',
      children: [
        SettingsGroup(
          children: [
            SettingsTile(
              icon: Icons.info_outline_rounded,
              title: 'About Wellness Saheli',
              onTap: () => _push(context, const AboutScreen()),
            ),
            SettingsTile(
              icon: Icons.description_outlined,
              title: 'Terms & Privacy',
              onTap: () => _push(context, const TermsScreen()),
            ),
            if (onRate != null)
              SettingsTile(
                icon: Icons.star_outline_rounded,
                title: 'Rate the App',
                onTap: onRate,
              ),
          ],
        ),
        const SettingsCaption(
          'Questions about your health? Ask Saheli in the chat tab, and '
          'see a doctor for anything that worries you.',
        ),
      ],
    );
  }
}

/// The individual reminders under the master switch. Each change saves
/// and re-plans the scheduled notifications (main.dart listens).
class ReminderOptions extends StatelessWidget {
  const ReminderOptions({super.key});

  @override
  Widget build(BuildContext context) {
    if (!ReminderService.supported) return const SizedBox.shrink();
    final service = ReminderService.instance;
    return ValueListenableBuilder<ReminderSettings>(
      valueListenable: service.settings,
      builder: (context, s, _) {
        Future<void> pickTime(
          int hour,
          int minute,
          ReminderSettings Function(TimeOfDay t) apply,
        ) async {
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: hour, minute: minute),
          );
          if (picked != null) await service.saveSettings(apply(picked));
        }

        String fmt(int h, int m) {
          if (!isUrdu) return TimeOfDay(hour: h, minute: m).format(context);
          final h12 = h % 12 == 0 ? 12 : h % 12;
          final mm = m.toString().padLeft(2, '0');
          final part = h < 12
              ? 'صبح'
              : h < 16
              ? 'دوپہر'
              : h < 19
              ? 'شام'
              : 'رات';
          return '$h12:$mm $part';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _option(
                title: 'Daily check-in',
                subtitle: 'Skipped on days you have already logged',
                value: s.dailyLog,
                onChanged: (v) => service.saveSettings(s.copyWith(dailyLog: v)),
                trailingTime: s.dailyLog
                    ? fmt(s.dailyLogHour, s.dailyLogMinute)
                    : null,
                onTimeTap: () => pickTime(
                  s.dailyLogHour,
                  s.dailyLogMinute,
                  (t) => s.copyWith(
                    dailyLogHour: t.hour,
                    dailyLogMinute: t.minute,
                  ),
                ),
              ),
              _option(
                title: 'Period heads-up',
                subtitle: '2 days before your predicted period',
                value: s.periodHeadsUp,
                onChanged: (v) =>
                    service.saveSettings(s.copyWith(periodHeadsUp: v)),
              ),
              _option(
                title: 'Fertile window',
                subtitle: 'The evening before it starts',
                value: s.fertileHeadsUp,
                onChanged: (v) =>
                    service.saveSettings(s.copyWith(fertileHeadsUp: v)),
              ),
              _option(
                title: 'Pill reminder',
                subtitle: 'Same time every day',
                value: s.pill,
                onChanged: (v) => service.saveSettings(s.copyWith(pill: v)),
                trailingTime: s.pill ? fmt(s.pillHour, s.pillMinute) : null,
                onTimeTap: () => pickTime(
                  s.pillHour,
                  s.pillMinute,
                  (t) => s.copyWith(pillHour: t.hour, pillMinute: t.minute),
                ),
              ),
              _option(
                title: 'Discreet notifications',
                subtitle:
                    "Hide words like 'period' and 'pill' in notifications",
                value: s.discreet,
                onChanged: (v) => service.saveSettings(s.copyWith(discreet: v)),
                last: true,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _option({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? trailingTime,
    VoidCallback? onTimeTap,
    bool last = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      child: Row(
        children: [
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
                  ).copyWith(height: 1.3),
                ),
              ],
            ),
          ),
          if (trailingTime != null)
            TextButton(
              onPressed: onTimeTap,
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: Text(
                trailingTime,
                style: AppTextStyles.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
