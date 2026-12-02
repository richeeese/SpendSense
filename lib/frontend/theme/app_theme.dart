import 'package:material_ui/material_ui.dart';

import 'app_style.dart';

/// Semantic design tokens supporting all 4 SpendSense visual styles across Light & Dark mode.
@immutable
class SpendSenseTokens extends ThemeExtension<SpendSenseTokens> {
  const SpendSenseTokens({
    required this.style,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.heroStart,
    required this.heroEnd,
    required this.accent,
    required this.accentSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.inflow,
    required this.outflow,
    required this.warning,
    required this.danger,
    required this.navSurface,
    required this.navActive,
    required this.cardRadius,
    required this.isGlass,
  });

  final SpendSenseStyle style;
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color heroStart;
  final Color heroEnd;
  final Color accent;
  final Color accentSecondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color inflow;
  final Color outflow;
  final Color warning;
  final Color danger;
  final Color navSurface;
  final Color navActive;
  final double cardRadius;
  final bool isGlass;

  static SpendSenseTokens of(BuildContext context) {
    return Theme.of(context).extension<SpendSenseTokens>()!;
  }

  @override
  SpendSenseTokens copyWith({
    SpendSenseStyle? style,
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? heroStart,
    Color? heroEnd,
    Color? accent,
    Color? accentSecondary,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? inflow,
    Color? outflow,
    Color? warning,
    Color? danger,
    Color? navSurface,
    Color? navActive,
    double? cardRadius,
    bool? isGlass,
  }) {
    return SpendSenseTokens(
      style: style ?? this.style,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      inflow: inflow ?? this.inflow,
      outflow: outflow ?? this.outflow,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      navSurface: navSurface ?? this.navSurface,
      navActive: navActive ?? this.navActive,
      cardRadius: cardRadius ?? this.cardRadius,
      isGlass: isGlass ?? this.isGlass,
    );
  }

  @override
  SpendSenseTokens lerp(ThemeExtension<SpendSenseTokens>? other, double t) {
    if (other is! SpendSenseTokens) return this;
    return SpendSenseTokens(
      style: t < 0.5 ? style : other.style,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      inflow: Color.lerp(inflow, other.inflow, t)!,
      outflow: Color.lerp(outflow, other.outflow, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navActive: Color.lerp(navActive, other.navActive, t)!,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      isGlass: t < 0.5 ? isGlass : other.isGlass,
    );
  }
}

class SpendSenseTheme {
  SpendSenseTheme._();

  static final Map<(SpendSenseStyle, Brightness), ThemeData> _cache = {};

  static ThemeData build(SpendSenseStyle style, Brightness brightness) {
    return _cache.putIfAbsent(
      (style, brightness),
      () => _createTheme(style, brightness),
    );
  }

