import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// AppPalette — single source of truth for colours across the app.
///
/// Brand accent is a clean, light blue. Every screen (customer + admin)
/// should pull from here instead of hardcoding hex values so the look stays
/// cohesive. Derived from the ui-ux.md design system, recoloured to the
/// light-blue brand direction.
/// ─────────────────────────────────────────────────────────────────────────
class AppPalette {
  AppPalette._();

  // Brand blues — used ONLY on CTAs, active nav, status badges, key accents.
  static const Color primary = Color(0xFF3B82F6); // bright light blue
  static const Color primaryDark = Color(0xFF2563EB); // pressed / deep
  static const Color primaryLight = Color(0xFF60A5FA); // hover / accent
  static const Color primaryTint = Color(0xFFDBEAFE); // badges / selected pills
  static const Color primarySoft = Color(0xFFEFF6FF); // subtle fills / tinted bg

  // Neutrals
  static const Color background = Color(0xFFF4F7FB); // app canvas (cool off-white)
  static const Color surface = Color(0xFFFFFFFF); // cards
  static const Color surfaceAlt = Color(0xFFEEF2F7); // search fields, chips bg
  static const Color ink = Color(0xFF0F172A); // primary text (slate-900)
  static const Color inkMuted = Color(0xFF64748B); // secondary text (slate-500)
  static const Color inkFaint = Color(0xFF94A3B8); // hints / disabled
  static const Color border = Color(0xFFE2E8F0); // hairlines / card borders
  static const Color borderStrong = Color(0xFFCBD5E1); // chip / filter borders

  // Status / accent
  static const Color amber = Color(0xFFF59E0B); // pre-booking / pending
  static const Color danger = Color(0xFFEF4444); // errors / favourite heart
  static const Color success = Color(0xFF16A34A); // open / confirmed
  static const Color promoBlue = Color(0xFF2D5CA8); // promo banner deep blue
  static const Color divider = Color(0xFFE5E9EF); // hairline dividers

  // Dark mode
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131C2E);
  static const Color darkSurfaceAlt = Color(0xFF1C2740);
  static const Color darkPrimary = Color(0xFF60A5FA); // light blue on dark
  static const Color darkInk = Color(0xFFE8EEF6);
  static const Color darkInkMuted = Color(0xFF93A4BD);
  static const Color darkBorder = Color(0x1F60A5FA);

  /// Flat design system — cards use hairline borders, not elevation.
  /// Kept for source compatibility with existing call-sites; returns no
  /// shadow so every card that referenced it flattens automatically.
  static List<BoxShadow> cardShadow({bool dark = false}) => const <BoxShadow>[];
}

/// Corner-radius scale (ui-ux.md §3). Radius encodes importance:
/// pill = CTAs, circle = avatars, card = surfaces, chip/badge = small tags.
class AppRadius {
  AppRadius._();
  static const double circle = 999; // fully circular avatars / icon buttons
  static const double pill = 50; // CTA buttons, search bar, segmented pills
  static const double card = 12; // product cards, containers, sheets
  static const double input = 20; // search / text fields
  static const double chip = 8; // filter chips, feature tags
  static const double badge = 4; // small status badges
}

/// Spacing scale (ui-ux.md §4). Whitespace-first: sections breathe at 24,
/// items at 12, rows at 8. Screen padding is 16 horizontal.
class AppSpacing {
  AppSpacing._();
  static const double screenH = 16.0; // horizontal page padding
  static const double screenV = 20.0; // top/bottom safe-area buffer
  static const double sectionGap = 24.0; // between major sections
  static const double itemGap = 12.0; // between cards in a grid
  static const double rowGap = 8.0; // between summary rows
  static const double cardPad = 12.0; // inside cards
  static const double btnHeight = 50.0; // standard CTA height
  static const double searchH = 44.0; // search bar height
  static const double touchMin = 44.0; // min tap target
}

/// Typography scale (ui-ux.md §2). Pull these instead of building inline
/// TextStyles so type hierarchy stays consistent. Colour-bearing styles use
/// AppPalette so they recolour with the brand.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle heroHeading = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.2,
    letterSpacing: -0.3,
  );

  static const TextStyle heroSub = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.white70,
    height: 1.5,
  );

  static const TextStyle greeting = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppPalette.ink,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppPalette.ink,
    letterSpacing: -0.2,
  );

  static const TextStyle productName = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppPalette.ink,
    height: 1.4,
  );

  static const TextStyle price = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppPalette.ink,
  );

  static const TextStyle body = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppPalette.inkMuted,
    height: 1.6,
  );

  static const TextStyle chipLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppPalette.inkMuted,
  );

  static const TextStyle navLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle summaryKey = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppPalette.inkMuted,
  );

  static const TextStyle summaryValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppPalette.ink,
  );

  static const TextStyle summaryTotal = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppPalette.ink,
  );

  static const TextStyle badgeLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.1,
  );

  static const TextStyle statusActive = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppPalette.primary,
  );
}

/// Builds the light + dark [ThemeData] for the whole app — flat aesthetic:
/// no elevation, hairline borders, pill CTAs, 12px cards.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppPalette.primary,
      secondary: AppPalette.primary,
      surface: AppPalette.surface,
      onSurface: AppPalette.ink,
    );

    return _base(
      scheme: scheme,
      background: AppPalette.background,
      surface: AppPalette.surface,
      surfaceAlt: AppPalette.surfaceAlt,
      ink: AppPalette.ink,
      inkMuted: AppPalette.inkMuted,
      border: AppPalette.border,
      primary: AppPalette.primary,
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppPalette.darkPrimary,
      secondary: AppPalette.darkPrimary,
      surface: AppPalette.darkSurface,
      onSurface: AppPalette.darkInk,
    );

    return _base(
      scheme: scheme,
      background: AppPalette.darkBackground,
      surface: AppPalette.darkSurface,
      surfaceAlt: AppPalette.darkSurfaceAlt,
      ink: AppPalette.darkInk,
      inkMuted: AppPalette.darkInkMuted,
      border: AppPalette.darkBorder,
      primary: AppPalette.darkPrimary,
    );
  }

  static ThemeData _base({
    required ColorScheme scheme,
    required Color background,
    required Color surface,
    required Color surfaceAlt,
    required Color ink,
    required Color inkMuted,
    required Color border,
    required Color primary,
  }) {
    final isDark = scheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      hintColor: inkMuted,
      splashFactory: InkRipple.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: ink,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: ink),
      ),

      // Flat cards — hairline border, no elevation, 12px radius.
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: border, width: 0.5),
        ),
        surfaceTintColor: Colors.transparent,
      ),

      // Filter chips — 8px radius, hairline border (ui-ux.md §7.4).
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAlt,
        selectedColor: primary,
        side: BorderSide(color: border),
        labelStyle: TextStyle(
          color: inkMuted,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),

      // Primary CTA — full pill, no elevation.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, AppSpacing.btnHeight),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),

      // Secondary action — outline pill.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary, width: 1.4),
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      // Search / inputs — filled, 20px radius, borderless until focus.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceAlt,
        hintStyle: TextStyle(color: inkMuted, fontWeight: FontWeight.w500),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        prefixIconColor: inkMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: primary, width: 1.4),
        ),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: inkMuted,
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: isDark ? AppPalette.darkBorder : AppPalette.divider,
        thickness: 0.5,
        space: 1,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
    );
  }
}
