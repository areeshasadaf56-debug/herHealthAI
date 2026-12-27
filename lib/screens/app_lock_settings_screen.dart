import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../services/app_lock.dart';
import '../theme/app_theme.dart';
import '../widgets/app_lock_screen.dart';
import '../widgets/micro_interactions.dart';
import '../widgets/tool_page.dart';

/// Settings > App lock: turn the PIN lock on or off, change the PIN and
/// allow fingerprint / face unlock.
class AppLockSettingsScreen extends StatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  State<AppLockSettingsScreen> createState() => _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends State<AppLockSettingsScreen> {
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    AppLock.instance.biometricsAvailable().then((v) {
      if (mounted) setState(() => _bioAvailable = v);
    });
  }

  Future<void> _turnOn() async {
    final pin = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PinSetupScreen()),
    );
    if (pin == null) return;
    final saved = await AppLock.instance.setPin(pin);
    _say(
      saved
          ? 'App lock is on.'
          : "This phone couldn't save the PIN safely, so the app lock is "
                'still off.',
    );
  }

  Future<void> _turnOff() async {
    final ok = await _confirmCurrentPin();
    if (ok) await AppLock.instance.disable();
  }

  Future<void> _changePin() async {
    if (!await _confirmCurrentPin()) return;
    if (!mounted) return;
    final pin = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PinSetupScreen()),
    );
    if (pin == null) return;
    final saved = await AppLock.instance.setPin(pin);
    _say(
      saved
          ? 'PIN changed.'
          : "This phone couldn't save the new PIN safely. Set the app lock "
                'again.',
    );
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Asks for the current PIN before turning the lock off or changing it,
  /// so someone holding an unlocked phone can't simply switch it off.
  Future<bool> _confirmCurrentPin() async {
    final pin = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const PinSetupScreen(confirmCurrent: true),
      ),
    );
    if (pin == null) return false;
    final lock = AppLock.instance;
    final ok = await lock.tryPin(pin);
    if (!ok) {
      _say(
        lock.waitLeft > Duration.zero
            ? 'Too many tries. Wait 30 seconds.'
            : 'Wrong PIN.',
      );
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLock.instance,
      builder: (context, _) {
        final lock = AppLock.instance;
        return ToolPage(
          title: 'App lock',
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                'Ask for a PIN every time the app opens, so nobody else who '
                'picks up your phone can see your cycle, diary or chats. '
                'The lock screen shows no health words.',
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              _card([
                ListTile(
                  key: const ValueKey('app-lock-switch'),
                  onTap: () => lock.enabled ? _turnOff() : _turnOn(),
                  title: Text('Lock with a PIN', style: _title),
                  subtitle: Text(
                    'Locks again after 30 seconds in the background.',
                    style: _sub,
                  ),
                  trailing: BouncySwitch(
                    value: lock.enabled,
                    onChanged: (v) => v ? _turnOn() : _turnOff(),
                  ),
                ),
                if (lock.enabled && _bioAvailable)
                  ListTile(
                    onTap: () => lock.setBiometric(!lock.biometricEnabled),
                    title: Text(
                      'Unlock with fingerprint or face',
                      style: _title,
                    ),
                    subtitle: Text('Your PIN always works too.', style: _sub),
                    trailing: BouncySwitch(
                      value: lock.biometricEnabled,
                      onChanged: (v) => lock.setBiometric(v),
                    ),
                  ),
                if (lock.enabled)
                  ListTile(
                    title: Text('Change PIN', style: _title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _changePin,
                  ),
              ]),
              const SizedBox(height: 14),
              Text(
                "Forgot your PIN? Tap \"Forgot PIN?\" on the lock screen. "
                "You'll sign in again with your password and your data "
                'stays on the phone.',
                style: AppTextStyles.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  TextStyle get _title => AppTextStyles.sans(size: 14, weight: FontWeight.w600);
  TextStyle get _sub =>
      AppTextStyles.sans(size: 12, color: AppColors.textSecondary);

  Widget _card(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      child: Column(children: children),
    ),
  );
}

/// Enter a new PIN twice (or the current PIN once with [confirmCurrent]).
/// Pops with the PIN, or null if she backs out.
class PinSetupScreen extends StatefulWidget {
  final bool confirmCurrent;
  const PinSetupScreen({super.key, this.confirmCurrent = false});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _shakeKey = GlobalKey<ShakeOnErrorState>();
  String _pin = '';
  String? _first;
  String? _error;

  String get _prompt {
    if (widget.confirmCurrent) return 'Enter your current PIN';
    return _first == null ? 'Choose a 4-digit PIN' : 'Enter it again';
  }

  void _digit(String d) {
    if (_pin.length >= kPinLength) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length < kPinLength) return;
    if (widget.confirmCurrent) {
      Navigator.pop(context, _pin);
    } else if (_first == null) {
      setState(() {
        _first = _pin;
        _pin = '';
      });
    } else if (_first == _pin) {
      Navigator.pop(context, _pin);
    } else {
      _shakeKey.currentState?.shake();
      setState(() {
        _first = null;
        _pin = '';
        _error = "The PINs didn't match. Start again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: widget.confirmCurrent ? 'Confirm PIN' : 'Set PIN',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_prompt, style: AppTextStyles.serif(size: 22)),
              const SizedBox(height: 18),
              ShakeOnError(
                key: _shakeKey,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < kPinLength; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 9),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _pin.length
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 32,
                child: Center(
                  child: _error == null
                      ? null
                      : Text(
                          _error!,
                          style: AppTextStyles.sans(
                            size: 13,
                            color: const Color(0xFFC62828),
                          ),
                        ),
                ),
              ),
              PinPad(
                onDigit: _digit,
                onBackspace: () {
                  if (_pin.isNotEmpty) {
                    setState(() => _pin = _pin.substring(0, _pin.length - 1));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