  static ThemeData _createTheme(SpendSenseStyle style, Brightness brightness) {
    final tokens = _tokensFor(style, brightness);
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: tokens.accent,
      brightness: brightness,
      primary: tokens.accent,
      secondary: tokens.accentSecondary,
      surface: tokens.surface,
      error: tokens.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.accent, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1E2D26) : const Color(0xFF132A1F),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: tokens.border, thickness: 1),
    );
  }

  static SpendSenseTokens _tokensFor(
    SpendSenseStyle style,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    return switch (style) {
      // Option 1: Deep Emerald-to-Forest Gradient Hero + Frosted Sheet
      SpendSenseStyle.emeraldGlass => isDark
          ? const SpendSenseTokens(
              style: SpendSenseStyle.emeraldGlass,
              canvas: Color(0xFF07130F),
              surface: Color(0xFF10201A),
              surfaceAlt: Color(0xFF172D25),
              heroStart: Color(0xFF02231A),
              heroEnd: Color(0xFF0D7A5C),
              accent: Color(0xFF10B981),
              accentSecondary: Color(0xFF34D399),
              textPrimary: Color(0xFFF0FDF8),
              textSecondary: Color(0xFF94B5A7),
              border: Color(0xFF1E3A2F),
              inflow: Color(0xFF34D399),
              outflow: Color(0xFFF87171),
              warning: Color(0xFFFBBF24),
              danger: Color(0xFFEF4444),
              navSurface: Color(0xFF0C1A15),
              navActive: Color(0xFF10B981),
              cardRadius: 22,
              isGlass: true,
            )
          : const SpendSenseTokens(
              style: SpendSenseStyle.emeraldGlass,
              canvas: Color(0xFFF3F7F5),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFEAF3EE),
              heroStart: Color(0xFF032D22),
              heroEnd: Color(0xFF0E8764),
              accent: Color(0xFF059669),
              accentSecondary: Color(0xFF34D399),
              textPrimary: Color(0xFF0B1F17),
              textSecondary: Color(0xFF567065),
              border: Color(0xFFDCE9E2),
              inflow: Color(0xFF059669),
              outflow: Color(0xFFDC2626),
              warning: Color(0xFFD97706),
              danger: Color(0xFFDC2626),
              navSurface: Color(0xFF0D1D17),
              navActive: Color(0xFF10B981),
              cardRadius: 22,
              isGlass: true,
            ),

      // Option 2: Lime Aura Forest Glassmorphism (Ref Image 2)
      SpendSenseStyle.limeAura => isDark
          ? const SpendSenseTokens(
              style: SpendSenseStyle.limeAura,
              canvas: Color(0xFF051109),
              surface: Color(0xFF102418),
              surfaceAlt: Color(0xFF173121),
              heroStart: Color(0xFF6BA612),
              heroEnd: Color(0xFF051109),
              accent: Color(0xFFA3E635),
              accentSecondary: Color(0xFF38BDF8),
              textPrimary: Color(0xFFF4FCEB),
              textSecondary: Color(0xFF9BB8A3),
              border: Color(0xFF23422E),
              inflow: Color(0xFFA3E635),
              outflow: Color(0xFF38BDF8),
              warning: Color(0xFFFACC15),
              danger: Color(0xFFF87171),
              navSurface: Color(0xFF12271B),
              navActive: Color(0xFFA3E635),
              cardRadius: 24,
              isGlass: true,
            )
          : const SpendSenseTokens(
              style: SpendSenseStyle.limeAura,
              canvas: Color(0xFFF1F7EE),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFE4F0DE),
              heroStart: Color(0xFF84CC16),
              heroEnd: Color(0xFF14532D),
              accent: Color(0xFF4D7C0F),
              accentSecondary: Color(0xFF0284C7),
              textPrimary: Color(0xFF0F2414),
              textSecondary: Color(0xFF4E6B55),
              border: Color(0xFFD0E3C8),
              inflow: Color(0xFF4D7C0F),
              outflow: Color(0xFF0284C7),
              warning: Color(0xFFCA8A04),
              danger: Color(0xFFDC2626),
              navSurface: Color(0xFF132A1C),
              navActive: Color(0xFFA3E635),
              cardRadius: 24,
              isGlass: true,
            ),

      // Option 3: Editorial Forest & Warm Sage Ledger (Ref Image 3)
      SpendSenseStyle.forestLedger => isDark
          ? const SpendSenseTokens(
              style: SpendSenseStyle.forestLedger,
              canvas: Color(0xFF0F1411),
              surface: Color(0xFF171F1A),
              surfaceAlt: Color(0xFF212B24),
              heroStart: Color(0xFF153827),
              heroEnd: Color(0xFF24583D),
              accent: Color(0xFF4CAF78),
              accentSecondary: Color(0xFF9BC6A8),
              textPrimary: Color(0xFFF4F6F0),
              textSecondary: Color(0xFF9AA89D),
              border: Color(0xFF28352D),
              inflow: Color(0xFF4CAF78),
              outflow: Color(0xFFEF6C6C),
              warning: Color(0xFFE5A93C),
              danger: Color(0xFFEF5350),
              navSurface: Color(0xFF171F1A),
              navActive: Color(0xFF4CAF78),
              cardRadius: 20,
              isGlass: false,
            )
          : const SpendSenseTokens(
              style: SpendSenseStyle.forestLedger,
              canvas: Color(0xFFF6F6F0),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFECEFE8),
              heroStart: Color(0xFF133625),
              heroEnd: Color(0xFF1F4D36),
              accent: Color(0xFF173D2A),
              accentSecondary: Color(0xFF4E9A6F),
              textPrimary: Color(0xFF141E18),
              textSecondary: Color(0xFF66736A),
              border: Color(0xFFE2E6DD),
              inflow: Color(0xFF1E7E4C),
              outflow: Color(0xFFC93B3B),
              warning: Color(0xFFC77D12),
              danger: Color(0xFFC93B3B),
              navSurface: Color(0xFFFFFFFF),
              navActive: Color(0xFF173D2A),
              cardRadius: 20,
              isGlass: false,
            ),

      // Option 4: Playful Minty Mascot Companion (Ref Image 4)
      SpendSenseStyle.mintyMascot => isDark
          ? const SpendSenseTokens(
              style: SpendSenseStyle.mintyMascot,
              canvas: Color(0xFF141915),
              surface: Color(0xFF1E2620),
              surfaceAlt: Color(0xFF29342C),
              heroStart: Color(0xFF223326),
              heroEnd: Color(0xFF46A758),
              accent: Color(0xFF56C26D),
              accentSecondary: Color(0xFFE8F1C8),
              textPrimary: Color(0xFFF9FAF2),
              textSecondary: Color(0xFFA7B5A8),
              border: Color(0xFF303E33),
              inflow: Color(0xFF56C26D),
              outflow: Color(0xFFFF7A6B),
              warning: Color(0xFFF5C451),
              danger: Color(0xFFFF6B6B),
              navSurface: Color(0xFF101511),
              navActive: Color(0xFF56C26D),
              cardRadius: 26,
              isGlass: false,
            )
          : const SpendSenseTokens(
              style: SpendSenseStyle.mintyMascot,
              canvas: Color(0xFFFBFBF3),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF0F4E3),
              heroStart: Color(0xFF1C211D),
              heroEnd: Color(0xFF46A758),
              accent: Color(0xFF43A057),
              accentSecondary: Color(0xFFECF3D5),
              textPrimary: Color(0xFF1A221B),
              textSecondary: Color(0xFF687569),
              border: Color(0xFFE7EAD9),
              inflow: Color(0xFF2E8B47),
              outflow: Color(0xFFD94E41),
              warning: Color(0xFFD48806),
              danger: Color(0xFFD94E41),
              navSurface: Color(0xFF1C211D),
              navActive: Color(0xFF56C26D),
              cardRadius: 26,
              isGlass: false,
            ),
    };
  }
}
