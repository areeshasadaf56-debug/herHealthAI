import 'package:flutter/material.dart' hide Text;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../models/health_profile.dart';
import '../providers/cycle_provider.dart';
import '../services/cycle_report.dart';
import '../services/cycle_report_pdf.dart';
import '../services/health_profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_lock.dart';
import '../widgets/tool_page.dart';

/// "Doctor report": turns what she has logged into a one-to-two page PDF
/// she can share, save or print before an appointment. Everything is
/// built on the phone; nothing is sent to the server.
class CycleReportScreen extends StatefulWidget {
  const CycleReportScreen({super.key});

  @override
  State<CycleReportScreen> createState() => _CycleReportScreenState();
}

class _CycleReportScreenState extends State<CycleReportScreen> {
  int _months = 6;
  bool _includeDiary = false;
  bool _busy = false;
  HealthProfile? _profile;

  @override
  void initState() {
    super.initState();
    final service = HealthProfileService();
    _profile = service.profileUpdated.value;
    service
        .loadProfile()
        .then((p) {
          if (mounted) setState(() => _profile = p);
        })
        .catchError((_) {});
  }

  CycleReportData _data(CycleProvider cycle) => buildCycleReportData(
    name: cycle.userName,
    cycle: cycle.cycleData,
    logs: cycle.dailyLogs,
    periodStarts: cycle.periodStarts,
    profile: _profile,
    months: _months,
    includeDiary: _includeDiary,
  );

  Future<void> _share(CycleProvider cycle) async {
    setState(() => _busy = true);
    try {
      final bytes = await buildCycleReportPdf(_data(cycle));
      final now = DateTime.now();
      final stamp =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'cycle-report-$stamp.pdf',
      );
    } catch (e) {
      debugPrint('Cycle report failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't create the report. Please try again."),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final data = _data(cycle);
    final avg = data.averageCycleLength;

    return ToolPage(
      title: 'Doctor report',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'A short PDF of your cycles, symptoms and contraception to show '
            'your doctor. It is made on your phone and only leaves it if '
            'you share it.',
            style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('TIME COVERED'),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 3, label: Text('3 months')),
                    ButtonSegment(value: 6, label: Text('6 months')),
                    ButtonSegment(value: 12, label: Text('12 months')),
                  ],
                  selected: {_months},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _months = s.first),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _includeDiary,
                  onChanged: (v) => setState(() => _includeDiary = v),
                  title: Text(
                    'Include diary notes',
                    style: AppTextStyles.sans(
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Off by default. Your written notes stay private unless '
                    'you turn this on.',
                    style: AppTextStyles.sans(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('WHAT YOUR DOCTOR WILL SEE'),
                const SizedBox(height: 10),
                _row('Periods recorded', '${data.periods.length}'),
                _row(
                  'Average cycle',
                  avg == null ? 'Need 2 periods' : '${avg.round()} days',
                ),
                _row(
                  'Most logged symptom',
                  data.topSymptoms.isEmpty
                      ? 'None yet'
                      : data.topSymptoms.first.key,
                ),
                _row(
                  'Contraception',
                  data.currentContraception ?? 'None recorded',
                ),
                if (_includeDiary)
                  _row('Diary notes', '${data.diaryNotes.length}'),
                if (data.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Worth discussing',
                    style: AppTextStyles.sans(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final n in data.notes)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('• $n', style: AppTextStyles.sans(size: 13)),
                    ),
                ],
              ],
            ),
          ),
          if (data.periods.length < 2) ...[
            const SizedBox(height: 12),
            Text(
              'Tip: log the first day of each period (tap the day on Home) '
              'so the report can show your cycle lengths.',
              style: AppTextStyles.sans(
                size: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 20),
          PremiumBuilder(
            builder: (context, premium) => premium
                ? FilledButton.icon(
                    key: const ValueKey('cycle-report-share'),
                    onPressed: _busy ? null : () => _share(cycle),
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(_busy ? 'Creating…' : 'Create and share PDF'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                  )
                : const PremiumLockCard(
                    icon: Icons.picture_as_pdf_rounded,
                    title: 'The doctor report is a Premium feature',
                    message:
                        'Preview what your doctor will see above for free. '
                        'Creating and sharing the PDF comes with Premium.',
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            'Self-reported data. It helps the conversation; it is not a '
            'diagnosis.',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(size: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.cardBorder),
    ),
    // Own Material so the switch row's ink splash shows above the card.
    child: Material(type: MaterialType.transparency, child: child),
  );

  Widget _label(String t) => Text(
    t,
    style: AppTextStyles.sans(
      size: 11,
      weight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
  );

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(k, style: AppTextStyles.sans(size: 13))),
        Flexible(
          child: Text(
            v,
            textAlign: TextAlign.end,
            style: AppTextStyles.sans(size: 13, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
