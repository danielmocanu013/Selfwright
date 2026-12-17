import 'package:flutter/material.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/app/theme.dart';

import '../shared/kit.dart';
import '../shared/motion.dart';
import 'layout.dart';

const _paper = Color(0xFFF4EFE6);
const _sheet = Color(0xFFFBF8F1);
const _ink = Color(0xFF1A1714);
const _faded = Color(0xFF6B6358);
const _rule = Color(0xFFCFC6B6);
const _tint = Color(0xFFE6DCC8);
const _vermilion = Color(0xFFC8391F);

final _base = styleTheme(
  StyleSpec(
    colors: styleColors(
      brightness: Brightness.light,
      surface: _paper,
      onSurface: _ink,
      muted: _faded,
      outline: _ink,
      hairline: _rule,
      low: _sheet,
      high: _tint,
      primary: _ink,
      onPrimary: _paper,
      primaryContainer: _tint,
      onPrimaryContainer: _ink,
      secondary: _vermilion,
      onSecondary: _paper,
      error: _vermilion,
      onError: _paper,
    ),
    planner: const PlannerColors(
      routineFill: Color(0xFFEDE6D8),
      routineBorder: Color(0xFFA89E8C),
      routineText: Color(0xFF5C5449),
      planFill: _tint,
      planBorder: _ink,
      planText: _ink,
      routineDot: Color(0xFFA89E8C),
      planDot: _ink,
      overdue: _vermilion,
      high: _vermilion,
      nowLine: _vermilion,
    ),
    shapes: const PlannerShapes(
      blockRadius: 2,
      blockBorder: 1.4,
      chipRadius: 0,
      checkRadius: 0,
      checkBorder: 1.2,
      tileRadius: 2,
    ),
    text: styleText(
      display: 'Fraunces',
      body: 'Newsreader',
      scale: 1.08,
      displaySpacing: -0.6,
      labelSpacing: 0.2,
    ),
    radius: 2,
    sheetRadius: 2,
    card: _sheet,
    underlinedFields: true,
    fieldBorder: const BorderSide(color: _rule),
    barRule: const BorderSide(color: _rule),
    centerTitle: false,
    indicator: _ink,
    onIndicator: _paper,
    transitions: pageTransitions(const InkPageTurn()),
  ),
);

/// The "+" is a small block on the bottom rule, clear of the page's text.
final _theme = _base.copyWith(
  floatingActionButtonTheme: _base.floatingActionButtonTheme.copyWith(
    sizeConstraints: const BoxConstraints.tightFor(width: 42, height: 42),
    extendedSizeConstraints: const BoxConstraints.tightFor(height: 42),
    extendedPadding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
    iconSize: 20,
  ),
);

/// Ink ignores the phone's light or dark setting: it is always paper.
final inkStyle = AppStyle(
  theme: (_) => _theme,
  shell: inkShell,
  planner: inkPlanner,
  plannerControls: inkControls,
  animatesRoutes: true,
  sheetMotion: const AnimationStyle(
    duration: Duration(milliseconds: 420),
    reverseDuration: Duration(milliseconds: 280),
    curve: Curves.easeOutQuart,
  ),
  calendarDuration: const Duration(milliseconds: 340),
  calendarCurve: Curves.easeInOutCubic,
);
