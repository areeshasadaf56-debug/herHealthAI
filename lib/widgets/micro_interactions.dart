import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';

/// Small, playful micro-interactions used across the app.
///
/// Every widget here reacts on the first frame of a touch (Doherty
/// threshold: under 0.4 s feels instant) and most add a light haptic,
/// so taps feel physical instead of flat.
///
///   - [PopLikeButton]: heart that pops, buzzes and throws sparkles.
///   - [CopyFlipButton]: "Copy" flips to "Copied" and back.
///   - [BouncySwitch]: a switch whose thumb overshoots and settles.
///   - [ProgressCheckButton]: tap, it spins, then shows a check.
///   - [ShakeOnError]: shakes its child sideways (wrong PIN / code).
///   - [ExplainedButton]: a grey button that says what is missing.
///   - [HoldToConfirmButton]: fills under your thumb while you hold.
///   - [SlideToConfirm]: slide the knob to the end to confirm.
///   - [SpeedDialFab]: a plus that opens up three shortcuts.
///   - [pushGrow]: a card that grows into the next screen.
///   - [GlassStarButton]: a liquid-glass star toggle.
///   - [showConfetti]: a short burst of petals for happy moments.
///   - [GlowButton]: the one main button of a screen (Von Restorff).

// ---------------------------------------------------------------------
// Haptics
// ---------------------------------------------------------------------

/// Haptics that never throw (web and desktop simply ignore them).
class Haptics {
  Haptics._();

  static void light() => _safe(HapticFeedback.lightImpact);
  static void medium() => _safe(HapticFeedback.mediumImpact);
  static void heavy() => _safe(HapticFeedback.heavyImpact);
  static void tick() => _safe(HapticFeedback.selectionClick);

  /// Two quick pulses, the "buzz" of a like.
  static void buzz() {
    medium();
    Future<void>.delayed(const Duration(milliseconds: 90), light);
  }

  /// A short "nope" pattern for wrong input.
  static void error() {
    heavy();
    Future<void>.delayed(const Duration(milliseconds: 120), medium);
  }

  static void _safe(Future<void> Function() f) {
    try {
      f();
    } catch (_) {}
  }
}

// ---------------------------------------------------------------------
// 1. Like button that pops and buzzes
// ---------------------------------------------------------------------

class PopLikeButton extends StatefulWidget {
  const PopLikeButton({
    super.key,
    required this.liked,
    required this.onChanged,
    this.size = 20,
    this.label,
    this.color = AppColors.periodRed,
  });

  final bool liked;
  final ValueChanged<bool> onChanged;
  final double size;

  /// Optional text shown next to the heart (e.g. "Helpful").
  final String? label;
  final Color color;

  @override
  State<PopLikeButton> createState() => _PopLikeButtonState();
}

