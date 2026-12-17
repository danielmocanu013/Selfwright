import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:selfwright/app/context.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/core/device/device_settings.dart';

import '../shared/motion.dart';

const _redraw = StepCurve(9);

/// A terminal session: a prompt on top, and a solid status line along the
/// bottom holding the tabs and the "+".
Widget amberShell(BuildContext context, ShellParts parts) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _Prompt(parts),
              Expanded(
                child: ReplayOnChange(
                  value: parts.selectedTab,
                  duration: const Duration(milliseconds: 150),
                  curve: _redraw,
                  builder: (context, animation, _, child) =>
                      _Reveal(animation: animation, child: child),
                  child: parts.body,
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _StatusLine(parts),
      ),
    );

/// The commands sit at the foot of the screen, under the output.
Widget amberPlanner(BuildContext context, PlannerParts parts) => Column(
  children: [
    parts.dates,
    parts.goals,
    parts.nudge,
    const Divider(height: 1),
    Expanded(
      child: ReplayOnDayChange(
        duration: const Duration(milliseconds: 110),
        curve: _redraw,
        builder: (context, animation, _, child) =>
            _Reveal(animation: animation, child: child),
        child: parts.panels,
      ),
    ),
    parts.controls,
  ],
);

/// A command bar: the range in inverse video, and the panels as check marks.
Widget amberControls(BuildContext context, PlannerControls controls) {
  final l = context.l10n;
  final colors = Theme.of(context).colorScheme;
  return DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: colors.outlineVariant)),
    ),
    child: SizedBox(
      height: 40,
      child: Row(
        children: [
          _Inverse(
            key: const Key('range-week'),
            label: l.rangeWeek,
            selected: controls.range == PlannerRange.week,
            onTap: () => controls.onRange(PlannerRange.week),
          ),
          _Inverse(
            key: const Key('range-month'),
            label: l.rangeMonth,
            selected: controls.range == PlannerRange.month,
            onTap: () => controls.onRange(PlannerRange.month),
          ),
          VerticalDivider(width: 1, color: colors.outlineVariant),
          Expanded(
            child: _Check(
              key: const Key('toggle-timeline'),
              label: l.panelTimeline,
              checked: controls.showTimeline,
              onTap: controls.onTimeline,
            ),
          ),
          Expanded(
            child: _Check(
              key: const Key('toggle-todo'),
              label: l.panelTodo,
              checked: controls.showTodo,
              onTap: controls.onTodo,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Prompt extends StatelessWidget {
  const _Prompt(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Row(
          children: [
            Text(
              '> ',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.primary,
              ),
            ),
            Expanded(
              child: DefaultTextStyle.merge(
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: parts.title,
              ),
            ),
            parts.account,
            parts.settings,
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final add = parts.addButton;
    return ColoredBox(
      color: colors.primary,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 38,
          child: Row(
            children: [
              for (final (i, tab) in parts.tabs.indexed)
                _StatusTab(
                  key: tab.key,
                  label: '$i:${tab.label}${i == parts.selectedTab ? '*' : ''}',
                  selected: i == parts.selectedTab,
                  onTap: () => parts.onTab(i),
                ),
              const Spacer(),
              if (add != null)
                Padding(padding: const EdgeInsets.all(4), child: add),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTab extends StatelessWidget {
  const _StatusTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          color: selected ? colors.surface : Colors.transparent,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: selected ? colors.primary : colors.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Inverse extends StatelessWidget {
  const _Inverse({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          color: selected ? colors.primary : Colors.transparent,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({
    super.key,
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      toggled: checked,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Text(
            '[${checked ? 'x' : ' '}] $label',
            maxLines: 1,
            style: theme.textTheme.labelLarge?.copyWith(
              color: checked ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws its child from the top down.
class _Reveal extends AnimatedWidget {
  const _Reveal({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = (listenable as Animation<double>).value;
    return ClipRect(clipper: _TopDown(shown), child: child);
  }
}

class _TopDown extends CustomClipper<Rect> {
  const _TopDown(this.shown);

  final double shown;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * shown);

  @override
  bool shouldReclip(_TopDown oldClipper) => oldClipper.shown != shown;
}

/// A new screen is drawn over the old one in visible bands.
class AmberRedraw extends PageTransitionsBuilder {
  const AmberRedraw();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Reveal(
    animation: animation.drive(CurveTween(curve: _redraw)),
    child: child,
  );
}
