import 'package:flutter/widgets.dart';

/// Brings the widget holding [key] near the top of the page, once the
/// current change has been drawn.
void scrollToAfterBuild(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      // Leaves room for the page title, which stays on top.
      alignment: 0.12,
    );
  });
}
