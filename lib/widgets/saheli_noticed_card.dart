import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../l10n/language_provider.dart';
import '../providers/cycle_provider.dart';
import '../screens/cycle_report_screen.dart';
import '../services/insights_service.dart';
import '../services/premium_service.dart';
import 'premium_lock.dart';
import '../services/pattern_insights.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';

/// Home's weekly "Saheli noticed" card. Patterns are found on the phone;
/// Saheli (POST /insights) only writes them up warmly in English or Urdu
/// when she taps the button. If the server can't be reached, the
/// phone's own findings are shown instead, so the card is never empty.
class SaheliNoticedCard extends StatefulWidget {
  final InsightsService? service;
  const SaheliNoticedCard({super.key, this.service});

  @override
  State<SaheliNoticedCard> createState() => _SaheliNoticedCardState();
}

class _SaheliNoticedCardState extends State<SaheliNoticedCard> {
  late final InsightsService _service = widget.service ?? InsightsService();
  WeeklyInsights? _insights;
  bool _loading = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    _service.cached().then((c) {
      if (mounted && c != null) setState(() => _insights = c);
    });
  }

  Future<void> _fetch(PatternSummary p, String lang) async {
    setState(() {
      _loading = true;
      _note = null;
    });
    try {
      final r = await _service.fetch(summary: p.summary, language: lang);
      if (mounted) setState(() => _insights = r);
    } on InsightsException catch (e) {
      if (mounted) setState(() => _note = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final lang = context.watch<LanguageProvider>().isUrdu ? 'ur' : 'en';
    return ListenableBuilder(
      listenable: PremiumService.instance,
      builder: (context, _) => _card(cycle, lang),
    );
  }

  Widget _card(CycleProvider cycle, String lang) {
    final p = findPatterns(
      cycle: cycle.cycleData,
      logs: cycle.dailyLogs,
      periodStarts: cycle.periodStarts,
    );
    final insights = _insights;
    final fresh = insights != null && insights.isFresh(DateTime.now(), lang);

    return Container(
      key: const ValueKey('saheli-noticed'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const LotusMark(size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Saheli noticed',
                  style: AppTextStyles.serif(size: 18),
                ),
              ),
              if (fresh && !_loading)
                IconButton(
                  tooltip: tr('Refresh'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _fetch(p, lang),
                  icon: const Icon(
                    Icons.refresh,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (!p.hasEnoughData && !fresh)
            Text(
              tr(
                'Log your mood and symptoms on a few more days '
                '({n} of 5 so far) and Saheli will start spotting '
                'patterns across your cycle.',
                {'n': p.loggedDays},
              ),
              style: _body,
            )
          else if (fresh) ...[
            if (insights.headline.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  insights.headline,
                  style: AppTextStyles.sans(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            for (final i in insights.items) _item(i.title, i.body),
            if (insights.seeDoctor && insights.seeDoctorReason != null)
              _doctorNote(insights.seeDoctorReason!),
          ] else ...[
            if (_note != null) ...[
              Text(
                _note!,
                style: AppTextStyles.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (p.patterns.isEmpty)
              Text(
                'No clear patterns yet. Keep logging and check back next '
                'week.',
                style: _body,
              )
            else if (_note != null)
              for (final l in p.patterns.take(3)) _item(l.title, l.body)
            else
              Text(
                'Saheli found ${p.patterns.length} '
                'pattern${p.patterns.length == 1 ? '' : 's'} in your last '
                '90 days of logs.',
                style: _body,
              ),
            const SizedBox(height: 10),
            if (!PremiumService.instance.isPremium) ...[
              // Free: what the phone found, then the upsell for
              // Saheli's weekly write-up (the server also refuses it).
              if (_note == null)
                for (final l in p.patterns.take(2)) _item(l.title, l.body),
              const SizedBox(height: 10),
              const PremiumLockCard(
                icon: Icons.auto_awesome,
                title: "Saheli's weekly insights",
                message:
                    'Get a warm weekly write-up of your patterns, with tips '
                    'and a nudge when something is worth a check-up.',
              ),
            ] else if (_note == null || p.patterns.isNotEmpty)
              FilledButton.icon(
                key: const ValueKey('saheli-noticed-fetch'),
                onPressed: _loading ? null : () => _fetch(p, lang),
                icon: _loading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome, size: 18),
                label: Text(
                  _loading
                      ? 'Looking…'
                      : (_note == null
                            ? "See this week's insights"
                            : 'Try again'),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Sends Saheli a summary of your logs (counts and patterns), '
              'never your diary or name.',
              style: AppTextStyles.sans(
                size: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  TextStyle get _body => AppTextStyles.sans(size: 13).copyWith(height: 1.4);

  Widget _item(String title, String body) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
        ),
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
              Text(body, style: _body),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _doctorNote(String reason) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.blushPink,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.medical_services_outlined,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(reason, style: _body),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CycleReportScreen()),
                ),
                child: const Text('Make a report for your doctor'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
