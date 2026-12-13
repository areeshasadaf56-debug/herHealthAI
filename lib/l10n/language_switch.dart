import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'language_provider.dart';

/// The English / Urdu switch: a small segmented pill, ivory with the
/// chosen side filled plum.
///
/// It sits inline in a screen's own header (Home, Saheli chat, sign in /
/// sign up) and as the "App language" row in Profile, instead of floating
/// over every page, so it never covers titles or buttons. Changing it
/// flips the whole app, including the language Saheli replies in.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key, this.large = false});

  /// The roomier version used on the Profile "App language" row.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final h = large ? 34.0 : 28.0;
    final segW = large ? 50.0 : 40.0;
    const pad = 3.0;

    Widget label(String text, bool active, {required bool urdu}) {
      final color = active ? Colors.white : AppColors.textSecondary;
      final style = urdu
          ? TextStyle(
              fontFamily: 'NotoNaskhArabicUI',
              fontSize: large ? 14 : 12.5,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.0,
            )
          : TextStyle(
              fontFamily: 'MontserratUI',
              fontSize: large ? 11.5 : 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.8,
              height: 1.0,
            );
      return Text(
        text,
        style: style,
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
      );
    }

    Widget segment(String code, String text) {
      final active = lang.code == code;
      return Semantics(
        button: true,
        selected: active,
        label: code == 'en' ? 'English' : 'اردو',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!active) lang.setLanguage(code);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: segW,
            height: h - pad * 2,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AppColors.plum : Colors.transparent,
              borderRadius: BorderRadius.circular((h - pad * 2) / 2),
            ),
            child: label(text, active, urdu: code == 'ur'),
          ),
        ),
      );
    }

    // Always laid out EN-left / اردو-right, whatever the page direction,
    // so the control doesn't jump around when the language flips.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        height: h,
        padding: const EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(h / 2),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: AppColors.plum.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [segment('en', 'EN'), segment('ur', 'اردو')],
        ),
      ),
    );
  }
}
