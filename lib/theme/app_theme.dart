// CupertinoPageTransitionsBuilder moved out of material.dart in newer
// Flutter releases; importing cupertino keeps the app compiling on both.
// ignore: unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'botanical.dart';
import '../widgets/micro_interactions.dart'
    show GrowOrigin, SwipeBackFromAnywhere, growTransition;

/// Wellness Saheli design tokens -- "Luxury Editorial" palette.
///
/// Warm ivory pages, lilac and dusty-lavender accents, deep plum and
/// charcoal-purple hero sections, and a touch of muted gold.
///
/// The older token names (rose100..rose700, primary, accent, blush ...)
/// are kept on purpose and now point at the new palette, so every screen
/// that already uses them picks up the redesign without being rewired.
class AppColors {
  // ---- Core palette ----
  static const Color ivory = Color(0xFFFCF5F4); // blush ivory
  static const Color ivoryDeep = Color(0xFFF8E9EE); // pink-tinted ivory
  static const Color paper = Color(0xFFFFFBFB); // cards
  static const Color lilac = Color(0xFFE8DEF0);
  static const Color lavenderDusty = Color(0xFFB9A3D3);
  static const Color lavenderDeep = Color(0xFF8E72AE);
  // Pinks: soften the purple. Blush for washes and tiles, rose pink
  // and dusty rose for florals, accents and small highlights.
  static const Color blushPink = Color(0xFFF7E1E8);
  static const Color rosePink = Color(0xFFE9B7C6);
  static const Color dustyRose = Color(0xFFCB8BA2);
  static const Color plum = Color(0xFF5B2C5F);
  static const Color plumDeep = Color(0xFF45224B);
  static const Color charcoalPlum = Color(0xFF261C2C);

  /// THE accent token. The muted gold used for small touches only: thin
  /// outlines on dark hero sections, the lotus mark, active-tab marks,
  /// small icons and rules. Never large fills. Change this one value to
  /// re-accent the whole app.
  static const Color highlight = Color(0xFFC4A46A);
  static const Color gold = highlight;

  // ---- Brand ramp (light to deep). Legacy names, new lilac-to-plum ramp.
  static const Color rose100 = Color(0xFFD9CBE8);
  static const Color rose200 = Color(0xFFC4AFDB);
  static const Color rose300 = Color(0xFFA98DC6);
  static const Color rose400 = Color(0xFF8E6FAF);
  static const Color rose500 = Color(0xFF765495);
  static const Color rose600 = Color(0xFF683F7C);
  static const Color rose700 = plum;

  // ---- Core roles ----
  static const Color background = ivory;
  static const Color surface = paper;
  static const Color primary = plum;
  static const Color primaryLight = rose400;
  static const Color accent = dustyRose;
  static const Color textPrimary = Color(0xFF2D2233);
  static const Color textSecondary = Color(0xFF6F6377);
  static const Color cardBorder = Color(0xFFF0DEE5);
  static const Color danger = Color(0xFFD25C5C);

  // ---- Soft tints ----
  static const Color lavender = Color(0xFFF6E5EC); // pink-lilac tile tint
  static const Color blush = Color(0xFFFBEEF2);
  static const Color ink = textPrimary;

  // ---- Semantic colours (kept distinct on purpose, muted for ivory) ----
  static const Color periodRed = Color(0xFFC65D74);
  static const Color moodYellow = Color(0xFFD6A84F);
  static const Color symptomOrange = Color(0xFFD58A61);
  static const Color ovulationTeal = Color(0xFF5FA992);

  /// Dark plum to charcoal-purple: the "dramatic" hero sections.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [plumDeep, charcoalPlum],
  );

  /// The soft wash behind every page: ivory fading into a blush tint.
  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [ivory, ivoryDeep],
  );
}