class _PopLikeButtonState extends State<PopLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    final next = !widget.liked;
    if (next) {
      Haptics.buzz();
      _c.forward(from: 0);
    } else {
      Haptics.tick();
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    return Semantics(
      button: true,
      toggled: widget.liked,
      label: tr(label ?? 'Like'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: widget.size + 16,
                height: widget.size + 16,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final t = _c.value;
                    // Squash to 0.7, overshoot to 1.35, settle on 1.
                    final scale = _c.isAnimating
                        ? TweenSequence<double>([
                            TweenSequenceItem(
                              tween: Tween(begin: 1, end: 0.7),
                              weight: 15,
                            ),
                            TweenSequenceItem(
                              tween: Tween(begin: 0.7, end: 1.35),
                              weight: 35,
                            ),
                            TweenSequenceItem(
                              tween: Tween(begin: 1.35, end: 1),
                              weight: 50,
                            ),
                          ]).transform(t)
                        : 1.0;
                    return CustomPaint(
                      painter: _SparklePainter(
                        progress: _c.isAnimating ? t : 0,
                        color: widget.color,
                      ),
                      child: Center(
                        child: Transform.scale(
                          scale: scale,
                          child: Icon(
                            widget.liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: widget.size,
                            color: widget.liked
                                ? widget.color
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (label != null)
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: AppTextStyles.sans(
                    size: 12,
                    weight: FontWeight.w600,
                    color: widget.liked
                        ? widget.color
                        : AppColors.textSecondary,
                  ),
                  child: Text(label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Little dots that fly out of the heart, like a tiny firework.
class _SparklePainter extends CustomPainter {
  _SparklePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.1 || progress >= 1) return;
    final t = ((progress - 0.1) / 0.9).clamp(0.0, 1.0);
    final center = size.center(Offset.zero);
    final radius = size.width * (0.25 + 0.35 * Curves.easeOut.transform(t));
    final paint = Paint()..color = color.withValues(alpha: 1 - t);
    final gold = Paint()..color = AppColors.gold.withValues(alpha: 1 - t);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final p = center + Offset(math.cos(a), math.sin(a)) * radius;
      canvas.drawCircle(p, 2.2 * (1 - t) + 0.6, i.isEven ? paint : gold);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) =>
      old.progress != progress || old.color != color;
}

// ---------------------------------------------------------------------
// 2. Copy that flips to "Copied" then back
// ---------------------------------------------------------------------

class CopyFlipButton extends StatefulWidget {
  const CopyFlipButton({
    super.key,
    required this.text,
    this.color = AppColors.textSecondary,
  });

  /// The text placed on the clipboard.
  final String text;
  final Color color;

  @override
  State<CopyFlipButton> createState() => _CopyFlipButtonState();
}

class _CopyFlipButtonState extends State<CopyFlipButton> {
  bool _copied = false;
  int _token = 0;

  Future<void> _copy() async {
    Haptics.light();
    final token = ++_token;
    setState(() => _copied = true);
    try {
      await Clipboard.setData(ClipboardData(text: widget.text));
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (mounted && token == _token) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final color = _copied ? AppColors.ovulationTeal : widget.color;
    return Semantics(
      button: true,
      label: tr(_copied ? 'Copied' : 'Copy'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _copy,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, anim) {
              // A card-flip around the horizontal axis.
              final rotate = Tween(begin: math.pi / 2, end: 0.0).animate(
                CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              );
              return AnimatedBuilder(
                animation: rotate,
                child: child,
                builder: (context, child) => Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..rotateX(rotate.value),
                  child: Opacity(opacity: anim.value, child: child),
                ),
              );
            },
            child: Row(
              key: ValueKey(_copied),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 15,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  _copied ? 'Copied' : 'Copy',
                  style: AppTextStyles.sans(
                    size: 12,
                    weight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 3. Switch that bounces when it lands
// ---------------------------------------------------------------------

class BouncySwitch extends StatefulWidget {
  const BouncySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.primary,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color activeColor;

  @override
  State<BouncySwitch> createState() => _BouncySwitchState();
}

class _BouncySwitchState extends State<BouncySwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: widget.value ? 1 : 0,
  );

  @override
  void didUpdateWidget(BouncySwitch old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _c.animateTo(widget.value ? 1 : 0, curve: Curves.elasticOut);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    final cb = widget.onChanged;
    if (cb == null) return;
    Haptics.tick();
    cb(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    const w = 50.0, h = 30.0, thumb = 24.0;
    final enabled = widget.onChanged != null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      child: GestureDetector(
        onTap: _toggle,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final v = _c.value; // may overshoot past 0..1 (elastic)
                final clamped = v.clamp(0.0, 1.0);
                final track = Color.lerp(
                  AppColors.cardBorder,
                  widget.activeColor,
                  clamped,
                )!;
                // Stretch the thumb while it travels, round on landing.
                final travel = (1 - (2 * clamped - 1).abs());
                final stretch = 1 + 0.28 * travel;
                final x = (w - thumb - 6) * (rtl ? 1 - v : v);
                return Container(
                  width: w,
                  height: h,
                  decoration: BoxDecoration(
                    color: track,
                    borderRadius: BorderRadius.circular(h),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        left: 3 + x,
                        top: 3,
                        child: Transform.scale(
                          scaleX: stretch,
                          scaleY: 2 - stretch,
                          child: Container(
                            width: thumb,
                            height: thumb,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 4. Tap, it spins, then checks
// ---------------------------------------------------------------------

enum _PcState { idle, busy, done }

/// A main action button that morphs into a spinner while [onPressed]
/// runs, then into a check when it returns true. Returning false (or
/// throwing) springs it back to the label.
class ProgressCheckButton extends StatefulWidget {
  const ProgressCheckButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.onDone,
    this.celebrate = false,
    this.height = 52,
  });

  final String label;
  final IconData? icon;
  final Future<bool> Function()? onPressed;

  /// Called after the check has been shown for a moment.
  final VoidCallback? onDone;

  /// Throw a little confetti when it succeeds (peak-end rule).
  final bool celebrate;
  final double height;

  @override
  State<ProgressCheckButton> createState() => _ProgressCheckButtonState();
}

class _ProgressCheckButtonState extends State<ProgressCheckButton> {
  _PcState _state = _PcState.idle;

  Future<void> _run() async {
    final cb = widget.onPressed;
    if (cb == null || _state != _PcState.idle) return;
    Haptics.light();
    setState(() => _state = _PcState.busy);
    bool ok;
    try {
      ok = await cb();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      Haptics.error();
      setState(() => _state = _PcState.idle);
      return;
    }
    Haptics.medium();
    setState(() => _state = _PcState.done);
    if (widget.celebrate) showConfetti(context);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    widget.onDone?.call();
    if (mounted) setState(() => _state = _PcState.idle);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final enabled = widget.onPressed != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 260.0;
        final width = _state == _PcState.idle ? full : h;
        final color = _state == _PcState.done
            ? AppColors.ovulationTeal
            : AppColors.primary;
        return Center(
          child: Semantics(
            button: true,
            enabled: enabled,
            label: tr(widget.label),
            child: GlowPressable(
              onTap: enabled ? _run : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                width: width,
                height: h,
                decoration: BoxDecoration(
                  gradient: _state == _PcState.idle
                      ? AppGradients.mainButton
                      : null,
                  color: _state == _PcState.idle ? null : color,
                  borderRadius: BorderRadius.circular(h / 2),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: switch (_state) {
                      _PcState.busy => const SizedBox(
                        key: ValueKey('busy'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      ),
                      _PcState.done => const Icon(
                        Icons.check_rounded,
                        key: ValueKey('done'),
                        color: Colors.white,
                        size: 28,
                      ),
                      _PcState.idle => Row(
                        key: const ValueKey('idle'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon, color: Colors.white, size: 19),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sans(
                                size: 15,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Shared gradients for the "one main button" look.
class AppGradients {
  AppGradients._();

  static const LinearGradient mainButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.dustyRose, AppColors.plum],
  );
}

/// Scales down on touch-down (instant feedback), springs back on release.
class GlowPressable extends StatefulWidget {
  const GlowPressable({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<GlowPressable> createState() => _GlowPressableState();
}

class _GlowPressableState extends State<GlowPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// The one main button of a screen: a big rose gradient pill with a soft
/// glow, so it is the thing that stands out (Von Restorff effect).
class GlowButton extends StatelessWidget {
  const GlowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: tr(label),
      child: GlowPressable(
        onTap: enabled
            ? () {
                Haptics.light();
                onPressed!();
              }
            : null,
        child: Container(
          height: 54,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppGradients.mainButton,
            borderRadius: BorderRadius.circular(27),
            boxShadow: [
              BoxShadow(
                color: AppColors.plum.withValues(alpha: 0.30),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: AppTextStyles.sans(
                          size: 15,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (icon != null) ...[
                        const SizedBox(width: 8),
                        Icon(icon, color: Colors.white, size: 19),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 5. The code box shakes when it's wrong
// ---------------------------------------------------------------------

class ShakeOnError extends StatefulWidget {
  const ShakeOnError({super.key, required this.child});

  final Widget child;

  @override
  State<ShakeOnError> createState() => ShakeOnErrorState();
}

class ShakeOnErrorState extends State<ShakeOnError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  /// Shake the child (and buzz).
  void shake() {
    Haptics.error();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        // Damped sine: big first swing, fading out.
        final dx = math.sin(t * math.pi * 6) * 14 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

// ---------------------------------------------------------------------
// 6. A gray button that tells you what's missing
// ---------------------------------------------------------------------

/// When [missing] is non-null the button is grey and its label *is* the
/// reason ("Add your email to continue"). Tapping it then gives a small
/// shake + buzz instead of doing nothing silently.
class ExplainedButton extends StatefulWidget {
  const ExplainedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.missing,
    this.busy = false,
    this.icon,
  });

  final String label;
  final String? missing;
  final VoidCallback onPressed;
  final bool busy;
  final IconData? icon;

  @override
  State<ExplainedButton> createState() => _ExplainedButtonState();
}

class _ExplainedButtonState extends State<ExplainedButton> {
  final _shake = GlobalKey<ShakeOnErrorState>();

  @override
  Widget build(BuildContext context) {
    final missing = widget.missing;
    final ready = missing == null;
    return ShakeOnError(
      key: _shake,
      child: Semantics(
        button: true,
        enabled: ready,
        label: tr(missing ?? widget.label),
        child: GlowPressable(
          onTap: widget.busy
              ? null
              : () {
                  if (ready) {
                    Haptics.light();
                    widget.onPressed();
                  } else {
                    _shake.currentState?.shake();
                  }
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            height: 54,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              gradient: ready ? AppGradients.mainButton : null,
              color: ready ? null : AppColors.cardBorder,
              borderRadius: BorderRadius.circular(27),
              boxShadow: ready
                  ? [
                      BoxShadow(
                        color: AppColors.plum.withValues(alpha: 0.30),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: widget.busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Row(
                        key: ValueKey(missing ?? widget.label),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ready
                                ? (widget.icon ?? Icons.arrow_forward_rounded)
                                : Icons.info_outline_rounded,
                            size: 18,
                            color: ready
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              missing ?? widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sans(
                                size: ready ? 15 : 13,
                                weight: FontWeight.w700,
                                color: ready
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 7. Hold to confirm; it fills underneath your thumb
// ---------------------------------------------------------------------

class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = AppColors.danger,
    this.duration = const Duration(milliseconds: 1200),
  });

  final String label;
  final VoidCallback onConfirmed;
  final Color color;
  final Duration duration;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  int _lastTick = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      // A soft tick every quarter while filling.
      final q = (_c.value * 4).floor();
      if (_c.status == AnimationStatus.forward && q > _lastTick) {
        Haptics.tick();
      }
      _lastTick = q;
    });
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        Haptics.heavy();
        widget.onConfirmed();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _start() {
    Haptics.light();
    _c.forward();
  }

  void _cancel() {
    if (_c.status != AnimationStatus.completed) {
      _c.animateBack(0, duration: const Duration(milliseconds: 250));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr(widget.label),
      onTap: widget.onConfirmed,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            return Transform.scale(
              scale: 1 - 0.03 * math.min(1, v * 4),
              child: Container(
                height: 50,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: widget.color),
                ),
                child: Stack(
                  children: [
                    FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: v,
                      heightFactor: 1,
                      child: ColoredBox(color: widget.color),
                    ),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 18,
                            color: v > 0.5 ? Colors.white : widget.color,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.label,
                            style: AppTextStyles.sans(
                              size: 14,
                              weight: FontWeight.w700,
                              color: v > 0.5 ? Colors.white : widget.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 8. Slide to confirm, so nobody does it by accident
// ---------------------------------------------------------------------

class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = AppColors.danger,
  });

  final String label;
  final VoidCallback onConfirmed;
  final Color color;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  double _pos = 0; // 0..1
  bool _done = false;
  late final AnimationController _back;

  @override
  void initState() {
    super.initState();
    _back = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() => setState(() => _pos = _from * (1 - _back.value)));
  }

  double _from = 0;

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const h = 56.0, knob = 48.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: tr(widget.label),
      onTap: widget.onConfirmed,
      child: LayoutBuilder(
        builder: (context, c) {
          final travel = c.maxWidth - knob - 8;
          return Container(
            height: h,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(h / 2),
              border: Border.all(color: widget.color.withValues(alpha: 0.5)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Filled trail behind the knob.
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: knob + 8 + travel * _pos,
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(h / 2),
                    ),
                  ),
                ),
                Opacity(
                  opacity: (1 - _pos * 1.6).clamp(0.0, 1.0),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: knob),
                    child: Text(
                      widget.label,
                      style: AppTextStyles.sans(
                        size: 14,
                        weight: FontWeight.w700,
                        color: widget.color,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 4 + travel * _pos,
                  top: 4,
                  child: GestureDetector(
                    onHorizontalDragStart: (_) => Haptics.light(),
                    onHorizontalDragUpdate: (d) {
                      if (_done) return;
                      final dx = rtl ? -d.delta.dx : d.delta.dx;
                      setState(
                        () => _pos = (_pos + dx / travel).clamp(0.0, 1.0),
                      );
                    },
                    onHorizontalDragEnd: (_) {
                      if (_done) return;
                      if (_pos > 0.92) {
                        setState(() {
                          _pos = 1;
                          _done = true;
                        });
                        Haptics.heavy();
                        widget.onConfirmed();
                      } else {
                        _from = _pos;
                        _back.forward(from: 0);
                      }
                    },
                    child: Container(
                      width: knob,
                      height: knob,
                      decoration: BoxDecoration(
                        color: widget.color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        _done
                            ? Icons.check_rounded
                            : (rtl
                                  ? Icons.keyboard_double_arrow_left_rounded
                                  : Icons.keyboard_double_arrow_right_rounded),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 9. A plus that opens up three shortcuts
// ---------------------------------------------------------------------

class SpeedDialAction {
  const SpeedDialAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.plum,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
}

class SpeedDialFab extends StatefulWidget {
  const SpeedDialFab({super.key, required this.actions});

  final List<SpeedDialAction> actions;

  @override
  State<SpeedDialFab> createState() => _SpeedDialFabState();
}

class _SpeedDialFabState extends State<SpeedDialFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  OverlayEntry? _scrim;

  bool get _open =>
      _c.status == AnimationStatus.forward ||
      _c.status == AnimationStatus.completed;

  @override
  void dispose() {
    _scrim?.remove();
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    Haptics.medium();
    if (_open) {
      _c.reverse();
    } else {
      _c.forward();
    }
    setState(() {});
  }

  void _pick(SpeedDialAction a) {
    Haptics.light();
    _c.reverse();
    setState(() {});
    a.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.actions.length;
    return SizedBox(
      width: 220,
      height: 64.0 + n * 58,
      child: Stack(
        alignment: AlignmentDirectional.bottomEnd,
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < n; i++)
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                // Each shortcut pops out a little after the previous one.
                final start = i * 0.15;
                final t = Curves.easeOutBack.transform(
                  ((_c.value - start) / (1 - start)).clamp(0.0, 1.0),
                );
                return PositionedDirectional(
                  end: 4,
                  bottom: 6 + (i + 1) * 58.0 * t,
                  child: IgnorePointer(
                    ignoring: _c.value < 0.6,
                    child: Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * t,
                        alignment: AlignmentDirectional.centerEnd,
                        child: child,
                      ),
                    ),
                  ),
                );
              },
              child: _SpeedDialChip(
                action: widget.actions[i],
                onTap: () => _pick(widget.actions[i]),
              ),
            ),
          Semantics(
            button: true,
            label: tr(_open ? 'Close shortcuts' : 'Quick add'),
            child: GlowPressable(
              onTap: _toggle,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: AppGradients.mainButton,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.plum.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => Transform.rotate(
                    angle: Curves.easeOutBack.transform(_c.value) * math.pi / 4,
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedDialChip extends StatelessWidget {
  const _SpeedDialChip({required this.action, required this.onTap});

  final SpeedDialAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr(action.label),
      child: GlowPressable(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppShadows.soft,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                action.label,
                style: AppTextStyles.sans(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.paper,
                shape: BoxShape.circle,
                boxShadow: AppShadows.soft,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Icon(action.icon, color: action.color, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 10. A card that grows into the next screen
// ---------------------------------------------------------------------

/// Push [page] so it grows out of the widget that owns [context] (the
/// tapped card) instead of sliding in from the side.
Future<T?> pushGrow<T>(BuildContext context, Widget page) {
  Haptics.light();
  final box = context.findRenderObject() as RenderBox?;
  Rect? origin;
  if (box != null && box.hasSize && box.attached) {
    origin = box.localToGlobal(Offset.zero) & box.size;
  }
  return Navigator.of(
    context,
  ).push<T>(GrowRoute<T>(page: page, origin: origin));
}

class GrowRoute<T> extends PageRoute<T> {
  GrowRoute({required this.page, this.origin});

  final Widget page;
  final Rect? origin;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  bool get opaque => false;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 340);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final size = MediaQuery.sizeOf(context);
    final from =
        origin ??
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: size.width * 0.6,
          height: size.height * 0.3,
        );
    return growTransition(
      context: context,
      animation: animation,
      from: from,
      child: SwipeBackFromAnywhere(
        route: this,
        child: BotanicalBackground(child: child),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Tab bar reel #10: swipe back from anywhere, not just the edge
// ---------------------------------------------------------------------

/// Lets a pushed page be dragged away from anywhere on screen (not just
/// the 20 px edge). Past a third of the width, or with a quick flick,
/// the page is popped.
class SwipeBackFromAnywhere extends StatefulWidget {
  const SwipeBackFromAnywhere({
    super.key,
    required this.route,
    required this.child,
  });

  final ModalRoute<dynamic> route;
  final Widget child;

  @override
  State<SwipeBackFromAnywhere> createState() => _SwipeBackFromAnywhereState();
}

class _SwipeBackFromAnywhereState extends State<SwipeBackFromAnywhere>
    with SingleTickerProviderStateMixin {
  double _dx = 0;
  late final AnimationController _settle;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() => setState(() => _dx = _from * (1 - _settle.value)));
  }

  double _from = 0;

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  bool get _enabled =>
      !widget.route.isFirst &&
      widget.route.isCurrent &&
      !(widget.route is PageRoute &&
          (widget.route as PageRoute).fullscreenDialog);

  @override
  Widget build(BuildContext context) {
    // Keep one widget tree whether enabled or not, so the page below
    // never loses its state; only the callbacks switch on and off.
    final enabled = _enabled;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final width = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: !enabled
          ? null
          : (d) {
              final dx = rtl ? -d.delta.dx : d.delta.dx;
              setState(() => _dx = math.max(0, _dx + dx));
            },
      onHorizontalDragEnd: !enabled
          ? null
          : (d) {
              final v = (rtl ? -1 : 1) * d.velocity.pixelsPerSecond.dx;
              if (_dx > width / 3 || v > 700) {
                Haptics.light();
                Navigator.of(context).maybePop();
                // Keep the offset: the pop animation continues from here.
              } else {
                _from = _dx;
                _settle.forward(from: 0);
              }
            },
      child: Transform.translate(
        offset: Offset(rtl ? -_dx : _dx, 0),
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 11. A star button made of liquid glass
// ---------------------------------------------------------------------

class GlassStarButton extends StatefulWidget {
  const GlassStarButton({
    super.key,
    required this.selected,
    required this.onChanged,
    this.size = 46,
    this.semanticLabel = 'Star',
  });

  final bool selected;
  final ValueChanged<bool> onChanged;
  final double size;
  final String semanticLabel;

  @override
  State<GlassStarButton> createState() => _GlassStarButtonState();
}

class _GlassStarButtonState extends State<GlassStarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  bool _down = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      toggled: widget.selected,
      label: tr(widget.semanticLabel),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          final next = !widget.selected;
          if (next) {
            Haptics.buzz();
            _c.forward(from: 0);
          } else {
            Haptics.tick();
          }
          widget.onChanged(next);
        },
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            // A jelly wobble: squash and stretch like a liquid drop.
            final t = _c.value;
            final wob = _c.isAnimating
                ? math.sin(t * math.pi * 3) * 0.18 * (1 - t)
                : 0.0;
            final press = _down ? 0.9 : 1.0;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                press * (1 + wob),
                press * (1 - wob),
                1,
              ),
              child: ClipOval(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    width: s,
                    height: s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.75),
                          (widget.selected
                                  ? AppColors.gold
                                  : AppColors.rosePink)
                              .withValues(alpha: 0.35),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (widget.selected
                                      ? AppColors.gold
                                      : AppColors.plum)
                                  .withValues(alpha: 0.25),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // The glossy highlight that makes it read as glass.
                        Positioned(
                          top: s * 0.08,
                          left: s * 0.2,
                          child: Container(
                            width: s * 0.5,
                            height: s * 0.22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(s),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.9),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Icon(
                          widget.selected
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: s * 0.56,
                          color: widget.selected
                              ? AppColors.gold
                              : AppColors.plum.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Confetti for happy moments (peak-end rule)
// ---------------------------------------------------------------------

/// Throws a short burst of petals and dots from [origin] (screen centre
/// when null). Safe to call anywhere with an Overlay above it.
void showConfetti(BuildContext context, {Offset? origin, int count = 36}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiLayer(
      origin: origin,
      count: count,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _ConfettiLayer extends StatefulWidget {
  const _ConfettiLayer({
    required this.origin,
    required this.count,
    required this.onDone,
  });

  final Offset? origin;
  final int count;
  final VoidCallback onDone;

  @override
  State<_ConfettiLayer> createState() => _ConfettiLayerState();
}

class _ConfettiLayerState extends State<_ConfettiLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final List<_Bit> _bits;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    const colors = [
      AppColors.rosePink,
      AppColors.dustyRose,
      AppColors.gold,
      AppColors.lavenderDusty,
      AppColors.periodRed,
    ];
    _bits = List.generate(widget.count, (i) {
      final a = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.4;
      final speed = 260 + rnd.nextDouble() * 320;
      return _Bit(
        vx: math.cos(a) * speed,
        vy: math.sin(a) * speed,
        spin: (rnd.nextDouble() - 0.5) * 12,
        size: 5 + rnd.nextDouble() * 6,
        color: colors[i % colors.length],
        petal: rnd.nextBool(),
      );
    });
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final origin = widget.origin ?? Offset(size.width / 2, size.height * 0.55);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: size,
          painter: _ConfettiPainter(bits: _bits, t: _c.value, origin: origin),
        ),
      ),
    );
  }
}

class _Bit {
  _Bit({
    required this.vx,
    required this.vy,
    required this.spin,
    required this.size,
    required this.color,
    required this.petal,
  });

  final double vx, vy, spin, size;
  final Color color;
  final bool petal;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.bits, required this.t, required this.origin});

  final List<_Bit> bits;
  final double t;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final secs = t * 1.4;
    const g = 620.0;
    for (final b in bits) {
      final p =
          origin + Offset(b.vx * secs, b.vy * secs + 0.5 * g * secs * secs);
      final paint = Paint()
        ..color = b.color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(b.spin * secs);
      if (b.petal) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: b.size,
            height: b.size * 1.8,
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, b.size / 2.2, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ---------------------------------------------------------------------
// Peak-end: finish onboarding on a win
// ---------------------------------------------------------------------

/// A short celebration shown at the very end of sign-up: confetti, a
/// bouncing heart and "You're all set!". Closes on "Let's go" or by
/// itself after a few seconds.
Future<void> showAllSetCelebration(BuildContext context, {String? name}) {
  Haptics.buzz();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.plum.withValues(alpha: 0.25),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (dialogContext, _, _) => _AllSetCard(name: name),
    transitionBuilder: (context, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: anim, child: child),
    ),
  );
}

class _AllSetCard extends StatefulWidget {
  const _AllSetCard({this.name});

  final String? name;

  @override
  State<_AllSetCard> createState() => _AllSetCardState();
}

class _AllSetCardState extends State<_AllSetCard> {
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showConfetti(context, count: 60);
    });
    Future<void>.delayed(const Duration(milliseconds: 3200), _close);
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name?.trim() ?? '';
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320,
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(28),
            boxShadow: AppShadows.hero,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, t, child) =>
                    Transform.scale(scale: t, child: child),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppGradients.mainButton,
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                "You're all set!",
                textAlign: TextAlign.center,
                style: AppTextStyles.serif(size: 26, color: AppColors.plum),
              ),
              const SizedBox(height: 8),
              Text(
                name.isEmpty
                    ? 'Welcome to Wellness Saheli.'
                    : tr('Welcome to Wellness Saheli, {name}.', {'name': name}),
                textAlign: TextAlign.center,
                style: AppTextStyles.sans(
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              GlowButton(
                label: "Let's go",
                icon: Icons.arrow_forward_rounded,
                onPressed: _close,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Card-grows-into-screen for ordinary Navigator.push calls
// ---------------------------------------------------------------------

/// Lets any tappable card make the *next* pushed page grow out of it,
/// without changing how that page is pushed: call [GrowOrigin.mark] on
/// tap-down, and the app's page transition picks it up for the route
/// that is pushed right after.
class GrowOrigin {
  GrowOrigin._();

  static Rect? _pending;
  static DateTime? _at;
  static final Expando<Rect> _byRoute = Expando<Rect>('growOrigin');

  /// Remember the on-screen rectangle of the widget owning [context].
  static void mark(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    _pending = box.localToGlobal(Offset.zero) & box.size;
    _at = DateTime.now();
  }

  /// The rectangle [route] should grow from, if a card was tapped just
  /// before it was pushed. Only claimed by a route that is entering.
  static Rect? forRoute(Route<dynamic> route) {
    final known = _byRoute[route];
    if (known != null) return known;
    final pending = _pending;
    final at = _at;
    final anim = route is ModalRoute ? route.animation : null;
    if (pending == null ||
        at == null ||
        anim == null ||
        anim.status != AnimationStatus.forward ||
        DateTime.now().difference(at) > const Duration(milliseconds: 800)) {
      return null;
    }
    _pending = null;
    _byRoute[route] = pending;
    return pending;
  }
}

/// The grow transition itself: the page expands from [from] to full
/// screen with softening corners (and shrinks back on pop).
Widget growTransition({
  required BuildContext context,
  required Animation<double> animation,
  required Rect from,
  required Widget child,
}) {
  final size = MediaQuery.sizeOf(context);
  final full = Offset.zero & size;
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return AnimatedBuilder(
    animation: curved,
    child: child,
    builder: (context, child) {
      final t = curved.value;
      if (t >= 1) return child!;
      final rect = Rect.lerp(from, full, t)!;
      return Stack(
        children: [
          Positioned.fromRect(
            rect: rect,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ui.lerpDouble(18, 0, t)!),
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: Opacity(
                    opacity: Curves.easeOut.transform(
                      (t * 1.6).clamp(0.0, 1.0),
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
