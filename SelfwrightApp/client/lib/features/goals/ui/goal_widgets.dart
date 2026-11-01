import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/context.dart';
import '../../../app/theme.dart';
import '../../../core/format/formats.dart';
import '../../../core/modules/app_module.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/goal.dart';
import '../goals_providers.dart';

/// A progress ring. The arc fills as the goal fills; an "at most" goal over
/// its limit turns the overdue colour.
class GoalRing extends StatelessWidget {
  const GoalRing({
    super.key,
    required this.progress,
    required this.status,
    this.size = 56,
    this.stroke = 6,
    this.child,
  });

  final double progress;
  final GoalStatus status;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final planner = PlannerColors.of(context);
    final color = switch (status) {
      GoalStatus.over || GoalStatus.missed => planner.overdue,
      GoalStatus.behind => planner.high,
      _ => colors.primary,
    };
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress.clamp(0, 1).toDouble(),
          color: color,
          track: colors.surfaceContainerHighest,
          stroke: stroke,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (progress <= 0) return;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

/// One task of an attendance goal: its name, its sessions out of the whole
/// period, and how far along its share of the aim it is.
class GoalTargetRow extends StatelessWidget {
  const GoalTargetRow({super.key, required this.target, required this.formats});

  final GoalTargetView target;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sessions = target.sessions;
    final progress = target.aimed == 0
        ? null
        : sessions.attended / target.aimed;
    return Row(
      children: [
        GoalRing(
          progress: progress ?? 0,
          status: target.status,
          size: 18,
          stroke: 3,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            target.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          context.l10n.goalProgress(
            formats.number(sessions.attended),
            formats.number(sessions.whole),
          ),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(
          width: 68,
          child: Text(
            progress == null ? '–' : formats.percent(progress, decimals: 2),
            textAlign: TextAlign.end,
            style: theme.textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}

String goalStatusText(
  AppLocalizations l,
  Formats f,
  GoalProgress p,
  Goal goal,
) => switch (p.status) {
  GoalStatus.notStarted => l.goalNotStarted(f.shortDate(goal.start)),
  GoalStatus.inProgress => l.goalLeftToReach(f.number(p.remaining)),
  GoalStatus.onTrack => l.goalOnTrack,
  GoalStatus.behind => l.goalBehind,
  GoalStatus.met => l.goalMet,
  GoalStatus.missed => l.goalMissed,
  GoalStatus.within => l.goalLeftUnderLimit(f.number(p.remaining)),
  GoalStatus.over => l.goalOver,
};

String goalPeriodText(
  AppLocalizations l,
  Formats f,
  Goal goal, [
  GoalPeriod? period,
]) => switch (period ?? goal.period) {
  GoalPeriod.daily => l.periodToday,
  GoalPeriod.weekly => l.periodThisWeek,
  GoalPeriod.monthly => l.periodThisMonth,
  GoalPeriod.yearly => l.periodThisYear,
  GoalPeriod.untilDate => l.periodByDate(f.shortDate(goal.end ?? goal.start)),
};

/// "6 of 15 this month". Attendance goals count out of the whole period,
/// not the aim, which has a line of its own.
String goalValueText(
  AppLocalizations l,
  Formats f,
  GoalProgress p,
  Goal goal, [
  GoalPeriod? period,
]) =>
    '${l.goalProgress(f.number(p.value), f.number(p.sessions?.whole ?? p.target))} '
    '${goalPeriodText(l, f, goal, period)}';

/// "Aim 4 of 7", out of every session in the period.
String goalAimText(
  AppLocalizations l,
  Formats f,
  SessionCount sessions,
  Goal goal,
) => sessions.whole == 0
    ? l.goalNoneDue(f.percent(goal.aim))
    : l.goalAim(
        l.goalProgress(
          f.number(sessionsForAim(goal.aim, sessions.whole)),
          f.number(sessions.whole),
        ),
      );

/// The figure inside a goal's ring: how far along the target it is.
String goalRingText(Formats f, GoalProgress p, Goal goal) {
  if (!goal.isAttendance) {
    return '${(p.progress.clamp(0, 9.99) * 100).round()}%';
  }
  return p.target == 0 ? '–' : f.percent(p.progress);
}
