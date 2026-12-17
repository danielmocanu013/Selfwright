import 'package:flutter/material.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/app/theme.dart';

import '../shared/kit.dart';
import '../shared/motion.dart';
import 'layout.dart';

const _yellow = Color(0xFFFFDE59);
const _black = Color(0xFF111111);
const _white = Color(0xFFFFFFFF);
const _pink = Color(0xFFFF4F8B);
const _mint = Color(0xFF2ED9A3);
const _blue = Color(0xFF2F6BFF);
const _red = Color(0xFFD00000);

const _lineWidth = 2.5;
const _line = BorderSide(color: _black, width: _lineWidth);

/// A thick outline with a solid shadow to the lower right. Material can only
/// blur its shadows, so the border draws this one itself.
class HardShadowBorder extends OutlinedBorder {
  const HardShadowBorder({
    required this.radius,
    this.offset = const Offset(4, 4),
    super.side = _line,
  });

  final double radius;
  final Offset offset;

  RRect _shape(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      HardShadowBorder(radius: radius, offset: offset, side: side ?? this.side);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect).deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final shape = _shape(rect);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRRect(shape.shift(offset)),
        Path()..addRRect(shape),
      ),
      Paint()..color = side.color,
    );
    canvas.drawRRect(shape.inflate(side.strokeOffset / 2), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) => HardShadowBorder(
    radius: radius * t,
    offset: offset * t,
    side: side.scale(t),
  );
}

final _theme = styleTheme(
  StyleSpec(
    colors: styleColors(
      brightness: Brightness.light,
      surface: _yellow,
      onSurface: _black,
      muted: const Color(0xFF3D3A2A),
      outline: _black,
      hairline: _black,
      low: _white,
      high: const Color(0xFFFFF7CF),
      primary: _black,
      onPrimary: _white,
      primaryContainer: const Color(0xFFFF9DBF),
      onPrimaryContainer: _black,
      secondary: _blue,
      onSecondary: _white,
      error: _red,
      onError: _white,
    ),
    planner: const PlannerColors(
      routineFill: _white,
      routineBorder: _black,
      routineText: _black,
      planFill: _mint,
      planBorder: _black,
      planText: _black,
      routineDot: _black,
      planDot: Color(0xFFD6186A),
      overdue: _red,
      high: Color(0xFFD6186A),
      nowLine: _blue,
    ),
    shapes: const PlannerShapes(
      blockRadius: 6,
      blockBorder: _lineWidth,
      chipRadius: 4,
      checkRadius: 4,
      checkBorder: _lineWidth,
      tileRadius: 8,
      dayRadius: 8,
    ),
    text: styleText(
      display: 'Archivo Black',
      body: 'Space Grotesk',
      displayWeight: FontWeight.w400,
      titleWeight: FontWeight.w400,
      labelWeight: FontWeight.w700,
      displaySpacing: -0.3,
    ),
    radius: 6,
    sheetRadius: 14,
    line: _lineWidth,
    navBar: _white,
    card: _white,
    fieldFill: _white,
    fieldBorder: _line,
    barRule: _line,
    action: _pink,
    onAction: _black,
    indicator: _pink,
    onIndicator: _black,
    raised: (radius, _) => HardShadowBorder(radius: radius),
    transitions: pageTransitions(const PopBounce()),
  ),
);

/// Pop ignores the phone's light or dark setting: it is always this loud.
final popStyle = AppStyle(
  theme: (_) => _theme,
  shell: popShell,
  planner: popPlanner,
  plannerControls: popControls,
  animatesRoutes: true,
  sheetMotion: const AnimationStyle(
    duration: Duration(milliseconds: 460),
    reverseDuration: Duration(milliseconds: 220),
    curve: Curves.easeOutBack,
  ),
  calendarDuration: const Duration(milliseconds: 340),
  calendarCurve: Curves.easeOutBack,
);
