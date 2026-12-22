import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../widgets/design_pack/condition_intro.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial.dart';
import '../services/pcos_api_service.dart';
import '../services/api_error.dart';
import '../models/health_profile.dart';
import '../services/health_profile_service.dart';
import '../widgets/app_animations.dart';
import '../widgets/pcos_comfort.dart'; // COMFORT_UI

/// A single bullet/paragraph line inside a card body.
/// If [boldLead] is set, it's rendered bold and inline before [text].
class PcosLine {
  final String? boldLead;
  final String text;
  final String? number; // e.g. "1", "2", "3" for numbered criteria

  const PcosLine({this.boldLead, required this.text, this.number});
}

class PcosTag {
  final String label;
  final Color color;
  const PcosTag(this.label, this.color);
}

class PcosScreen extends StatefulWidget {
  const PcosScreen({super.key});

  @override
  State<PcosScreen> createState() => _PcosScreenState();
}

class _PcosScreenState extends State<PcosScreen> {
  final GlobalKey _tabsKey = GlobalKey();
  int _activeTab = 0;

  // ---- Detection form state ----
  final _formKey = GlobalKey<FormState>();

  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  // How many days the period lasts (days of bleeding), NOT the cycle
  // length: the Kerala dataset's "Cycle length(days)" column the model
  // was trained on holds period length (median 5, range 0-12).
  final _periodLengthController = TextEditingController();
  int? _profileCycleLengthDays;
  final _prlController = TextEditingController();
  final _vitD3Controller = TextEditingController();
  final _prgController = TextEditingController();
  final _rbsController = TextEditingController();
  final _bpSystolicController = TextEditingController();
  final _bpDiastolicController = TextEditingController();
  final _follicleLController = TextEditingController();
  final _follicleRController = TextEditingController();
  final _avgFSizeLController = TextEditingController();
  final _avgFSizeRController = TextEditingController();
  final _endometriumController = TextEditingController();

  String _cycleRegularity = 'Regular';
  bool _weightGain = false;
  bool _hairGrowth = false;
  bool _skinDarkening = false;
  bool _hairLoss = false;
  bool _pimples = false;
  bool _fastFood = false;
  bool _regularExercise = false;

