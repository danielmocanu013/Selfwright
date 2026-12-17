import 'package:flutter/material.dart';

const forest = Color(0xFF386B56);
const parchment = Color(0xFFFAF9F5);
const nightSurface = Color(0xFF141D19);

/// Colours that keep routines and plans apart at a glance.
@immutable
class PlannerColors extends ThemeExtension<PlannerColors> {
  const PlannerColors({
    required this.routineFill,
    required this.routineBorder,
    required this.routineText,
    required this.planFill,
    required this.planBorder,
    required this.planText,
    required this.routineDot,
    required this.planDot,
    required this.overdue,
    required this.high,
    required this.nowLine,
  });

  final Color routineFill;
  final Color routineBorder;
  final Color routineText;
  final Color planFill;
  final Color planBorder;
  final Color planText;
  final Color routineDot;
  final Color planDot;
  final Color overdue;
  final Color high;
  final Color nowLine;

  static PlannerColors of(BuildContext context) =>
      Theme.of(context).extension<PlannerColors>()!;

  @override
  PlannerColors copyWith() => this;

  @override
  PlannerColors lerp(PlannerColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return PlannerColors(
      routineFill: mix(routineFill, other.routineFill),
      routineBorder: mix(routineBorder, other.routineBorder),
      routineText: mix(routineText, other.routineText),
      planFill: mix(planFill, other.planFill),
      planBorder: mix(planBorder, other.planBorder),
      planText: mix(planText, other.planText),
      routineDot: mix(routineDot, other.routineDot),
      planDot: mix(planDot, other.planDot),
      overdue: mix(overdue, other.overdue),
      high: mix(high, other.high),
      nowLine: mix(nowLine, other.nowLine),
    );
  }
}

/// Corners and line weights that widgets draw themselves. These defaults are
/// the app's own look, which sets none; only a style template replaces them.
@immutable
class PlannerShapes extends ThemeExtension<PlannerShapes> {
  const PlannerShapes({
    this.blockRadius = 12,
    this.blockBorder = 1.4,
    this.chipRadius = 8,
    this.checkRadius = 7,
    this.checkBorder = 1.6,
    this.tileRadius = 18,
    this.dayRadius,
  });

  /// Timeline blocks and goal cards.
  final double blockRadius;
  final double blockBorder;

  /// Status chips.
  final double chipRadius;

  /// Check boxes.
  final double checkRadius;
  final double checkBorder;

  /// The large choices in guided creation.
  final double tileRadius;

  /// The marker on the selected day; null for a circle.
  final double? dayRadius;

  static PlannerShapes of(BuildContext context) =>
      Theme.of(context).extension<PlannerShapes>() ?? const PlannerShapes();

  @override
  PlannerShapes copyWith() => this;

  @override
  PlannerShapes lerp(PlannerShapes? other, double t) =>
      t < 0.5 ? this : other ?? this;
}

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: forest,
    brightness: brightness,
    surface: dark ? nightSurface : parchment,
    primary: dark ? const Color(0xFFA5D0B6) : forest,
  );
  final planner = dark
      ? const PlannerColors(
          routineFill: Color(0xFF1C2823),
          routineBorder: Color(0xFF5E7368),
          routineText: Color(0xFFB9C9BF),
          planFill: Color(0xFF244536),
          planBorder: Color(0xFF7FB89A),
          planText: Color(0xFFE3F1E8),
          routineDot: Color(0xFF6F8579),
          planDot: Color(0xFFA5D0B6),
          overdue: Color(0xFFF0A08E),
          high: Color(0xFFE2B66F),
          nowLine: Color(0xFFF0A08E),
        )
      : const PlannerColors(
          routineFill: Color(0xFFF2F4EF),
          routineBorder: Color(0xFF9AA89F),
          routineText: Color(0xFF4F5F56),
          planFill: Color(0xFFDCEBDF),
          planBorder: forest,
          planText: Color(0xFF1E3A2D),
          routineDot: Color(0xFFA9B5AD),
          planDot: forest,
          overdue: Color(0xFFB3412E),
          high: Color(0xFFB0782F),
          nowLine: Color(0xFFC4473A),
        );
  final text = const TextTheme(
    headlineMedium: TextStyle(
      fontSize: 28,
      height: 1.2,
      letterSpacing: -0.8,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      height: 1.25,
      letterSpacing: -0.5,
      fontWeight: FontWeight.w600,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      letterSpacing: -0.3,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16, height: 1.45),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.35),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    labelSmall: TextStyle(
      fontSize: 11,
      letterSpacing: 0.6,
      fontWeight: FontWeight.w600,
    ),
  ).apply(bodyColor: colors.onSurface, displayColor: colors.onSurface);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    colorScheme: colors,
    textTheme: text,
    scaffoldBackgroundColor: colors.surface,
    extensions: [planner],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleMedium,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: text.labelLarge),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: colors.outlineVariant),
      labelStyle: text.labelLarge,
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        textStyle: text.labelLarge,
        selectedBackgroundColor: colors.primaryContainer,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // The lowest container is nearly the background in dark mode.
      fillColor: dark
          ? colors.surfaceContainerHigh
          : colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
  );
}
