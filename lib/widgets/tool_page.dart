import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';

/// A full-screen page for a tool that has no bottom-nav tab.
///
/// PCOS, Endometriosis, Ovulation (Cycle Tracker) and Protection are
/// pushed as routes. Those screens are written as tab content -- they
/// draw their own header and scroll body rather than a Scaffold -- so
/// this wrapper supplies the page Scaffold (a route the system back
/// gesture can pop). PCOS and Endo add their own back arrow in the
/// header when they can pop; for the others pass [title] to get a slim
/// app bar with a back arrow and the page title.
class ToolPage extends StatelessWidget {
  final Widget child;
  final String? title;
  final List<Widget>? actions;

  const ToolPage({super.key, required this.child, this.title, this.actions});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: title == null
          ? null
          : AppBar(
              leading: IconButton(
                tooltip: tr('Back'),
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(title!),
              actions: actions,
            ),
      body: child,
    );
  }
}
