import 'package:flutter/material.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/app/theme.dart';

import '../shared/kit.dart';
import '../shared/motion.dart';
import 'layout.dart';

const _night = Color(0xFF15113A);
const _text = Color(0xFFF3F0FF);
const _muted = Color(0xFFB9B4DE);
const _aqua = Color(0xFF9BF6E8);
const _rose = Color(0xFFFF9BC2);

/// See-through panels get their colour from what is behind them.
const _glass = Color(0x14FFFFFF);
const _glassHigh = Color(0x24FFFFFF);
const _glassEdge = Color(0x2BFFFFFF);

final _base = styleTheme(
  StyleSpec(
    colors: styleColors(
      brightness: Brightness.dark,
      surface: _night,
      onSurface: _text,
      muted: _muted,
      outline: const Color(0x73FFFFFF),
      hairline: _glassEdge,
      low: _glass,
      high: _glassHigh,
      primary: _aqua,
      onPrimary: const Color(0xFF07121F),
      primaryContainer: const Color(0x33FFFFFF),
      onPrimaryContainer: const Color(0xFFFFFFFF),
      secondary: _rose,
      onSecondary: const Color(0xFF2A0A1E),
      error: const Color(0xFFFF8A9B),
      onError: const Color(0xFF2A0A1E),
    ),
    planner: const PlannerColors(
      routineFill: Color(0x12FFFFFF),
      routineBorder: Color(0x59FFFFFF),
      routineText: Color(0xFFD8D4F2),
      planFill: Color(0x339BF6E8),
      planBorder: _aqua,
      planText: Color(0xFFEFFFFB),
      routineDot: Color(0x73FFFFFF),
      planDot: _aqua,
      overdue: Color(0xFFFF8A9B),
      high: Color(0xFFFFC46B),
      nowLine: _rose,
    ),
    shapes: const PlannerShapes(
      blockRadius: 18,
      blockBorder: 1,
      chipRadius: 12,
      checkRadius: 11,
      checkBorder: 1.4,
      tileRadius: 24,
    ),
    text: styleText(
      display: 'Outfit',
      body: 'Outfit',
      displayWeight: FontWeight.w300,
      titleWeight: FontWeight.w400,
      labelWeight: FontWeight.w400,
      scale: 1.04,
      displaySpacing: 0,
      labelSpacing: 0.2,
    ),
    radius: 20,
    sheetRadius: 32,
    scaffold: Colors.transparent,
    bar: Colors.transparent,
    navBar: _glass,
    card: _glass,
    fieldFill: _glass,
    centerTitle: false,
    transitions: pageTransitions(const AuroraBloom()),
  ),
);

final _theme = _base.copyWith(
  floatingActionButtonTheme: _base.floatingActionButtonTheme.copyWith(
    shape: const StadiumBorder(),
  ),
);

/// A deep gradient with soft pools of colour.
class _Sky extends StatelessWidget {
  const _Sky();

  @override
  Widget build(BuildContext context) =>
      const RepaintBoundary(child: CustomPaint(painter: _SkyPainter()));
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1026), Color(0xFF1B1147), Color(0xFF2B0F3A)],
        ).createShader(area),
    );
    void glow(Alignment at, double reach, Color color) {
      final center = at.alongSize(size);
      final radius = size.longestSide * reach;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(const Alignment(-1, -0.7), 0.55, const Color(0x8C7C5CFF));
    glow(const Alignment(1.1, -0.1), 0.5, const Color(0x7329D3E8));
    glow(const Alignment(-0.3, 1.1), 0.55, const Color(0x80FF4D9D));
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) => false;
}

/// Aurora ignores the phone's light or dark setting: it is always night.
final auroraStyle = AppStyle(
  theme: (_) => _theme,
  backdrop: (_) => const _Sky(),
  shell: auroraShell,
  planner: auroraPlanner,
  plannerControls: auroraControls,
  animatesRoutes: true,
  sheetMotion: const AnimationStyle(
    duration: Duration(milliseconds: 500),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutExpo,
  ),
  calendarDuration: const Duration(milliseconds: 440),
  calendarCurve: Curves.easeInOutCubic,
);
