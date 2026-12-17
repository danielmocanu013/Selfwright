import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// Below this width a planner panel switches to its compact header, hint
/// and hour labels, as happens side by side on a phone.
const narrowPanelWidth = 300.0;

/// A rounded dashed outline, used for routines so the fixed rhythm of the
/// week looks different from one-off plans.
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.color,
    required this.child,
    this.radius = 12,
    this.fill,
  });

  final Color color;
  final Color? fill;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(color: color, radius: radius, fill: fill),
    child: child,
  );
}

class _DashedPainter extends CustomPainter {
  _DashedPainter({required this.color, required this.radius, this.fill});

  final Color color;
  final Color? fill;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.75);
    if (fill != null) canvas.drawRRect(rect, Paint()..color = fill!);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(rect);
    const dash = 6.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color || old.fill != fill || old.radius != radius;
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.count,
    this.color,
    this.trailing,
  });

  final String title;
  final int? count;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
      child: Row(
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(color: color),
          ),
          if (count != null) ...[
            const SizedBox(width: 6),
            Text(
              '$count',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// A round checkbox-like toggle with a generous tap target.
class CheckToggle extends StatelessWidget {
  const CheckToggle({
    super.key,
    required this.checked,
    required this.onChanged,
    this.skipped = false,
    this.color,
  });

  final bool checked;
  final bool skipped;
  final Color? color;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = color ?? colors.primary;
    final shapes = PlannerShapes.of(context);
    return Semantics(
      checked: checked,
      button: true,
      child: InkResponse(
        onTap: onChanged,
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: checked ? tint : Colors.transparent,
              borderRadius: BorderRadius.circular(shapes.checkRadius),
              border: Border.all(
                color: checked || skipped ? tint : colors.outline,
                width: shapes.checkBorder,
              ),
            ),
            child: checked
                ? Icon(Icons.check, size: 16, color: colors.onPrimary)
                : (skipped ? Icon(Icons.remove, size: 16, color: tint) : null),
          ),
        ),
      ),
    );
  }
}