/// Barely-there plum shadows for a gentle "floating paper" look.
/// Usage: BoxDecoration(boxShadow: AppShadows.soft)
class AppShadows {
  static final List<BoxShadow> soft = [
    BoxShadow(
      color: AppColors.plum.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  /// Deeper shadow for dark hero cards.
  static final List<BoxShadow> hero = [
    BoxShadow(
      color: AppColors.charcoalPlum.withValues(alpha: 0.22),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];
}

/// Breakpoints shared by every responsive layout.
class AppBreakpoints {
  /// Below this: phones (bottom navigation, one column).
  static const double medium = 600;

  /// At or above this: desktop / web (side navigation, wide grids).
  static const double expanded = 1024;

  /// Widest readable content column on large screens.
  static const double maxContentWidth = 1200;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;
  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;
}

class AppTextStyles {
  /// Headings: Playfair Display, a high-contrast editorial serif.
  static TextStyle serif({
    double size = 20,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.playfairDisplay(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.2,
  );

  static TextStyle serifItalic({
    double size = 20,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.playfairDisplay(
    fontSize: size,
    fontWeight: weight.value >= FontWeight.w600.value
        ? FontWeight.w600
        : FontWeight.w500,
    fontStyle: FontStyle.italic,
    color: color,
    height: 1.2,
  );

  /// Big editorial hero headline (greetings, cycle day).
  static TextStyle display({
    double size = 34,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.playfairDisplay(
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: color,
    height: 1.1,
  );

  /// Small uppercase, letter-spaced section label ("eyebrow").
  static TextStyle label({
    double size = 11,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.montserrat(
    fontSize: size * 0.95,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    color: color,
  );

  /// Body and UI text: Montserrat, clean and geometric. Sized a touch
  /// smaller than the requested size because Montserrat runs wider than
  /// the previous face, which keeps existing layouts from overflowing.
  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color color = AppColors.textPrimary,
  }) => GoogleFonts.montserrat(
    fontSize: size * 0.95,
    fontWeight: weight,
    color: color,
  );
}

/// Wraps every page in the ivory wash + botanical illustrations, then
/// hands off to the normal iOS-style slide. Because it sits inside the
/// transition, each page slides in as one opaque sheet with its florals.
class _BotanicalPageTransitionsBuilder extends PageTransitionsBuilder {
  const _BotanicalPageTransitionsBuilder();

  static const _inner = CupertinoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // On tablets and desktop, pushed pages used to stretch edge to edge
    // (1440 px wide text lines). Centre them in a readable column. The
    // home shell is skipped: it lays out its own side navigation.
    final page = route.settings.name == '/home'
        ? child
        : SwipeBackFromAnywhere(
            // Swipe back from anywhere on the page, not just the edge.
            route: route,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: child,
              ),
            ),
          );
    // A card that was just tapped (GrowOrigin.mark) makes the page grow
    // out of it instead of sliding in.
    final origin = GrowOrigin.forRoute(route);
    if (origin != null) {
      return growTransition(
        context: context,
        animation: animation,
        from: origin,
        child: BotanicalBackground(child: page),
      );
    }
    return _inner.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      BotanicalBackground(child: page),
    );
  }
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.lavenderDusty,
    onSecondary: AppColors.textPrimary,
    tertiary: AppColors.highlight,
    primaryContainer: AppColors.lilac,
    onPrimaryContainer: AppColors.plum,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.danger,
    outline: AppColors.cardBorder,
    surfaceTint: Colors.transparent,
  );

  const transitions = _BotanicalPageTransitionsBuilder();

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // Pages are transparent: the ivory wash and florals are painted once
    // per route by _BotanicalPageTransitionsBuilder, behind the Scaffold.
    scaffoldBackgroundColor: Colors.transparent,
    primaryColor: AppColors.primary,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: transitions,
        TargetPlatform.iOS: transitions,
        TargetPlatform.macOS: transitions,
        TargetPlatform.windows: transitions,
        TargetPlatform.linux: transitions,
        TargetPlatform.fuchsia: transitions,
      },
    ),
  );

  final body = GoogleFonts.montserratTextTheme(base.textTheme).apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  );
  final textTheme = body.copyWith(
    displayLarge: GoogleFonts.playfairDisplay(textStyle: body.displayLarge),
    displayMedium: GoogleFonts.playfairDisplay(textStyle: body.displayMedium),
    displaySmall: GoogleFonts.playfairDisplay(textStyle: body.displaySmall),
    headlineLarge: GoogleFonts.playfairDisplay(textStyle: body.headlineLarge),
    headlineMedium: GoogleFonts.playfairDisplay(textStyle: body.headlineMedium),
    headlineSmall: GoogleFonts.playfairDisplay(textStyle: body.headlineSmall),
    titleLarge: GoogleFonts.playfairDisplay(textStyle: body.titleLarge),
  );

  const stadium = StadiumBorder();
  final buttonText = GoogleFonts.montserrat(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );

  return base.copyWith(
    textTheme: textTheme,

    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.playfairDisplay(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),

    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppColors.cardBorder),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        textStyle: buttonText,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        shape: stadium,
        textStyle: buttonText,
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      hintStyle: GoogleFonts.montserrat(
        fontSize: 13.5,
        color: AppColors.textSecondary.withValues(alpha: 0.75),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.lavenderDeep, width: 1.4),
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.charcoalPlum,
      actionTextColor: AppColors.highlight,
      contentTextStyle: GoogleFonts.montserrat(
        color: Colors.white,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: GoogleFonts.playfairDisplay(
        fontSize: 21,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: AppColors.lilac,
      side: BorderSide.none,
      shape: stadium,
      labelStyle: GoogleFonts.montserrat(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.plum,
      ),
    ),

    // THE switch style for the whole app (task 2.1). No screen may pass
    // activeThumbColor / activeColor-style overrides -- every Switch and
    // SwitchListTile renders through this.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : AppColors.rose100,
      ),
      trackColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.cardBorder,
      ),
      trackOutlineColor: WidgetStateProperty.all<Color?>(Colors.transparent),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : Colors.transparent,
      ),
      side: BorderSide(color: AppColors.rose200, width: 1.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),

    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.lilac,
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.12),
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),

    dividerTheme: DividerThemeData(color: AppColors.cardBorder, space: 1),
  );
}
