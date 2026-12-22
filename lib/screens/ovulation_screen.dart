import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/cycle_provider.dart';
import '../utils/app_dates.dart';
import '../widgets/editorial.dart';
import '../widgets/cycle_overview.dart';
import '../widgets/month_calendar.dart';
import 'cycle_data_screen.dart';
import 'ovulation_detail_screen.dart';
import '../widgets/design_pack/cycle_widgets.dart';
import '../widgets/design_pack/playful.dart';

class OvulationScreen extends StatefulWidget {
  const OvulationScreen({super.key});

  @override
  State<OvulationScreen> createState() => _OvulationScreenState();
}

class _OvulationScreenState extends State<OvulationScreen> {
  final GlobalKey _phasesKey = GlobalKey();
  final GlobalKey _fertilityKey = GlobalKey();

  String _formattedDate() => formatShortDateStamp(DateTime.now());

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  /// The calendar from Home, where past period days can be marked too.
  void _openCalendar() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (_) => const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: MonthCalendar(),
        ),
      ),
    );
  }

  void _openCycleData() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CycleDataScreen()),
    );
  }

  /// Today's date shifted to the given cycle day. Calendar-day
  /// arithmetic (task 3.4) so DST never moves it.
  DateTime _onCycleDay(int today, int target) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + (target - today));
  }

  DateTime _ovulationDate(int day, int ovulationDay) =>
      _onCycleDay(day, ovulationDay);

  /// The fertile window: the five days before ovulation and the day
  /// itself (see the Ovulation phase notes below).
  DateTime _fertileStart(int day, int ovulationDay) =>
      _onCycleDay(day, ovulationDay - 5);

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final day = cycle.currentCycleDay;

    // Task 3.2: with no recorded period start there is no cycle math
    // to show -- prompt for the date instead of inventing day numbers.
    if (day == null) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(cycle),
              const SizedBox(height: 60),
              _unsetPeriodPrompt(context),
            ],
          ),
        ),
      );
    }

    final cycleLength = cycle.cycleLength;
    // Task 3.1: the model owns the ovulation-day formula now (this
    // screen used to keep its own copy that disagreed with getPhase).
    final ovulationDay = cycle.ovulationDay;
    final periodDuration = cycle.periodDuration;
    final phase = cycle.currentPhase;

    // Fertility level 0.0 - 1.0, peaks around ovulation day
    final distanceFromOvulation = (day - ovulationDay).abs();
    final fertilityLevel = (1 - (distanceFromOvulation / (cycleLength / 2)))
        .clamp(0.0, 1.0);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(cycle),
            const SizedBox(height: 12),
            PopIn(
              child: Center(
                child: DesignCycleRing(
                  day: day,
                  cycleLength: cycleLength,
                  phase: phase ?? '',
                  nextPeriod: cycle.nextPeriodDate,
                  onTap: () => _scrollTo(_phasesKey),
                ),
              ),
            ),
            const SizedBox(height: 22),
            PopIn(
              index: 1,
              child: FertileWindowCard(
                start: _fertileStart(day, ovulationDay),
                end: _ovulationDate(day, ovulationDay),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OvulationDetailScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Cycle Overview',
              actionLabel: 'View Calendar',
              onAction: _openCalendar,
            ),
            const SizedBox(height: 12),
            const PopIn(index: 2, child: WeekStrip()),
            const SizedBox(height: 14),
            CycleOverviewChart(
              day: day,
              cycleLength: cycleLength,
              periodDuration: periodDuration,
              ovulationDay: ovulationDay,
            ),
            const SizedBox(height: 16),
            NextPeriodCard(
              daysUntil: cycle.daysUntilNextPeriod,
              isLate: cycle.isLate,
              daysLate: cycle.daysLate,
              onTap: _openCycleData,
            ),
            const SizedBox(height: 26),
            const SectionHeader(title: 'Period Flow'),
            const SizedBox(height: 12),
            const PeriodFlowCard(),
            const SizedBox(height: 26),
            const SectionHeader(title: 'Symptoms'),
            const SizedBox(height: 12),
            const SymptomGrid(),
            const SizedBox(height: 26),
            KeyedSubtree(
              key: _fertilityKey,
              child: _sectionLabel('FERTILITY WINDOW'),
            ),
            const SizedBox(height: 10),
            _buildFertilityMeter(fertilityLevel),
            const SizedBox(height: 16),
            _buildStatCards(cycle, ovulationDay),
            const SizedBox(height: 24),
            KeyedSubtree(key: _phasesKey, child: _sectionLabel('CYCLE PHASES')),
            const SizedBox(height: 12),
            _phaseRow(
              title: 'Menstrual',
              days: 'Days 1–$periodDuration',
              description:
                  'The uterine lining, built up over the previous cycle, breaks down and sheds through the vagina as your period. Both estrogen and progesterone are at their lowest point of the entire cycle, which is why fatigue, low mood, and low motivation are common in these first few days. Prostaglandins trigger the uterus to contract, causing cramping that can radiate to the lower back and thighs. Bleeding is typically heaviest on days 1–2 and tapers off after. Fertility is essentially at zero right now since no egg is developing yet. Iron-rich foods, warmth on the abdomen, and gentle movement like walking can ease symptoms.',
              isActive: phase == 'Menstrual',
              color: AppColors.periodRed,
            ),
            _phaseRow(
              title: 'Follicular',
              days: 'Days 1–${ovulationDay - 1}',
              description:
                  'This phase technically overlaps with menstruation but continues after bleeding stops. The pituitary gland releases FSH (follicle-stimulating hormone), prompting a group of follicles in the ovaries to grow, each containing an immature egg. As they develop, estrogen rises steadily, which is what causes energy, mood, and mental clarity to noticeably improve as this phase progresses. The uterine lining begins rebuilding itself in preparation for a possible pregnancy. Toward the end of this phase, one dominant follicle outpaces the rest and prepares to release its egg, and fertility climbs sharply in the final few days leading into ovulation.',
              isActive: phase == 'Follicular',
              color: AppColors.symptomOrange,
            ),
            _phaseRow(
              title: 'Ovulation',
              days: 'Day $ovulationDay (avg)',
              description:
                  'A sharp surge in luteinizing hormone (LH), triggered by peak estrogen, causes the dominant follicle to rupture and release its egg into the fallopian tube. The egg itself only survives 12–24 hours, making this technically the single most fertile day of the cycle. However, because sperm can survive in the reproductive tract for 3–5 days, the fertile window effectively spans the 5 days before ovulation through the day itself — about 6 days total. Many people notice physical signs here: clear, stretchy cervical mucus (similar to raw egg white), a slight rise in basal body temperature, mild one-sided pelvic twinges, and a boost in energy, libido, and confidence as estrogen and testosterone both peak.',
              isActive: phase == 'Ovulation',
              color: AppColors.ovulationTeal,
            ),
            _phaseRow(
              title: 'Luteal',
              days: 'Days ${ovulationDay + 2}–$cycleLength',
              description:
                  'After the egg is released, the ruptured follicle transforms into a temporary structure called the corpus luteum, which produces progesterone to thicken and stabilize the uterine lining in case a fertilized egg implants. If pregnancy doesn\'t occur, the corpus luteum breaks down around 10–14 days later, causing both estrogen and progesterone to fall sharply — this hormonal drop is what triggers PMS symptoms like bloating, breast tenderness, irritability, food cravings, and low mood in the days before your period. Fertility declines steadily through this phase since ovulation has already happened. Once hormone levels bottom out, the uterine lining sheds and the cycle begins again.',
              isActive: phase == 'Luteal',
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
          ],
        ),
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

  /// Task 3.2: shown while no period start is recorded. Plain guidance
  /// plus the path to the editor -- no invented predictions.
  Widget _unsetPeriodPrompt(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('Set period date'),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CycleDataScreen()),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              const Text('🩸', style: TextStyle(fontSize: 28)),
              const SizedBox(height: 10),
              Text(
                'Set your last period start date to see fertility and '
                'phase predictions here.',
                textAlign: TextAlign.center,
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textPrimary,
                ).copyWith(height: 1.4),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Set period date',
                  style: AppTextStyles.sans(
                    size: 13,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The page's app bar already reads "Cycle Tracker", so the header is
  /// just today's date and, when the period is late, how late (task 3.3).
  Widget _buildHeader(CycleProvider cycle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _formattedDate(),
          style: AppTextStyles.sans(size: 11.5, color: AppColors.textSecondary),
        ),
        if (cycle.isLate) ...[
          Text(
            '  •  ',
            style: AppTextStyles.sans(
              size: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '${cycle.daysLate} days late',
            style: AppTextStyles.sans(
              size: 11.5,
              weight: FontWeight.w600,
              color: AppColors.periodRed,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFertilityMeter(double level) {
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
            'CURRENT FERTILITY LEVEL',
            style: AppTextStyles.sans(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: level,
              minHeight: 8,
              backgroundColor: AppColors.cardBorder,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.ovulationTeal,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Low',
                style: AppTextStyles.sans(
                  size: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                'Peak Fertile',
                style: AppTextStyles.sans(
                  size: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCards(CycleProvider cycle, int ovulationDay) {
    // Caller (build) returns early while no period date is recorded,
    // so the day is always set here (task 3.2).
    final day = cycle.currentCycleDay!;
    final daysToOvulation = ovulationDay - day;

    // Calendar-day arithmetic (task 3.4): adding a raw Duration can
    // land a day off across a DST transition; the DateTime constructor
    // normalizes the day overflow instead.
    final now = DateTime.now();
    final ovulationDate = DateTime(
      now.year,
      now.month,
      now.day + daysToOvulation,
    );
    final ovulationDateLabel = formatMonthDay(ovulationDate);

    // The window is the five days before ovulation and the day itself.
    final fertileNow = daysToOvulation >= 0 && daysToOvulation <= 5;
    final fertileWindowValue = fertileNow ? 'Active' : '6';
    final fertileWindowSub = fertileNow ? 'Fertile now' : 'days this cycle';

    return Row(
      children: [
        Expanded(
          child: _statCard(
            label: 'OVULATION DAY',
            value: daysToOvulation > 0
                ? 'In ${daysToOvulation}d'
                : (daysToOvulation == 0 ? 'Today' : 'Passed'),
            subLabel: ovulationDateLabel,
            valueColor: AppColors.ovulationTeal,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard(
            label: 'FERTILE WINDOW',
            value: fertileWindowValue,
            subLabel: fertileWindowSub,
            valueColor: AppColors.symptomOrange,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required String subLabel,
    required Color valueColor,
  }) {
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
            label,
            style: AppTextStyles.sans(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.serif(size: 20, color: valueColor)),
          const SizedBox(height: 2),
          Text(
            subLabel,
            style: AppTextStyles.sans(size: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _phaseRow({
    required String title,
    required String days,
    required String description,
    required bool isActive,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(
        isActive ? 14 : 0,
      ).copyWith(bottom: isActive ? 14 : 14),
      decoration: BoxDecoration(
        color: isActive ? color.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(18),
        border: isActive
            ? Border.all(color: color.withValues(alpha: 0.5), width: 1)
            : const Border(
                bottom: BorderSide(color: AppColors.cardBorder, width: 1),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.sans(
                        size: 14,
                        weight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (isActive) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'CURRENT PHASE',
                          style: AppTextStyles.sans(
                            size: 11,
                            weight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  days,
                  style: AppTextStyles.sans(
                    size: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: AppTextStyles.sans(
                    size: 12,
                    color: isActive
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
