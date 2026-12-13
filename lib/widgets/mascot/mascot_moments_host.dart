import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/cycle_provider.dart';
import '../../services/mascot_moments.dart';
import 'mascot_moment_card.dart';

/// Watches for Kali moments while the main app shell is open: one on
/// opening the app (period news, a streak, or the daily check-in), and
/// event moments when her data changes (a period start, a streak
/// milestone). Each moment shows once; see [MascotMoments].
class MascotMomentsHost extends StatefulWidget {
  const MascotMomentsHost({super.key, required this.child, this.onNavigate});

  final Widget child;

  /// Opens a tab or tool by name (HomeShell's router).
  final void Function(String name)? onNavigate;

  @override
  State<MascotMomentsHost> createState() => _MascotMomentsHostState();
}

class _MascotMomentsHostState extends State<MascotMomentsHost> {
  CycleProvider? _cycle;
  Timer? _timer;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    if (!MascotMoments.enabled) return;
    // Let the shell settle (and any consent dialog or lock appear) first.
    _schedule(const Duration(milliseconds: 1400));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MascotMoments.enabled) return;
    final cycle = context.read<CycleProvider>();
    if (!identical(cycle, _cycle)) {
      _cycle?.removeListener(_onCycleChanged);
      _cycle = cycle..addListener(_onCycleChanged);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cycle?.removeListener(_onCycleChanged);
    super.dispose();
  }

  void _onCycleChanged() {
    _tries = 0;
    // Debounced: logging a period touches several fields at once.
    _schedule(const Duration(milliseconds: 1500));
  }

  void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, _check);
  }

  Future<void> _check() async {
    if (!mounted) return;
    final cycle = _cycle ?? context.read<CycleProvider>();
    final route = ModalRoute.of(context);
    // Something is on top (a dialog, a pushed page, the lock screen):
    // try again a little later, for up to about a minute.
    if (!cycle.isLoaded || (route != null && !route.isCurrent)) {
      if (_tries++ < 30) _schedule(const Duration(seconds: 2));
      return;
    }
    for (final m in MascotMoments.candidates(cycle, DateTime.now())) {
      if (!MascotMoments.canShowNow(m, DateTime.now())) continue;
      final shown = await MascotMoments.offer(m, (m) async {
        if (!mounted) return;
        final accepted = await showMascotMomentCard(context, m);
        if (accepted && m.navigateTo != null) {
          widget.onNavigate?.call(m.navigateTo!);
        }
      });
      if (shown) return;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Offers a one-off event moment from anywhere (first diary entry,
/// weekly insights). Safe to call often: it shows once per key.
Future<void> offerMascotMoment(BuildContext context, MascotMoment m) {
  if (!MascotMoments.enabled) return Future.value();
  return MascotMoments.offer(m, (m) async {
    if (!context.mounted) return;
    await showMascotMomentCard(context, m);
  });
}
