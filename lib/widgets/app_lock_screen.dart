import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../l10n/app_text.dart';
import '../services/app_lock.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import 'micro_interactions.dart';

const int kPinLength = 4;

/// Full-screen lock shown over the whole app while [AppLock] is locked.
/// Deliberately neutral: no cycle, period or health wording, so a glance
/// at the screen gives nothing away.
class AppLockScreen extends StatefulWidget {
  /// Called after "Forgot PIN?" is confirmed. The app signs her out
  /// (keeping data on the phone) so she proves who she is with her
  /// password; the lock is removed with it.
  final Future<void> Function() onForgotPin;

  const AppLockScreen({super.key, required this.onForgotPin});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _shakeKey = GlobalKey<ShakeOnErrorState>();
  String _pin = '';
  String? _error;
  Timer? _waitOver;

  @override
  void initState() {
    super.initState();
    // Offer fingerprint / face straight away when it's turned on.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
    // Still waiting after wrong PINs before the app was closed.
    if (_coolingDown) _showWait();
  }

  @override
  void dispose() {
    _waitOver?.cancel();
    super.dispose();
  }

  void _showWait() {
    _error = 'Too many tries. Wait 30 seconds.';
    _waitOver?.cancel();
    _waitOver = Timer(AppLock.instance.waitLeft, () {
      if (mounted) setState(() => _error = null);
    });
  }

  Future<void> _tryBiometric() async {
    if (!AppLock.instance.biometricEnabled) return;
    await AppLock.instance.unlockWithBiometrics();
  }

  bool get _coolingDown => AppLock.instance.waitLeft > Duration.zero;

  Future<void> _digit(String d) async {
    if (_coolingDown || _pin.length >= kPinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == kPinLength) {
      final ok = await AppLock.instance.unlockWithPin(_pin);
      if (!mounted || ok) return;
      // The dots shake and the phone buzzes: wrong PIN, try again.
      _shakeKey.currentState?.shake();
      setState(() {
        _pin = '';
        if (AppLock.instance.pinUnreadable) {
          _error =
              "Your PIN can't be checked right now. Close the app and open "
              'it again. If that doesn\'t help, tap "Forgot PIN?".';
        } else if (_coolingDown) {
          _showWait();
        } else {
          _error = 'Wrong PIN. Try again.';
        }
      });
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _forgot() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Forgot your PIN?'),
        content: const Text(
          "You'll be signed out and the lock will be removed. Your data "
          'stays on this phone. Sign in with your password to get back in, '
          'then set a new PIN in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true) await widget.onForgotPin();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      child: BotanicalBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LotusMark(size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Enter your PIN',
                      style: AppTextStyles.serif(size: 24),
                    ),
                    const SizedBox(height: 20),
                    ShakeOnError(
                      key: _shakeKey,
                      child: _PinDots(filled: _pin.length),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Center(
                        heightFactor: 1,
                        child: _error == null
                            ? null
                            : Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.sans(
                                  size: 13,
                                  color: const Color(0xFFC62828),
                                ),
                              ),
                      ),
                    ),
                    PinPad(
                      onDigit: _digit,
                      onBackspace: _backspace,
                      onBiometric: AppLock.instance.biometricEnabled
                          ? _tryBiometric
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _forgot,
                      child: const Text('Forgot PIN?'),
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

class _PinDots extends StatelessWidget {
  final int filled;
  const _PinDots({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$filled of $kPinLength digits entered',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < kPinLength; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 9),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? AppColors.primary : Colors.transparent,
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// 3x4 number pad used by the lock screen and PIN setup.
class PinPad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  @override
  Widget build(BuildContext context) {
    Widget key(String d) => _PadKey(
      label: d,
      onTap: () => onDigit(d),
      child: Text(d, style: AppTextStyles.sans(size: 24)),
    );
    return Directionality(
      // Keep the familiar phone layout in Urdu too.
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final d in row) key(d)],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              onBiometric == null
                  ? const SizedBox(width: 72, height: 72)
                  : _PadKey(
                      label: tr('Use fingerprint or face'),
                      onTap: onBiometric!,
                      child: const Icon(
                        Icons.fingerprint,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),
              key('0'),
              _PadKey(
                label: tr('Delete'),
                onTap: onBackspace,
                child: const Icon(
                  Icons.backspace_outlined,
                  size: 24,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PadKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget child;

  const _PadKey({
    required this.label,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 72, height: 72, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}
