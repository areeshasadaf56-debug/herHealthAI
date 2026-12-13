import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_text.dart';
import '../services/support_resources.dart';
import '../theme/app_theme.dart';

/// A gentle, dismissible card shown after a diary entry with heavy or
/// self-directed distress language is saved. It only offers support:
/// the entry is already saved, nothing is blocked, and nothing is
/// reported or sent anywhere.
Future<void> showSupportResourcesDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const ValueKey('diary-support-dialog'),
      backgroundColor: AppColors.surface,
      title: Row(
        children: [
          Icon(Icons.favorite, size: 18, color: AppColors.periodRed),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'You matter, and support is available',
              style: AppTextStyles.sans(
                size: 15,
                weight: FontWeight.w700,
                color: AppColors.periodRed,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Thank you for writing this down. It sounds like today has "
              "been really heavy, and you don't have to carry it alone.",
              style: AppTextStyles.sans(size: 13).copyWith(height: 1.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Talking to someone you trust, or to a free helpline, can help.',
              style: AppTextStyles.sans(
                size: 12.5,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.5),
            ),
            const SizedBox(height: 6),
            for (final resource in kCrisisSupportResources)
              _ResourceRow(resource: resource),
            const SizedBox(height: 10),
            Text(
              'Your entry is saved and stays private. This note is only '
              'shown to you.',
              style: AppTextStyles.sans(
                size: 11,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.4),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            'Thank you',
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

class _ResourceRow extends StatelessWidget {
  final SupportResource resource;

  const _ResourceRow({required this.resource});

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final uri = Uri.tryParse(resource.url);
    if (uri == null) return;
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Fall through to the SnackBar so the link is never unreachable.
    }
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          tr("Couldn't open the link. Visit {url} in your browser.", {
            'url': resource.url,
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            Icon(Icons.open_in_new, size: 14, color: AppColors.periodRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                resource.label,
                style: AppTextStyles.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.periodRed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
