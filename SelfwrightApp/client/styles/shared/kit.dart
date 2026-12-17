import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/app/theme.dart';
import 'package:selfwright/main.dart' as app;

/// Starts the normal app wearing [style].
Future<void> runStyled(AppStyle style, Map<String, List<String>> fonts) async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadStyleFonts(fonts);
  activeStyle = style;
  await app.main();
}

/// Registers fonts kept inside a template, so that the app's pubspec and its
/// normal build know nothing about them.
Future<void> loadStyleFonts(Map<String, List<String>> fonts) async {
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(Future.value(ByteData.sublistView(base64Decode(file))));
    }
    await loader.load();
  }
}

/// Every colour role from the few a style really decides.
ColorScheme styleColors({
  required Brightness brightness,
  required Color surface,
  required Color onSurface,
  required Color muted,
  required Color outline,
  required Color hairline,
  required Color low,
  required Color high,
  required Color primary,
  required Color onPrimary,
  required Color primaryContainer,
  required Color onPrimaryContainer,
  required Color secondary,
  required Color onSecondary,
  required Color error,
  required Color onError,
}) => ColorScheme(
  brightness: brightness,
  primary: primary,
  onPrimary: onPrimary,
  primaryContainer: primaryContainer,
  onPrimaryContainer: onPrimaryContainer,
  secondary: secondary,
  onSecondary: onSecondary,
  secondaryContainer: high,
  onSecondaryContainer: onSurface,
  tertiary: secondary,
  onTertiary: onSecondary,
  tertiaryContainer: high,
  onTertiaryContainer: onSurface,
  error: error,
  onError: onError,
  surface: surface,
  onSurface: onSurface,
  onSurfaceVariant: muted,
  surfaceTint: Colors.transparent,
  surfaceContainerLowest: low,
  surfaceContainerLow: low,
  surfaceContainer: low,
  surfaceContainerHigh: high,
  surfaceContainerHighest: high,
  outline: outline,
  outlineVariant: hairline,
  inverseSurface: onSurface,
  onInverseSurface: brightness == Brightness.dark ? surface : low,
  inversePrimary: primaryContainer,
);

/// A full set of type roles. Each names its font itself, so nothing falls back
/// to the system font.
TextTheme styleText({
  required String display,
  required String body,
  String? title,
  FontWeight displayWeight = FontWeight.w600,
  FontWeight titleWeight = FontWeight.w600,
  FontWeight bodyWeight = FontWeight.w400,
  FontWeight labelWeight = FontWeight.w600,
  double scale = 1,
  double displaySpacing = -0.4,
  double labelSpacing = 0,
}) {
  TextStyle big(double size, double height) => TextStyle(
    fontFamily: display,
    fontSize: size * scale,
    height: height,
    letterSpacing: displaySpacing,
    fontWeight: displayWeight,
  );
  TextStyle heading(double size) => TextStyle(
    fontFamily: title ?? display,
    fontSize: size * scale,
    fontWeight: titleWeight,
  );
  TextStyle text(double size, double height) => TextStyle(
    fontFamily: body,
    fontSize: size * scale,
    height: height,
    fontWeight: bodyWeight,
  );
  TextStyle label(double size, [double extraSpacing = 0]) => TextStyle(
    fontFamily: body,
    fontSize: size * scale,
    letterSpacing: labelSpacing + extraSpacing,
    fontWeight: labelWeight,
  );
  return TextTheme(
    displayLarge: big(48, 1.1),
    displayMedium: big(40, 1.1),
    displaySmall: big(34, 1.15),
    headlineLarge: big(32, 1.15),
    headlineMedium: big(28, 1.2),
    headlineSmall: big(24, 1.25),
    titleLarge: heading(20),
    titleMedium: heading(16),
    titleSmall: heading(14),
    bodyLarge: text(16, 1.45),
    bodyMedium: text(14, 1.4),
    bodySmall: text(12.5, 1.35),
    labelLarge: label(14),
    labelMedium: label(12.5),
    labelSmall: label(11, 0.6),
  );
}

/// What sets one style apart. Everything else in [styleTheme] follows from it.
class StyleSpec {
  const StyleSpec({
    required this.colors,
    required this.planner,
    required this.shapes,
    required this.text,
    this.radius = 0,
    this.sheetRadius = 0,
    this.line = 1,
    this.scaffold,
    this.bar,
    this.navBar,
    this.card,
    this.fieldFill,
    this.fieldBorder,
    this.underlinedFields = false,
    this.barRule,
    this.centerTitle = true,
    this.action,
    this.onAction,
    this.indicator,
    this.onIndicator,
    this.raised,
    this.noRipple = false,
    this.transitions,
  });

  final ColorScheme colors;
  final PlannerColors planner;
  final PlannerShapes shapes;
  final TextTheme text;

  /// Corners of buttons, fields and most controls.
  final double radius;

  /// Corners of sheets and dialogs.
  final double sheetRadius;

  /// The weight of every outline.
  final double line;

  /// What the screens sit on, when it isn't the surface colour.
  final Color? scaffold;
  final Color? bar;
  final Color? navBar;
  final Color? card;

  /// Text fields: filled, outlined, or a rule underneath.
  final Color? fieldFill;
  final BorderSide? fieldBorder;
  final bool underlinedFields;

