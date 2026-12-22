import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../providers/cycle_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_dates.dart';

class CycleDataScreen extends StatefulWidget {
  const CycleDataScreen({super.key});

  @override
  State<CycleDataScreen> createState() => _CycleDataScreenState();
}

class _CycleDataScreenState extends State<CycleDataScreen> {
  late int _cycleLength;
  late int _periodDuration;
  // Task 3.2: null while the user hasn't set a period start yet -- the
  // row shows "Not set" and the picker opens on today.
  DateTime? _lastPeriodStart;

  @override
  void initState() {
    super.initState();
    final cycle = context.read<CycleProvider>();
    _cycleLength = cycle.cycleLength;
    _periodDuration = cycle.periodDuration;
    _lastPeriodStart = cycle.cycleData.lastPeriodStart;
  }

  String _formatDate(DateTime date) => formatShortDate(date);

  Future<void> _pickLastPeriodStart() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = today.subtract(const Duration(days: 365));
    // The picker asserts that initialDate sits inside [firstDate,
    // lastDate]. A stored start can be outside it (an old date, or a
    // future one saved by an earlier build), so clamp before opening.
    var initial = _lastPeriodStart ?? today;
    if (initial.isAfter(today)) initial = today;
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      // Task 3.2: nothing recorded yet -> open the picker on today.
      initialDate: initial,
      firstDate: first,
      lastDate: today,
      helpText: 'First day of your last period',
    );
    if (picked != null && mounted) {
      setState(() => _lastPeriodStart = picked);
      context.read<CycleProvider>().updateLastPeriodStart(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _backHeader(context, 'Cycle Data'),
              const SizedBox(height: 20),
              _sectionHeading('LAST PERIOD'),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _pickLastPeriodStart,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Text('🩸', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Start date',
                          style: AppTextStyles.sans(
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        _lastPeriodStart == null
                            ? 'Not set'
                            : _formatDate(_lastPeriodStart!),
                        style: AppTextStyles.sans(
                          size: 13,
                          // Task 3.2: unset state reads as muted text.
                          color: _lastPeriodStart == null
                              ? AppColors.textSecondary
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _sectionHeading('CYCLE LENGTH'),
              const SizedBox(height: 10),
              _stepperCard(
                label: 'Average cycle length',
                value: _cycleLength,
                unit: 'days',
                min: 21,
                max: 45,
                onChanged: (val) {
                  setState(() => _cycleLength = val);
                  context.read<CycleProvider>().updateCycleLength(val);
                },
              ),
              const SizedBox(height: 20),
              _sectionHeading('PERIOD DURATION'),
              const SizedBox(height: 10),
              _stepperCard(
                label: 'Average period length',
                value: _periodDuration,
                unit: 'days',
                min: 2,
                max: 10,
                onChanged: (val) {
                  setState(() => _periodDuration = val);
                  context.read<CycleProvider>().updatePeriodDuration(val);
                },
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.ovulationTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.ovulationTeal.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Changes here update your predictions immediately across the app.',
                        style: AppTextStyles.sans(
                          size: 11,
                          color: AppColors.textSecondary,
                        ).copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backHeader(BuildContext context, String title) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Icon(
              Icons.arrow_back,
              semanticLabel: tr('Back'),
              size: 18,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(title, style: AppTextStyles.serif(size: 20)),
      ],
    );
  }

  Widget _sectionHeading(String text) {
    return Text(
      text,
      style: AppTextStyles.sans(
        size: 11,
        weight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _stepperCard({
    required String label,
    required int value,
    required String unit,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.sans(size: 14, weight: FontWeight.w600),
            ),
          ),
          _stepperButton(
            icon: Icons.remove,
            action: 'Decrease',
            what: label,
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 56,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: AppTextStyles.sans(
                size: 13,
                color: AppColors.primary,
                weight: FontWeight.w600,
              ),
            ),
          ),
          _stepperButton(
            icon: Icons.add,
            action: 'Increase',
            what: label,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({
    required IconData icon,
    required String action,
    required String what,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '${tr(action)}: ${tr(what)}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.cardBorder.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
