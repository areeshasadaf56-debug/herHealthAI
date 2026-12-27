import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../config/disclosures.dart';
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';

/// Opens the full privacy policy in the phone's browser. Both app stores
/// want the policy reachable from inside the app.
class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      if (await launchUrl(
        Uri.parse(kPrivacyPolicyUrl),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Fall through to the SnackBar so the address is never unreachable.
    }
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          tr("Couldn't open the link. Visit {url} in your browser.", {
            'url': kPrivacyPolicyUrl,
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _open(context),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(48, 48),
      ),
      icon: const Icon(Icons.open_in_new, size: 16),
      label: Text(
        'Read the full privacy policy',
        style: AppTextStyles.sans(
          size: 13,
          weight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
