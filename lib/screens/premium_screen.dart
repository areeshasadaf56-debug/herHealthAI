import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/mascot/kali_mascot.dart';
import '../widgets/micro_interactions.dart';

/// A Premium plan the picker offers. Prices are a preview only: no
/// payment is taken anywhere in the app yet.
class PremiumPlan {
  const PremiumPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.per,
    this.note,
  });

  final String id;
  final String name;
  final String price;
  final String per;
  final String? note;
}

const kPremiumPlans = [
  PremiumPlan(id: 'monthly', name: 'Monthly', price: 'Rs 499', per: '/ month'),
  PremiumPlan(
    id: 'yearly',
    name: 'Yearly',
    price: 'Rs 3,999',
    per: '/ year',
    note: 'Save 33%',
  ),
];

/// Wellness Saheli Premium: what it adds and a plan picker.
///
/// Payments are not live: the button puts her on the waitlist (saved on
/// the phone) and says so plainly. With [gift] the page is framed as
/// gifting Premium to a friend.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key, this.gift = false});

  final bool gift;

  static const waitlistKey = 'premium_waitlist';

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String _plan = 'yearly';
  bool _onWaitlist = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final saved = p.getString(PremiumScreen.waitlistKey);
      if (mounted && saved != null) {
        setState(() {
          _onWaitlist = true;
          _plan = saved;
        });
      }
    });
  }

  Future<void> _joinWaitlist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PremiumScreen.waitlistKey, _plan);
    if (!mounted) return;
    setState(() => _onWaitlist = true);
    Haptics.medium();
    showConfetti(context, count: 30);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.gift
              ? "Gifting is coming soon. We'll let you know when it's ready."
              : "You're on the list! We'll let you know when Premium launches.",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final features = <(IconData, String, String)>[
      (
        Icons.insights_rounded,
        'Deeper cycle insights',
        'Trends across months for your cycle length, mood and symptoms.',
      ),
      (
        Icons.picture_as_pdf_rounded,
        'Detailed doctor reports',
        'Longer history and charts in the PDF you take to appointments.',
      ),
      (
        Icons.spa_rounded,
        'More time with Saheli',
        'Longer chats and personalised weekly check-ins.',
      ),
      (
        Icons.health_and_safety_rounded,
        'PCOS and endometriosis tracking',
        'Follow your symptoms over time and see what helps.',
      ),
      (
        Icons.lock_rounded,
        'Always private',
        'No ads, and your data is never sold. That never changes.',
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _hero(context)),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'What you get',
                        style: AppTextStyles.serif(size: 20),
                      ),
                      const SizedBox(height: 12),
                      for (final f in features) _feature(f.$1, f.$2, f.$3),
                      const SizedBox(height: 18),
                      Text(
                        'Choose a plan',
                        style: AppTextStyles.serif(size: 20),
                      ),
                      const SizedBox(height: 12),
                      for (final p in kPremiumPlans) _planCard(p),
                      const SizedBox(height: 14),
                      GlowButton(
                        label: _onWaitlist
                            ? "You're on the waitlist"
                            : widget.gift
                            ? 'Gift Premium: coming soon'
                            : 'Join the waitlist',
                        icon: _onWaitlist
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        onPressed: _onWaitlist ? null : _joinWaitlist,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Payments aren't live yet, so nothing is charged. "
                        'Prices are a preview and may change. Everything '
                        'you use today stays free.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.sans(
                          size: 12,
                          color: AppColors.textSecondary,
                        ).copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(8, top + 4, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B1D42), AppColors.plum, Color(0xFF9C5F8F)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            tooltip: tr('Back'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            iconSize: 18,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.highlight),
                        ),
                        child: Text(
                          'PREMIUM PREVIEW',
                          style: AppTextStyles.sans(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: const Color(0xFFF4E2BE),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.gift
                            ? 'Gift Premium'
                            : 'Wellness Saheli Premium',
                        style: AppTextStyles.serif(
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.gift
                            ? 'Give a friend, sister or daughter a clearer '
                                  'picture of her body.'
                            : "Build a better picture of what's happening "
                                  'inside your body.',
                        style: AppTextStyles.sans(
                          size: 13.5,
                          color: Colors.white.withValues(alpha: 0.85),
                        ).copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const KaliMascot(size: 96, mood: KaliMood.cheer),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _feature(IconData icon, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.blushPink,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.plum, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.sans(
                    size: 14.5,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: AppTextStyles.sans(
                    size: 12.5,
                    color: AppColors.textSecondary,
                  ).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _planCard(PremiumPlan p) {
    final selected = _plan == p.id;
    return Semantics(
      selected: selected,
      button: true,
      label: tr(p.name),
      child: GlowPressable(
        onTap: _onWaitlist
            ? null
            : () {
                Haptics.light();
                setState(() => _plan = p.id);
              },
        child: AnimatedContainer(
          key: ValueKey('plan-${p.id}'),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.blushPink : AppColors.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.plum : AppColors.cardBorder,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected ? AppShadows.soft : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.plum : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.plum : AppColors.textSecondary,
                    width: 2,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      p.name,
                      style: AppTextStyles.sans(
                        size: 15,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (p.note != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.highlight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          p.note!,
                          style: AppTextStyles.sans(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: tr(p.price),
                      style: AppTextStyles.sans(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.plum,
                      ),
                    ),
                    TextSpan(
                      text: ' ${tr(p.per)}',
                      style: AppTextStyles.sans(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