  /// A line under the app bar.
  final BorderSide? barRule;

  /// Where page titles go.
  final bool centerTitle;

  /// The colour of main buttons, when it isn't the primary colour.
  final Color? action;
  final Color? onAction;

  /// The marker on the selected tab.
  final Color? indicator;
  final Color? onIndicator;

  /// The shape of things that stand off the page: main buttons and cards.
  final OutlinedBorder Function(double radius, BorderSide side)? raised;
  final bool noRipple;
  final PageTransitionsTheme? transitions;
}

ThemeData styleTheme(StyleSpec s) {
  final c = s.colors;
  final t = s.text.apply(bodyColor: c.onSurface, displayColor: c.onSurface);
  final hairline = BorderSide(color: c.outlineVariant, width: s.line);
  final outline = BorderSide(color: c.outline, width: s.line);
  final action = s.action ?? c.primary;
  final onAction = s.onAction ?? c.onPrimary;
  final scaffold = s.scaffold ?? c.surface;
  final bar = s.bar ?? scaffold;

  OutlinedBorder flat(double radius, [BorderSide side = BorderSide.none]) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: side,
      );
  OutlinedBorder raised(double radius, [BorderSide side = BorderSide.none]) =>
      s.raised?.call(radius, side) ?? flat(radius, side);

  final fieldShape = BorderRadius.circular(s.radius);
  InputBorder field(BorderSide side) => s.underlinedFields
      ? UnderlineInputBorder(borderSide: side)
      : OutlineInputBorder(borderRadius: fieldShape, borderSide: side);
  final fieldSide = s.fieldBorder ?? BorderSide.none;

  return ThemeData(
    useMaterial3: true,
    brightness: c.brightness,
    colorScheme: c,
    textTheme: t,
    primaryTextTheme: t,
    scaffoldBackgroundColor: scaffold,
    canvasColor: scaffold,
    extensions: [s.planner, s.shapes],
    splashFactory: s.noRipple ? NoSplash.splashFactory : null,
    highlightColor: s.noRipple ? c.primary.withValues(alpha: 0.16) : null,
    pageTransitionsTheme: s.transitions,
    iconTheme: IconThemeData(color: c.onSurface),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primary.withValues(alpha: 0.3),
      selectionHandleColor: c.primary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bar,
      foregroundColor: c.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: s.centerTitle,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: t.titleMedium,
      shape: s.barRule == null ? null : Border(bottom: s.barRule!),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: s.navBar ?? bar,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: s.indicator ?? c.primaryContainer,
      indicatorShape: flat(s.radius),
      labelTextStyle: WidgetStatePropertyAll(t.labelMedium),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? s.onIndicator ?? c.onPrimaryContainer
              : c.onSurfaceVariant,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: action,
      foregroundColor: onAction,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: raised(s.radius),
      extendedTextStyle: t.labelLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: action,
        foregroundColor: onAction,
        minimumSize: const Size(48, 52),
        textStyle: t.labelLarge,
        elevation: 0,
        shape: raised(s.radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.onSurface,
        minimumSize: const Size(48, 48),
        textStyle: t.labelLarge,
        side: outline,
        shape: flat(s.radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        textStyle: t.labelLarge,
        shape: flat(s.radius),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.onSurface,
        side: null,
        shape: flat(s.radius),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: flat(s.radius),
      side: outline,
      backgroundColor: Colors.transparent,
      selectedColor: c.primaryContainer,
      labelStyle: t.labelLarge,
      secondaryLabelStyle: t.labelLarge,
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        textStyle: t.labelLarge,
        foregroundColor: c.onSurface,
        selectedForegroundColor: c.onPrimaryContainer,
        selectedBackgroundColor: c.primaryContainer,
        side: outline,
        shape: flat(s.radius),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: s.fieldFill != null,
      fillColor: s.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
      border: field(fieldSide),
      enabledBorder: field(fieldSide),
      focusedBorder: field(
        s.fieldBorder == null
            ? BorderSide.none
            : BorderSide(color: c.primary, width: fieldSide.width),
      ),
    ),
    cardTheme: CardThemeData(
      color: s.card ?? c.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: raised(s.shapes.blockRadius, hairline),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(s.sheetRadius),
        ),
        side: hairline,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: flat(s.sheetRadius, hairline),
      titleTextStyle: t.titleLarge,
      contentTextStyle: t.bodyMedium,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: c.surface,
      headerForegroundColor: c.onSurface,
      shape: flat(s.sheetRadius, hairline),
      dayShape: WidgetStatePropertyAll(flat(s.shapes.dayRadius ?? 40)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: c.surface,
      shape: flat(s.sheetRadius, hairline),
      hourMinuteShape: flat(s.radius),
      dayPeriodShape: flat(s.radius),
      dialBackgroundColor: c.surfaceContainerHigh,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: flat(s.radius, hairline),
      textStyle: t.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.inverseSurface,
      contentTextStyle: t.bodyMedium?.copyWith(color: c.onInverseSurface),
      actionTextColor: c.onInverseSurface,
      shape: flat(s.radius),
    ),
    checkboxTheme: CheckboxThemeData(shape: flat(s.shapes.checkRadius)),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20),
    ),
    dividerTheme: DividerThemeData(
      color: c.outlineVariant,
      space: 1,
      thickness: s.line,
    ),
  );
}