  bool _isLoading = false;
  PcosResult? _result;
  String? _errorText;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  /// Pre-fills whatever the AI check-in / diary already knows, so the
  /// person doesn't retype data she's already given the app. Only fills
  /// fields that are currently empty -- never overwrites something she's
  /// already typed into the form.
  Future<void> _prefillFromProfile() async {
    final profile = await HealthProfileService().loadProfile();
    if (!mounted) return;

    bool filledSomething = false;

    setState(() {
      if (_ageController.text.isEmpty && profile.demographics.ageYrs != null) {
        _ageController.text = profile.demographics.ageYrs.toString();
        filledSomething = true;
      }
      if (_weightController.text.isEmpty &&
          profile.demographics.weightKg != null) {
        _weightController.text = profile.demographics.weightKg.toString();
        filledSomething = true;
      }
      if (_heightController.text.isEmpty &&
          profile.demographics.heightCm != null) {
        _heightController.text = profile.demographics.heightCm.toString();
        filledSomething = true;
      }
      if (profile.reproductiveHistory.cycleRegularity != null) {
        _cycleRegularity = profile.reproductiveHistory.cycleRegularity!;
        filledSomething = true;
      }
      // Not prefilled into the form: the profile stores the cycle
      // length (period start to period start, ~28 days), but the
      // model's input is the period length (days of bleeding). Kept
      // only for the doctor-visit notes.
      _profileCycleLengthDays = profile.reproductiveHistory.cycleLengthDays;
      if (profile.lifestyle.fastFoodFrequent != null) {
        _fastFood = profile.lifestyle.fastFoodFrequent!;
        filledSomething = true;
      }
      if (profile.lifestyle.regularExercise != null) {
        _regularExercise = profile.lifestyle.regularExercise!;
        filledSomething = true;
      }
      _prefilled = filledSomething;
    });
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _periodLengthController.dispose();
    _prlController.dispose();
    _vitD3Controller.dispose();
    _prgController.dispose();
    _rbsController.dispose();
    _bpSystolicController.dispose();
    _bpDiastolicController.dispose();
    _follicleLController.dispose();
    _follicleRController.dispose();
    _avgFSizeLController.dispose();
    _avgFSizeRController.dispose();
    _endometriumController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 12),
            ConditionIntro(
              image: 'assets/brand/pcos_uterus.png',
              title: 'PCOS',
              subtitle: '(Polycystic Ovary Syndrome)',
              description:
                  'A common hormonal condition that affects ovulation, periods and overall hormonal balance.',
              rows: [
                (
                  Icons.spa_outlined,
                  'Symptoms',
                  () => _jumpTo('SYMPTOMS & DIAGNOSIS'),
                ),
                (
                  Icons.science_outlined,
                  'Causes',
                  () => _jumpTo('HORMONES & CAUSES'),
                ),
                (
                  Icons.medical_services_outlined,
                  'Management',
                  () => _jumpTo('MANAGEMENT & TREATMENT'),
                ),
                (
                  Icons.self_improvement_rounded,
                  'Lifestyle Tips',
                  () => _jumpTo('MENTAL HEALTH & DAILY LIFE'),
                ),
              ],
            ),
            const SizedBox(height: 26),
            _buildCommonSymptoms(context),
            const SizedBox(height: 26),
            KeyedSubtree(key: _tabsKey, child: _buildTabs()),
            const SizedBox(height: 20),
            if (_activeTab == 0)
              AppSwitcher(
                tabKey: _activeTab,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildInformationTab(),
                ),
              )
            else
              AppSwitcher(
                tabKey: _activeTab,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _buildDetectionTab(),
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    // Task 8.1: pushed as a full-screen tool, so the title bar carries
    // its own back arrow when the route can pop.
    return const ScreenTitleBar(title: 'PCOS');
  }

  Widget _buildTabs() {
    return Row(
      children: [
        Expanded(child: _tabButton('ℹ️', 'Information', 0, AppColors.primary)),
        const SizedBox(width: 10),
        Expanded(
          child: _tabButton('🔍', 'Detection', 1, AppColors.ovulationTeal),
        ),
      ],
    );
  }

  Widget _tabButton(String emoji, String label, int index, Color activeColor) {
    final isActive = _activeTab == index;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive
              ? activeColor.withValues(alpha: 0.18)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? activeColor.withValues(alpha: 0.6)
                : AppColors.cardBorder,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.sans(
                size: 13,
                weight: FontWeight.w600,
                color: isActive
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // INFORMATION TAB (unchanged from your original)
  // =========================================================
  List<Widget> _buildInformationTab() {
    return [
      _sectionLabel('WHAT IS PCOS?'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '💡',
        badgeColor: AppColors.primary,
        title: 'Overview',
        subtitle: 'PCOS basics',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'PCOS (Polycystic Ovary Syndrome) is a common hormonal condition affecting the ovaries and metabolism. Despite the name, many people with PCOS do not actually have cysts on their ovaries — the name reflects how the condition was first described on ultrasound, not how it\'s diagnosed today.',
          ),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('SYMPTOMS & DIAGNOSIS'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '📋',
        badgeColor: AppColors.symptomOrange,
        title: 'Common Symptoms',
        subtitle: 'How PCOS presents',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            boldLead: 'Menstrual irregularities',
            text:
                'Infrequent, irregular, or prolonged periods. Some people have fewer than 8 cycles per year.',
          ),
          PcosLine(
            boldLead: 'Hyperandrogenism',
            text:
                'Elevated androgens causing excess facial or body hair (hirsutism), acne, and scalp hair thinning.',
          ),
          PcosLine(
            boldLead: 'Metabolic symptoms',
            text:
                'Weight gain, difficulty losing weight, fatigue, sugar cravings, and insulin resistance.',
          ),
          PcosLine(
            boldLead: 'Mood changes',
            text:
                'Anxiety and depression are significantly more common in people with PCOS.',
          ),
        ],
        tags: const [
          PcosTag('Irregular periods', AppColors.ovulationTeal),
          PcosTag('Hirsutism', AppColors.symptomOrange),
          PcosTag('Acne', AppColors.periodRed),
          PcosTag('Insulin resistance', AppColors.primary),
        ],
      ),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🔍',
        badgeColor: AppColors.ovulationTeal,
        title: 'Diagnosis (Rotterdam Criteria)',
        subtitle: 'How it is identified',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'PCOS is diagnosed when at least 2 of the following 3 criteria are met:',
          ),
          PcosLine(
            number: '1',
            boldLead: 'Irregular or absent ovulation',
            text: 'reflected in irregular or missing periods.',
          ),
          PcosLine(
            number: '2',
            boldLead: 'Clinical or biochemical hyperandrogenism',
            text:
                'excess hair growth, acne, or elevated androgen levels on a blood test.',
          ),
          PcosLine(
            number: '3',
            boldLead: 'Polycystic ovarian morphology on ultrasound',
            text:
                '12 or more follicles in an ovary or increased ovarian volume.',
          ),
        ],
        tags: const [
          PcosTag('Blood tests', AppColors.ovulationTeal),
          PcosTag('Ultrasound', AppColors.primary),
          PcosTag('2 of 3 criteria', AppColors.moodYellow),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('HORMONES & CAUSES'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '⚡',
        badgeColor: AppColors.accent,
        title: 'Hormonal Imbalances',
        subtitle: 'What goes wrong inside the body',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'In PCOS, the pituitary releases more LH relative to FSH, stimulating the ovaries to produce excess androgens instead of allowing normal follicle maturation and ovulation.',
          ),
          PcosLine(
            boldLead: 'Insulin resistance',
            text:
                'is present in up to 70% of people with PCOS. High insulin further stimulates androgen production and reduces sex-hormone-binding globulin (SHBG), leaving more free testosterone in the blood.',
          ),
          PcosLine(
            boldLead: 'Chronic low-grade inflammation',
            text:
                'also contributes to androgen production and the metabolic features of the condition.',
          ),
        ],
        tags: const [
          PcosTag('High LH', AppColors.accent),
          PcosTag('High androgens', AppColors.periodRed),
          PcosTag('Low SHBG', AppColors.moodYellow),
          PcosTag('Insulin resistance', AppColors.primary),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('MANAGEMENT & TREATMENT'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🌿',
        badgeColor: AppColors.ovulationTeal,
        title: 'Lifestyle & Diet',
        subtitle: 'First-line management',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'Even a 5–10% reduction in body weight (where applicable) can significantly restore ovulation and reduce androgen levels.',
          ),
          PcosLine(
            boldLead: 'Diet',
            text:
                'A low-GI diet helps manage insulin resistance. Focus on whole grains, legumes, lean protein, and healthy fats.',
          ),
          PcosLine(
            boldLead: 'Exercise',
            text:
                'Both aerobic and resistance training improve insulin sensitivity. Aim for 150 minutes of moderate activity per week.',
          ),
          PcosLine(
            boldLead: 'Sleep & stress',
            text:
                'Poor sleep and chronic stress worsen cortisol and insulin levels.',
          ),
        ],
        tags: const [
          PcosTag('Low-GI diet', AppColors.ovulationTeal),
          PcosTag('Exercise', AppColors.primary),
          PcosTag('Sleep hygiene', AppColors.accent),
        ],
      ),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '💊',
        badgeColor: AppColors.periodRed,
        title: 'Medications',
        subtitle: 'Medical treatment options',
        initiallyExpanded: false,
        lines: const [
          PcosLine(
            boldLead: 'Combined pill',
            text:
                'Regulates cycles, lowers androgens, and protects the uterine lining.',
          ),
          PcosLine(
            boldLead: 'Metformin',
            text:
                'Improves insulin sensitivity and can help restore ovulation.',
          ),
          PcosLine(
            boldLead: 'Anti-androgens',
            text:
                'Reduce excess hair growth and acne, usually combined with contraception.',
          ),
          PcosLine(
            boldLead: 'Fertility medication',
            text:
                'Such as letrozole may be used to induce ovulation when trying to conceive.',
          ),
        ],
      ),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '⏳',
        badgeColor: AppColors.moodYellow,
        title: 'Long-Term Health Risks',
        subtitle: 'Why monitoring over time matters',
        initiallyExpanded: false,
        lines: const [
          PcosLine(
            boldLead: 'Type 2 diabetes',
            text:
                'Insulin resistance raises long-term risk, so regular glucose screening is recommended.',
          ),
          PcosLine(
            boldLead: 'Cardiovascular disease',
            text:
                'Higher rates of high blood pressure and cholesterol are seen in PCOS.',
          ),
          PcosLine(
            boldLead: 'Endometrial health',
            text:
                'Infrequent periods can let the uterine lining build up, raising long-term risk if untreated.',
          ),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('HOW COMMON & WHO IT AFFECTS'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🌍',
        badgeColor: AppColors.primary,
        title: 'Who Gets PCOS?',
        subtitle: 'Common, variable, and often undiagnosed',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'PCOS affects roughly 8–13% of women of reproductive age, depending on which diagnostic criteria are used. Many people remain undiagnosed because symptoms can be dismissed or attributed to stress, weight, or "just irregular periods."',
          ),
          PcosLine(
            boldLead: 'It can start in the teen years',
            text:
                'but diagnosing adolescents is tricky because irregular periods and acne are also common in early puberty. A clinician looks for a consistent pattern over time.',
          ),
          PcosLine(
            boldLead: 'It affects all body sizes',
            text:
                'Weight can worsen insulin resistance and some symptoms, but it is not the cause and not a requirement for diagnosis.',
          ),
          PcosLine(
            boldLead: 'The name is misleading',
            text:
                'You do not need to have ovarian cysts to have PCOS. The "polycystic" appearance on ultrasound is only one possible criterion.',
          ),
        ],
        tags: const [
          PcosTag('8–13% prevalence', AppColors.primary),
          PcosTag('All body sizes', AppColors.ovulationTeal),
          PcosTag('Often undiagnosed', AppColors.moodYellow),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('FERTILITY & PREGNANCY'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🌱',
        badgeColor: AppColors.ovulationTeal,
        title: 'Fertility & Pregnancy',
        subtitle: 'PCOS is common — infertility is not inevitable',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'PCOS is a common cause of ovulation-related infertility, but many people with PCOS conceive naturally. When ovulation is irregular, the main issue is often not releasing an egg regularly, not a permanent inability to conceive.',
          ),
          PcosLine(
            boldLead: 'Ovulation treatment',
            text:
                'Lifestyle changes, letrozole (often first-line), metformin, or clomiphene can help restore ovulation. IVF is an option when other treatments are not enough.',
          ),
          PcosLine(
            boldLead: 'Pregnancy risks',
            text:
                'PCOS is associated with higher rates of gestational diabetes, high blood pressure or pre-eclampsia, and preterm birth, so early antenatal care matters.',
          ),
          PcosLine(
            boldLead: 'Preconception planning',
            text:
                'Review medications, start folic acid, and discuss timing with a clinician before trying to conceive.',
          ),
        ],
        tags: const [
          PcosTag('Many conceive', AppColors.ovulationTeal),
          PcosTag('Ovulation treatment', AppColors.primary),
          PcosTag('Early antenatal care', AppColors.moodYellow),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('MENTAL HEALTH & DAILY LIFE'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '💚',
        badgeColor: AppColors.accent,
        title: 'Mental Health & Energy',
        subtitle: 'The parts that are easy to miss',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'Depression and anxiety are more common in people with PCOS, and body-image concerns, acne, hair growth, and fertility stress can all take a toll. These are real parts of the condition, not a sign of weakness.',
          ),
          PcosLine(
            boldLead: 'Ask for support',
            text:
                'Counselling, cognitive behavioural therapy, and peer support can help. Screening for low mood should be part of routine care.',
          ),
          PcosLine(
            boldLead: 'Sleep and fatigue',
            text:
                'Sleep apnoea is more common with PCOS, especially with weight gain. If you snore heavily or feel exhausted despite sleep, mention it to a clinician.',
          ),
          PcosLine(
            boldLead: 'Small, sustainable changes',
            text:
                'Restriction and crash diets often backfire. Regular meals, movement you enjoy, and realistic sleep goals are more useful than perfection.',
          ),
        ],
        tags: const [
          PcosTag('Mood support', AppColors.accent),
          PcosTag('Sleep apnoea', AppColors.moodYellow),
          PcosTag('No perfection', AppColors.ovulationTeal),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('MYTHS & FACTS'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '💬',
        badgeColor: AppColors.moodYellow,
        title: 'Myths & Facts',
        subtitle: 'What PCOS is — and is not',
        initiallyExpanded: false,
        lines: const [
          PcosLine(
            boldLead: 'Myth: PCOS means you have ovarian cysts.',
            text:
                'Fact: not necessarily. The name is historical; many people with PCOS do not have cysts.',
          ),
          PcosLine(
            boldLead: 'Myth: only overweight people get PCOS.',
            text:
                'Fact: PCOS affects people of all body sizes. Weight can affect symptoms but is not the cause.',
          ),
          PcosLine(
            boldLead: 'Myth: weight loss cures PCOS.',
            text:
                'Fact: weight loss can improve ovulation and symptoms for some people, but it is not a cure and not a moral obligation.',
          ),
          PcosLine(
            boldLead: 'Myth: the pill is the only treatment.',
            text:
                'Fact: options include lifestyle support, metformin, anti-androgens, cycle regulation, and fertility treatment. The right choice depends on your goals.',
          ),
          PcosLine(
            boldLead: 'Myth: PCOS means you cannot get pregnant.',
            text:
                'Fact: many people with PCOS conceive, sometimes with help. Infertility is not inevitable.',
          ),
          PcosLine(
            boldLead: 'Myth: it goes away after menopause.',
            text:
                'Fact: periods stop, but metabolic and cardiovascular risks can persist, so monitoring still matters.',
          ),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('WHEN TO SEE A DOCTOR'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🩺',
        badgeColor: AppColors.periodRed,
        title: 'When to Seek Care',
        subtitle: 'Symptoms that deserve a conversation',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            boldLead: 'Periods missing for 3 months or more',
            text:
                'when you are not pregnant, or cycles that are consistently very irregular, very heavy, or prolonged.',
          ),
          PcosLine(
            boldLead: 'Rapid or severe skin and hair changes',
            text:
                'such as severe acne, excess facial or body hair, or scalp hair thinning.',
          ),
          PcosLine(
            boldLead: 'Difficulty conceiving',
            text:
                'after 12 months of trying (6 months if you are over 35), or sooner if your cycles are very irregular.',
          ),
          PcosLine(
            boldLead: 'Signs of high blood sugar',
            text:
                'such as excessive thirst, frequent urination, unexplained fatigue, or recurrent infections.',
          ),
          PcosLine(
            boldLead: 'Low mood or disordered eating',
            text:
                'PCOS can affect mental health and body image. Asking for help is part of good care.',
          ),
        ],
        tags: const [
          PcosTag('Irregular cycles', AppColors.periodRed),
          PcosTag('Fertility', AppColors.primary),
          PcosTag('Metabolic health', AppColors.moodYellow),
        ],
      ),
      const SizedBox(height: 20),
      _sectionLabel('QUESTIONS TO ASK'),
      const SizedBox(height: 12),
      PcosCard(
        emoji: '🗣️',
        badgeColor: AppColors.ovulationTeal,
        title: 'Questions for Your Clinician',
        subtitle: 'Make the appointment count',
        initiallyExpanded: true,
        lines: const [
          PcosLine(
            text:
                'Do I meet the Rotterdam criteria? Which tests do I need, and when should they be done in my cycle?',
          ),
          PcosLine(
            text:
                'Should I be screened for diabetes, high cholesterol, high blood pressure, and sleep apnoea?',
          ),
          PcosLine(
            text:
                'What are my options for cycle regulation, acne, and excess hair, and which are safe for me?',
          ),
          PcosLine(
            text:
                'If my periods are infrequent, how will we protect my endometrial lining?',
          ),
          PcosLine(
            text:
                'What lifestyle changes are realistic for my life, and what support is available?',
          ),
          PcosLine(
            text:
                'If I want to conceive, what are my options and when should I ask for a fertility referral?',
          ),
        ],
      ),
    ];
  }

  // =========================================================
  // DETECTION TAB — now a real, working form (no Coming Soon)
  // =========================================================
  Widget _prefillBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.ovulationTeal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.ovulationTeal.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 15, color: AppColors.ovulationTeal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Some fields were pre-filled from your profile. Review and edit as needed.',
              style: AppTextStyles.sans(
                size: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDetectionTab() {
    return [
      const PcosComfortBanner(),
      const SizedBox(height: 16),
      _detectionHeroCard(),
      const SizedBox(height: 16),
      if (_prefilled) _prefillBanner(),
      const SizedBox(height: 8),
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionLabel('PERSONAL DETAILS'),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField('Age (yrs)', _ageController, hint: 'e.g. 24'),
              _numberField('Weight (kg)', _weightController, hint: 'e.g. 58'),
            ),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField('Height (cm)', _heightController, hint: 'e.g. 162'),
              _numberField(
                'Period length (days)',
                _periodLengthController,
                hint: 'e.g. 5',
              ),
            ),
            const SizedBox(height: 12),
            _cycleRegularityToggle(),
            const SizedBox(height: 20),

            _sectionLabel('HORMONAL & LAB MARKERS'),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField('PRL (ng/mL)', _prlController, hint: 'e.g. 18.5'),
              _numberField(
                'Vit D3 (ng/mL)',
                _vitD3Controller,
                hint: 'e.g. 32.0',
              ),
            ),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField('PRG (ng/mL)', _prgController, hint: 'e.g. 1.2'),
              _numberField('RBS (mg/dl)', _rbsController, hint: 'e.g. 95'),
            ),
            const SizedBox(height: 20),

            _sectionLabel('BLOOD PRESSURE'),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField(
                'Systolic (mmHg)',
                _bpSystolicController,
                hint: 'e.g. 120',
              ),
              _numberField(
                'Diastolic (mmHg)',
                _bpDiastolicController,
                hint: 'e.g. 80',
              ),
            ),
            const SizedBox(height: 20),

            _sectionLabel('ULTRASOUND FINDINGS'),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField(
                'Follicle No. (L)',
                _follicleLController,
                hint: 'e.g. 12',
              ),
              _numberField(
                'Follicle No. (R)',
                _follicleRController,
                hint: 'e.g. 11',
              ),
            ),
            const SizedBox(height: 12),
            _fieldRow(
              _numberField(
                'Avg. F size (L) (mm)',
                _avgFSizeLController,
                hint: 'e.g. 8.5',
              ),
              _numberField(
                'Avg. F size (R) (mm)',
                _avgFSizeRController,
                hint: 'e.g. 8.2',
              ),
            ),
            const SizedBox(height: 12),
            _numberField(
              'Endometrium (mm)',
              _endometriumController,
              hint: 'e.g. 7.0',
            ),
            const SizedBox(height: 20),

            _sectionLabel('SYMPTOMS & LIFESTYLE'),
            const SizedBox(height: 12),
            _toggleRow(
              'Weight Gain',
              _weightGain,
              (v) => setState(() => _weightGain = v),
            ),
            _toggleRow(
              'Hair Growth',
              _hairGrowth,
              (v) => setState(() => _hairGrowth = v),
            ),
            _toggleRow(
              'Skin Darkening',
              _skinDarkening,
              (v) => setState(() => _skinDarkening = v),
            ),
            _toggleRow(
              'Hair Loss',
              _hairLoss,
              (v) => setState(() => _hairLoss = v),
            ),
            _toggleRow(
              'Pimples',
              _pimples,
              (v) => setState(() => _pimples = v),
            ),
            _toggleRow(
              'Fast Food',
              _fastFood,
              (v) => setState(() => _fastFood = v),
            ),
            _toggleRow(
              'Regular Exercise',
              _regularExercise,
              (v) => setState(() => _regularExercise = v),
            ),

            const SizedBox(height: 24),
            _submitButton(),

            if (_errorText != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorText!,
                style: AppTextStyles.sans(size: 12, color: AppColors.periodRed),
              ),
            ],

            if (_result != null) ...[
              const SizedBox(height: 20),
              _resultCard(_result!),
              const SizedBox(height: 16),
              const PcosAfterResultCard(),
            ],

            const SizedBox(height: 24),
            DoctorVisitNotesCard(readData: _visitData),
          ],
        ),
      ),
    ];
  }

  PcosVisitData _visitData() {
    final symptoms = <String>[
      if (_weightGain) 'weight gain',
      if (_hairGrowth) 'excess hair growth',
      if (_skinDarkening) 'skin darkening',
      if (_hairLoss) 'hair loss',
      if (_pimples) 'pimples / acne',
    ];
    String? summary;
    if (_result != null) {
      final pct = (_result!.pcosProbability * 100)
          .clamp(0, 100)
          .toStringAsFixed(0);
      final band = PcosBand.of(_result!.pcosProbability).label;
      summary = '$band (estimated likelihood $pct%)';
    }
    return PcosVisitData(
      age: int.tryParse(_ageController.text.trim()),
      weightKg: double.tryParse(_weightController.text.trim()),
      heightCm: double.tryParse(_heightController.text.trim()),
      cycleRegularity: _cycleRegularity,
      cycleLengthDays: _profileCycleLengthDays,
      symptoms: symptoms,
      fastFood: _fastFood,
      regularExercise: _regularExercise,
      screeningSummary: summary,
    );
  }

  Widget _detectionHeroCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.ovulationTeal.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: const Center(
              child: Text('🧪', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(height: 14),
          Text('PCOS Detection', style: AppTextStyles.serif(size: 19)),
          const SizedBox(height: 8),
          Text(
            'Enter your medical details below for an AI-powered risk assessment, using a model trained on real clinical data.',
            textAlign: TextAlign.center,
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _fieldRow(Widget left, Widget right) {
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTextStyles.sans(
            size: 11,
            weight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTextStyles.sans(size: 13, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: tr(hint),
            hintStyle: AppTextStyles.sans(
              size: 13,
              color: AppColors.textSecondary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.ovulationTeal),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return tr('Required');
            final parsed = double.tryParse(value.trim());
            if (parsed == null || !parsed.isFinite) return tr('Enter a number');
            final range = _rangeFor(controller);
            if (range != null && (parsed < range[0] || parsed > range[1])) {
              return tr(
                'Must be between ${range[0].toInt()} and ${range[1].toInt()}',
              );
            }
            return null;
          },
        ),
      ],
    );
  }

  /// Allowed ranges -- must match PCOS_NUMERIC_RANGES in the backend's
  /// main.py, otherwise the server rejects the request with a 422.
  List<double>? _rangeFor(TextEditingController c) {
    if (identical(c, _ageController)) return [10, 100];
    if (identical(c, _weightController)) return [20, 350];
    if (identical(c, _heightController)) return [100, 250];
    if (identical(c, _periodLengthController)) return [0, 15];
    if (identical(c, _prlController)) return [0, 1000];
    if (identical(c, _vitD3Controller)) return [0, 200];
    if (identical(c, _prgController)) return [0, 1000];
    if (identical(c, _rbsController)) return [0, 1000];
    if (identical(c, _bpSystolicController)) return [50, 250];
    if (identical(c, _bpDiastolicController)) return [30, 150];
    if (identical(c, _follicleLController)) return [0, 100];
    if (identical(c, _follicleRController)) return [0, 100];
    if (identical(c, _avgFSizeLController)) return [0, 50];
    if (identical(c, _avgFSizeRController)) return [0, 50];
    if (identical(c, _endometriumController)) return [0, 50];
    return null;
  }

  Widget _cycleRegularityToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CYCLE REGULARITY',
          style: AppTextStyles.sans(
            size: 11,
            weight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: _regularityOption('Regular')),
            const SizedBox(width: 10),
            Expanded(child: _regularityOption('Irregular')),
          ],
        ),
      ],
    );
  }

  Widget _regularityOption(String value) {
    final isActive = _cycleRegularity == value;
    return GestureDetector(
      onTap: () => setState(() => _cycleRegularity = value),
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.ovulationTeal.withValues(alpha: 0.18)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? AppColors.ovulationTeal.withValues(alpha: 0.6)
                : AppColors.cardBorder,
          ),
        ),
        child: Text(
          value,
          style: AppTextStyles.sans(
            size: 12,
            weight: FontWeight.w600,
            color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _toggleRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.cardBorder),
        ),
        // One item for screen readers: the switch and what it is for.
        child: MergeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textPrimary,
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }

  Widget _submitButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _onRunDetectionPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ovulationTeal,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Run PCOS Detection',
                style: AppTextStyles.sans(
                  size: 14,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _resultCard(PcosResult result) {
    final pct = (result.pcosProbability * 100).clamp(0, 100);
    final band = PcosBand.of(result.pcosProbability);
    final isHigher = band == PcosBand.higher;
    final isUncertain = band == PcosBand.uncertain;
    final color = isHigher
        ? AppColors.periodRed
        : isUncertain
        ? AppColors.moodYellow
        : AppColors.ovulationTeal;
    final bandBody = isHigher
        ? 'Several of your answers are associated with PCOS. This is not a diagnosis. Arrange a clinical review to confirm the pattern and rule out other conditions.'
        : isUncertain
        ? 'Some of your answers are consistent with PCOS, but the result is not conclusive. A clinician can check the Rotterdam criteria, hormone tests, and an ultrasound.'
        : 'Your answers do not strongly suggest PCOS, but symptoms can overlap with other conditions. Keep tracking and see a clinician if symptoms persist or worsen.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  band.label,
                  style: AppTextStyles.sans(
                    size: 15,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: AppTextStyles.sans(
                    size: 13,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Estimated PCOS likelihood: ${pct.toStringAsFixed(1)}%',
            style: AppTextStyles.sans(
              size: 12,
              weight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            bandBody,
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.45),
          ),
          const SizedBox(height: 14),
          Divider(color: AppColors.cardBorder, height: 1),
          const SizedBox(height: 14),
          Text(
            'WHAT THIS ESTIMATE USES',
            style: AppTextStyles.sans(
              size: 10.5,
              weight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          _resultBullet(
            'Your age, BMI, cycle regularity, prolactin, vitamin D, progesterone, fasting glucose, and blood pressure.',
          ),
          _resultBullet(
            'Ovarian follicle counts and sizes, endometrial thickness, and your skin, hair, and lifestyle answers.',
          ),
          const SizedBox(height: 8),
          Text(
            'WHAT CAN AFFECT ACCURACY',
            style: AppTextStyles.sans(
              size: 10.5,
              weight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          _resultBullet(
            'Missing, estimated, or differently measured lab and ultrasound results.',
          ),
          _resultBullet(
            'Age and population differences, and conditions that can look like PCOS (thyroid disease, high prolactin, congenital adrenal hyperplasia).',
          ),
          const SizedBox(height: 8),
          Text(
            'NEXT STEPS',
            style: AppTextStyles.sans(
              size: 10.5,
              weight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          _resultBullet(
            'Book an appointment and bring this result. Ask whether you meet the Rotterdam criteria and which tests you need.',
          ),
          _resultBullet(
            'Discuss cycle regulation, metabolic screening, fertility goals, and mental health support.',
          ),
          _resultBullet(
            'Do not start or stop medication based on this result alone.',
          ),
          const SizedBox(height: 8),
          Text(
            'This is a screening aid, not a diagnosis. Only a qualified clinician can diagnose PCOS after reviewing your history, examination, and tests.',
            style: AppTextStyles.sans(
              size: 11,
              color: AppColors.textSecondary,
            ).copyWith(fontStyle: FontStyle.italic, height: 1.4),
          ),
          const SizedBox(height: 8),
          Text(
            'Model: ${result.modelUsed}'
            '${result.modelAccuracy == null ? '' : ' · development accuracy ${(result.modelAccuracy! * 100).toStringAsFixed(1)}%'}',
            style: AppTextStyles.sans(size: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _resultBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.sans(
                size: 11.5,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  /// Called when the user taps "Run PCOS Detection". Validates the form,
  /// then runs the prediction using the app's single deployed model.
  Future<void> _onRunDetectionPressed() async {
    setState(() {
      _errorText = null;
      _result = null;
    });

    if (!_formKey.currentState!.validate()) {
      // The button is far below the first fields, so their red messages
      // can be off screen: go back up to them and say what is missing.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please fill in the fields marked in red first.'),
          ),
        );
      Scrollable.ensureVisible(
        _formKey.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
      return;
    }

    await _runDetection();
  }

  Future<void> _runDetection() async {
    setState(() => _isLoading = true);

    PcosResult result;
    try {
      result = await PcosApiService.predict(
        ageYrs: double.parse(_ageController.text.trim()),
        weightKg: double.parse(_weightController.text.trim()),
        heightCm: double.parse(_heightController.text.trim()),
        cycleRegularity: _cycleRegularity,
        cycleLengthDays: double.parse(_periodLengthController.text.trim()),
        prl: double.parse(_prlController.text.trim()),
        vitD3: double.parse(_vitD3Controller.text.trim()),
        prg: double.parse(_prgController.text.trim()),
        rbs: double.parse(_rbsController.text.trim()),
        bpSystolic: double.parse(_bpSystolicController.text.trim()),
        bpDiastolic: double.parse(_bpDiastolicController.text.trim()),
        follicleNoL: double.parse(_follicleLController.text.trim()),
        follicleNoR: double.parse(_follicleRController.text.trim()),
        avgFSizeL: double.parse(_avgFSizeLController.text.trim()),
        avgFSizeR: double.parse(_avgFSizeRController.text.trim()),
        endometrium: double.parse(_endometriumController.text.trim()),
        weightGain: _weightGain ? 'Yes' : 'No',
        hairGrowth: _hairGrowth ? 'Yes' : 'No',
        skinDarkening: _skinDarkening ? 'Yes' : 'No',
        hairLoss: _hairLoss ? 'Yes' : 'No',
        pimples: _pimples ? 'Yes' : 'No',
        fastFood: _fastFood ? 'Yes' : 'No',
        regularExercise: _regularExercise ? 'Yes' : 'No',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = ApiError.friendly(
          e,
          orElse: 'Could not get a prediction. Please try again.',
        );
      });
      return;
    }

    // The prediction succeeded. Show it immediately -- the diary write
    // below must not delay the answer the user is waiting for.
    if (!mounted) {
      // Navigated away while waiting: still record the check so the
      // diary keeps the history, but never touch widget state.
      try {
        await _saveCheckToDiary(result);
      } catch (_) {}
      return;
    }
    setState(() {
      _isLoading = false;
      _result = result;
    });

    // Then persist in ONE awaited, atomic write: the PCOS check appended
    // to the diary history AND the form inputs saved back to the
    // profile. This used to be two separate fire-and-forget queue
    // entries (appendPcosResult + updateProfile) -- two uploads, and
    // failures neither of them ever surfaced.
    try {
      await _saveCheckToDiary(result);
    } catch (e) {
      if (!mounted) return;
      // The prediction is on screen; losing only the diary record is a
      // smaller problem, but the user should know it happened.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiError.friendly(
              e,
              orElse:
                  'The check ran, but it could not be saved to your '
                  'diary. Please try again shortly.',
            ),
          ),
        ),
      );
    }
  }

  /// One atomic profile write: appends this check to the PCOS history
  /// and saves the form inputs back into Demographics,
  /// ReproductiveHistory and Lifestyle.
  Future<void> _saveCheckToDiary(PcosResult result) async {
    await HealthProfileService().updateProfile((p) {
      final updatedHistory = List<PcosCheckResult>.from(p.pcosHistory)
        ..add(
          PcosCheckResult(
            date: DateTime.now(),
            prediction: result.prediction,
            pcosProbability: result.pcosProbability,
            modelUsed: result.modelUsed,
          ),
        );

      final age = int.tryParse(_ageController.text.trim());
      final weight = double.tryParse(_weightController.text.trim());
      final height = double.tryParse(_heightController.text.trim());

      return p.copyWith(
        pcosHistory: updatedHistory,
        demographics: p.demographics.copyWith(
          ageYrs: age,
          weightKg: weight,
          heightCm: height,
        ),
        reproductiveHistory: p.reproductiveHistory.copyWith(
          cycleRegularity: _cycleRegularity,
        ),
        lifestyle: p.lifestyle.copyWith(
          regularExercise: _regularExercise,
          fastFoodFrequent: _fastFood,
        ),
      );
    });
  }

  /// Keys on the guide's section labels, so the intro rows can jump to
  /// them.
  final Map<String, GlobalKey> _sectionKeys = {};

  /// Opens the Information tab and scrolls to [section].
  void _jumpTo(String section) {
    setState(() => _activeTab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _sectionKeys[section]?.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Widget _sectionLabel(String text) {
    return Text(
      key: _sectionKeys.putIfAbsent(text, GlobalKey.new),
      text,
      style: AppTextStyles.sans(
        size: 11,
        weight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }

  /// "Common Symptoms" rows from the design. Each opens a short sheet
  /// with what the symptom means in PCOS, then points to the full guide.
  static const _commonSymptoms = <(IconData, String, String)>[
    (
      Icons.event_busy_outlined,
      'Irregular periods',
      'Infrequent, irregular, or prolonged periods. Some people have fewer '
          'than 8 cycles per year.',
    ),
    (
      Icons.face_retouching_natural_outlined,
      'Hormonal acne',
      'Higher androgen levels can cause persistent acne, often along the '
          'jawline, chin and upper neck.',
    ),
    (
      Icons.auto_fix_high_outlined,
      'Excess hair growth',
      'Elevated androgens can cause excess facial or body hair '
          '(hirsutism), and sometimes thinning hair on the scalp.',
    ),
    (
      Icons.monitor_weight_outlined,
      'Weight changes',
      'Weight gain, difficulty losing weight, fatigue and sugar cravings, '
          'often linked to insulin resistance.',
    ),
  ];

  Widget _buildCommonSymptoms(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Common Symptoms'),
        const SizedBox(height: 12),
        for (final (icon, label, body) in _commonSymptoms)
          ChevronRow(
            icon: icon,
            label: label,
            onTap: () => _showSymptomSheet(context, label, body),
          ),
      ],
    );
  }

  void _showSymptomSheet(BuildContext context, String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.serif(size: 22)),
              const SizedBox(height: 10),
              Text(
                body,
                style: AppTextStyles.sans(
                  size: 14,
                  color: AppColors.textSecondary,
                ).copyWith(height: 1.55),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SoftPillButton(
                  label: 'Read the full guide',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    setState(() => _activeTab = 0);
                    _scrollToTabs();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToTabs() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _tabsKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }
}

/// Accordion-style card used for every PCOS info section. Supports plain
/// paragraphs, bold-lead bullet lines, numbered criteria lines, and an
/// optional row of tag chips at the bottom.
class PcosCard extends StatefulWidget {
  final String emoji;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final List<PcosLine> lines;
  final List<PcosTag>? tags;
  final bool initiallyExpanded;

  const PcosCard({
    super.key,
    required this.emoji,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.lines,
    this.tags,
    this.initiallyExpanded = false,
  });

  @override
  State<PcosCard> createState() => _PcosCardState();
}

class _PcosCardState extends State<PcosCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.badgeColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        widget.emoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: AppTextStyles.sans(
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: AppTextStyles.sans(
                            size: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in widget.lines) _buildLine(line),
                  if (widget.tags != null && widget.tags!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.tags!.map((t) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: t.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: t.color.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            t.label,
                            style: AppTextStyles.sans(
                              size: 11,
                              weight: FontWeight.w600,
                              color: t.color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(PcosLine line) {
    final baseStyle = AppTextStyles.sans(
      size: 12,
      color: AppColors.textSecondary,
    ).copyWith(height: 1.5);
    final boldStyle = baseStyle.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    );

    final spans = <TextSpan>[];
    if (line.number != null) {
      spans.add(TextSpan(text: '${line.number}. ', style: boldStyle));
    }
    if (line.boldLead != null) {
      spans.add(TextSpan(text: tr(line.boldLead!), style: boldStyle));
      spans.add(
        TextSpan(
          text: line.number != null
              ? ' — ${tr(line.text)}'
              : ': ${tr(line.text)}',
          style: baseStyle,
        ),
      );
    } else {
      spans.add(TextSpan(text: tr(line.text), style: baseStyle));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RichText(text: TextSpan(children: spans)),
    );
  }
}
