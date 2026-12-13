import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../services/premium_service.dart';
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

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String _plan = 'yearly';
  bool _busy = false;
  final _premium = PremiumService.instance;

  @override
  void initState() {
    super.initState();
    _premium.addListener(_changed);
    _premium.refresh();
  }

  @override
  void dispose() {
    _premium.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _subscribe() async {
    if (widget.gift) {
      _snack("Gifting is coming soon. We'll let you know when it's ready.");
      return;
    }
    setState(() => _busy = true);
    final outcome = await _premium.buy(_plan);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case PurchaseOutcome.purchased:
        _celebrate();
      case PurchaseOutcome.cancelled:
        break;
      case PurchaseOutcome.failed:
        _snack("The payment didn't go through. Nothing was charged.");
      case PurchaseOutcome.notLive:
        await _offerDemo();
    }
  }

  void _celebrate() {
    Haptics.medium();
    showConfetti(context, count: 40);
    _snack('Premium is on. Enjoy!');
  }

  /// Payments aren't live: explain, and offer the labelled test switch.
  Future<void> _offerDemo() async {
    final demo = _premium.demoAvailable;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Payments are coming soon',
          style: AppTextStyles.sans(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          demo
              ? "Real payments aren't set up yet, so nothing can be charged. "
                    'You can try Premium in demo mode instead. It is for '
                    'testing only and is free.'
              : "Real payments aren't set up yet, so nothing can be charged.",
          style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Close'),
          ),
          if (demo)
            TextButton(
              key: const ValueKey('premium-try-demo'),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Try demo Premium'),
            ),
        ],
      ),
    );
    if (yes == true) await _setDemo(true);
  }

  Future<void> _setDemo(bool on) async {
    setState(() => _busy = true);
    final ok = await _premium.setDemo(on, plan: _plan);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      _snack("Couldn't reach the server. Please try again.");
    } else if (on) {
      _celebrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _premium.isPremium && !widget.gift;
    final features = <(IconData, String, String)>[
      (
        Icons.auto_awesome,
        "Saheli's weekly insights",
        'A warm weekly write-up of your patterns, with tips and a nudge '
            'when something is worth a check-up.',
      ),
      (
        Icons.picture_as_pdf_rounded,
        'Doctor report PDF',
        'A clear report of your cycles, symptoms and contraception to '
            'share with your doctor.',
      ),
      (
        Icons.spa_rounded,
        'Unlimited chats with Saheli',
        'Free accounts get {n} chats a day. Premium has no limit.',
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (active) _activeCard(),
                      Text(
                        active ? 'Unlocked for you' : 'What you get',
                        style: AppTextStyles.serif(size: 20),
                      ),
                      const SizedBox(height: 12),
                      for (final f in features)
                        _feature(
                          f.$1,
                          f.$2,
                          tr(f.$3, {'n': _premium.freeChatPerDay}),
                          unlocked: active,
                        ),
                      _freeNote(),
                      if (!active) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Choose a plan',
                          style: AppTextStyles.serif(size: 20),
                        ),
                        const SizedBox(height: 12),
                        for (final p in kPremiumPlans) _planCard(p),
                        const SizedBox(height: 14),
                        GlowButton(
                          key: const ValueKey('premium-subscribe'),
                          label: widget.gift
                              ? 'Gift Premium: coming soon'
                              : 'Get Premium',
                          icon: Icons.arrow_forward_rounded,
                          busy: _busy,
                          onPressed: _subscribe,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Payments aren't live yet, so nothing is charged. "
                          'Prices are a preview and may change.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.sans(
                            size: 12,
                            color: AppColors.textSecondary,
                          ).copyWith(height: 1.45),
                        ),
                      ],
                      if (_premium.demoAvailable && !widget.gift) _demoSwitch(),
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

  Widget _activeCard() {
    final demo = _premium.isDemo;
    return Container(
      key: const ValueKey('premium-active'),
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blushPink,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.highlight),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.workspace_premium_rounded,
            color: AppColors.highlight,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You have Premium',
                  style: AppTextStyles.sans(
                    size: 15,
                    weight: FontWeight.w700,
                    color: AppColors.plum,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  demo
                      ? 'Demo mode: for testing only, nothing was charged.'
                      : 'Thank you for supporting Wellness Saheli.',
                  style: AppTextStyles.sans(
                    size: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _freeNote() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.favorite_rounded, color: AppColors.dustyRose),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(
                'Always free: period and cycle tracking, predictions, your '
                'diary, PCOS and endometriosis checks, the protection guide, '
                'reminders, app lock, and {n} chats with Saheli a day.',
                {'n': _premium.freeChatPerDay},
              ),
              style: AppTextStyles.sans(
                size: 12.5,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  /// The clearly labelled test switch (only where the server allows it).
  Widget _demoSwitch() {
    return Container(
      key: const ValueKey('premium-demo'),
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo Premium (testing only)',
                  style: AppTextStyles.sans(
                    size: 13.5,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Turns Premium on or off without paying, to try the '
                  'locked features. Not available once payments are live.',
                  style: AppTextStyles.sans(
                    size: 11.5,
                    color: AppColors.textSecondary,
                  ).copyWith(height: 1.35),
                ),
              ],
            ),
          ),
          Switch(
            value: _premium.isPremium && _premium.isDemo,
            onChanged: _busy ? null : _setDemo,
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

  Widget _feature(
    IconData icon,
    String title,
    String body, {
    bool unlocked = false,
  }) {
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
          const SizedBox(width: 8),
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.lock_rounded,
            size: 18,
            color: unlocked ? AppColors.ovulationTeal : AppColors.highlight,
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
        onTap: _busy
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
