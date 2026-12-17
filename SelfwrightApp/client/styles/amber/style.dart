import 'package:flutter/material.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/app/theme.dart';

import '../shared/kit.dart';
import '../shared/motion.dart';
import 'layout.dart';

const _black = Color(0xFF0C0A07);
const _panel = Color(0xFF14110B);
const _raised = Color(0xFF1E190F);
const _text = Color(0xFFF2DFB0);
const _dim = Color(0xFFA48F5E);
const _amber = Color(0xFFFFB000);
const _rule = Color(0xFF3D3420);
const _glow = Color(0xFF3A2A05);
const _red = Color(0xFFFF5F4A);

final _base = styleTheme(
  StyleSpec(
    colors: styleColors(
      brightness: Brightness.dark,
      surface: _black,
      onSurface: _text,
      muted: _dim,
      outline: _amber,
      hairline: _rule,
      low: _panel,
      high: _raised,
      primary: _amber,
      onPrimary: _black,
      primaryContainer: _glow,
      onPrimaryContainer: const Color(0xFFFFD27A),
      secondary: const Color(0xFFFF8A3D),
      onSecondary: _black,
      error: _red,
      onError: _black,
    ),
    planner: const PlannerColors(
      routineFill: _panel,
      routineBorder: Color(0xFF6B5A33),
      routineText: Color(0xFFC7B283),
      planFill: Color(0xFF2A1F07),
      planBorder: _amber,
      planText: Color(0xFFFFD98A),
      routineDot: Color(0xFF6B5A33),
      planDot: _amber,
      overdue: _red,
      high: Color(0xFFFF8A3D),
      nowLine: _red,
    ),
    shapes: const PlannerShapes(
      blockRadius: 0,
      blockBorder: 1,
      chipRadius: 0,
      checkRadius: 0,
      checkBorder: 1,
      tileRadius: 0,
      dayRadius: 0,
    ),
    text: styleText(
      display: 'JetBrains Mono',
      body: 'JetBrains Mono',
      displayWeight: FontWeight.w700,
      titleWeight: FontWeight.w700,
      labelWeight: FontWeight.w700,
      scale: 0.86,
      displaySpacing: 0,
    ),
    fieldBorder: const BorderSide(color: _rule),
    barRule: const BorderSide(color: _rule),
    centerTitle: false,
    noRipple: true,
    transitions: pageTransitions(const AmberRedraw()),
  ),
);

/// The "+" is a small black key on the amber status line.
final _theme = _base.copyWith(
  floatingActionButtonTheme: _base.floatingActionButtonTheme.copyWith(
    backgroundColor: _black,
    foregroundColor: _amber,
    iconSize: 18,
    sizeConstraints: const BoxConstraints.tightFor(width: 30, height: 30),
    extendedSizeConstraints: const BoxConstraints.tightFor(height: 30),
    extendedPadding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
    extendedIconLabelSpacing: 6,
  ),
  // Messages stay clear of the command bar along the bottom.
  snackBarTheme: _base.snackBarTheme.copyWith(
    insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 48),
  ),
);

/// Amber ignores the phone's light or dark setting: it is always a dark screen.
final amberStyle = AppStyle(
  theme: (_) => _theme,
  shell: amberShell,
  planner: amberPlanner,
  plannerControls: amberControls,
  animatesRoutes: true,
  sheetMotion: AnimationStyle.noAnimation,
  // As good as instant. Flutter can't animate a size in no time at all.
  calendarDuration: const Duration(milliseconds: 1),
);
