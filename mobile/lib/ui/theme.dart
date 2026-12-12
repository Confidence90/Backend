// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Couleurs de marque BaaraLink — direction « Sahel moderne ».
/// Exposées via `context.c` (ThemeExtension) pour les clairs/sombres.
@immutable
class BaaraColors extends ThemeExtension<BaaraColors> {
  const BaaraColors({
    required this.primary,
    required this.primaryDeep,
    required this.onPrimary,
    required this.primarySoft,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.border,
    required this.night,
    required this.nightSoft,
    required this.gold,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  final Color primary;
  final Color primaryDeep;
  final Color onPrimary;
  final Color primarySoft;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color border;

  /// Bleu nuit des cartes « héros » (solde, en-têtes).
  final Color night;
  final Color nightSoft;
  final Color gold;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  static const light = BaaraColors(
    primary: Color(0xFFE2622B),
    primaryDeep: Color(0xFFB4471A),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFFBE7DC),
    background: Color(0xFFF7F3EE),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF0E9E0),
    ink: Color(0xFF1C1713),
    muted: Color(0xFF746A5F),
    border: Color(0xFFE7DFD4),
    night: Color(0xFF1E1A38),
    nightSoft: Color(0xFF332C5C),
    gold: Color(0xFFE5A93B),
    success: Color(0xFF2E8B57),
    warning: Color(0xFFC0820E),
    danger: Color(0xFFC6403A),
    info: Color(0xFF2F6CAD),
  );

  static const dark = BaaraColors(
    primary: Color(0xFFF07A45),
    primaryDeep: Color(0xFFE2622B),
    onPrimary: Color(0xFF1C1713),
    primarySoft: Color(0xFF3A2519),
    background: Color(0xFF12100E),
    surface: Color(0xFF1C1916),
    surfaceAlt: Color(0xFF27231F),
    ink: Color(0xFFF5EFE7),
    muted: Color(0xFFAAA094),
    border: Color(0xFF342E28),
    night: Color(0xFF221D42),
    nightSoft: Color(0xFF39316A),
    gold: Color(0xFFF0BD5A),
    success: Color(0xFF52B67F),
    warning: Color(0xFFE0A63A),
    danger: Color(0xFFE5675F),
    info: Color(0xFF6AA1DE),
  );

  @override
  BaaraColors copyWith() => this;

  @override
  BaaraColors lerp(BaaraColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BaaraColors(
      primary: l(primary, other.primary),
      primaryDeep: l(primaryDeep, other.primaryDeep),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      border: l(border, other.border),
      night: l(night, other.night),
      nightSoft: l(nightSoft, other.nightSoft),
      gold: l(gold, other.gold),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      info: l(info, other.info),
    );
  }
}

/// Rayons et espacements.
abstract final class R {
  static const sm = 12.0;
  static const md = 18.0;
  static const lg = 26.0;
  static const pill = 999.0;
}

abstract final class Gap {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const page = 20.0;
}

extension ThemeX on BuildContext {
  BaaraColors get c => Theme.of(this).extension<BaaraColors>()!;
  TextTheme get t => Theme.of(this).textTheme;
}

/// Titres d'affichage (serif) : héros, montants.
TextStyle display(BuildContext context, {double size = 30, Color? color, FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      height: 1.12,
      letterSpacing: -0.4,
      color: color ?? context.c.ink,
    );

abstract final class AppTheme {
  static ThemeData light() => _build(BaaraColors.light, Brightness.light);
  static ThemeData dark() => _build(BaaraColors.dark, Brightness.dark);

  static ThemeData _build(BaaraColors c, Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: c.primary, brightness: b).copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.night,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      outline: c.border,
      outlineVariant: c.border,
      error: c.danger,
      surfaceContainerHighest: c.surfaceAlt,
    );

    final base = GoogleFonts.plusJakartaSansTextTheme(ThemeData(brightness: b).textTheme).apply(
      bodyColor: c.ink,
      displayColor: c.ink,
    );
    final text = base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6),
      headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3, fontSize: 22),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 19, letterSpacing: -0.2),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
      bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
      bodySmall: base.bodySmall?.copyWith(fontSize: 12.5, color: c.muted, height: 1.4),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 15),
      labelMedium: base.labelMedium?.copyWith(fontWeight: FontWeight.w600, color: c.muted),
    );

    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md));

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      textTheme: text,
      extensions: [c],
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R.md),
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.primary.withValues(alpha: 0.4),
          disabledForegroundColor: c.onPrimary.withValues(alpha: 0.8),
          minimumSize: const Size(64, 54),
          shape: rounded,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(64, 54),
          side: BorderSide(color: c.border, width: 1.4),
          shape: rounded,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primary, textStyle: text.labelLarge),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        hintStyle: text.bodyMedium?.copyWith(color: c.muted.withValues(alpha: 0.8)),
        labelStyle: text.bodyMedium?.copyWith(color: c.muted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: c.primary, fontWeight: FontWeight.w600),
        prefixIconColor: c.muted,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(R.md), borderSide: BorderSide(color: c.border)),
        enabledBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(R.md), borderSide: BorderSide(color: c.border)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.md),
          borderSide: BorderSide(color: c.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(R.md),
          borderSide: BorderSide(color: c.danger),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.ink,
        labelStyle: text.labelMedium?.copyWith(color: c.ink),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: c.background),
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.pill)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primarySoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall?.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? c.ink : c.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.primary : c.muted, size: 24),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(R.lg))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.background),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.sm)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.lg)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.surface,
          selectedBackgroundColor: c.ink,
          selectedForegroundColor: c.background,
          foregroundColor: c.ink,
          side: BorderSide(color: c.border),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
    );
  }
}
