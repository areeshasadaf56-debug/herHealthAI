import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';
import 'urdu_string.dart';

/// Translate a string right now (use for non-Text places: hint text,
/// tooltips, semantics labels, snackbars built from variables...).
///
/// Messages with changing parts use named placeholders, and the English
/// template is the dictionary key, so the Urdu side can put the parts in
/// its own natural order:
///
///     tr('{n} days late', {'n': days})
///     // en: "3 days late"   ur: "3 دن کی تاخیر"
///
/// Placeholder values are inserted as-is. Translate a value first with
/// tr() when it is itself app text (a phase name, a mood...), never when
/// it is user data (a name, an email).
String tr(String s, [Map<String, Object?>? args]) {
  var out = LanguageProvider.urdu ? translate(s) : s;
  if (args != null) {
    args.forEach((k, v) => out = out.replaceAll('{$k}', '${v ?? ''}'));
  }
  return out;
}

/// True while the app is showing Urdu (no BuildContext needed).
bool get isUrdu => LanguageProvider.urdu;

final RegExp _arabicChars = RegExp(r'[\u0600-\u06FF]');

/// Drop-in replacement for Flutter's Text.
/// Screens import this instead of Flutter's Text (see install_urdu.ps1),
/// so every Text in the app translates itself when the language changes.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    // Standalone widget tests (and any isolated use) may not install a
    // LanguageProvider; fall back to the app-wide language instead of
    // throwing. In the real app the provider is always present.
    bool urdu;
    try {
      urdu = Provider.of<LanguageProvider>(context).isUrdu;
    } catch (_) {
      urdu = LanguageProvider.urdu;
    }

    var text = data;
    var textStyle = style;
    var direction = textDirection;

    if (urdu) {
      text = translate(data);
      if (_arabicChars.hasMatch(text)) {
        // Urdu script: use a proper Urdu-capable font, no letter spacing
        // (it breaks joined letters), a bit more line height, no italics.
        final base = GoogleFonts.notoNaskhArabic(textStyle: style);
        textStyle = base.copyWith(
          // Bundled and ready at startup, so the letters never show as
          // empty boxes while google_fonts loads the other weights.
          fontFamilyFallback: const ['NotoNaskhArabicUI'],
          letterSpacing: 0,
          fontStyle: FontStyle.normal,
          height: style?.height ?? 1.7,
          fontSize: style?.fontSize == null ? null : style!.fontSize! * 1.08,
        );
      } else {
        // Not translated yet (still English): keep it left-to-right so
        // punctuation doesn't jump to the wrong side.
        direction ??= TextDirection.ltr;
      }
    }

    return m.Text(
      text,
      style: textStyle,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: direction,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}
