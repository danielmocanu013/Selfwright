import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:selfwright/app/context.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/core/device/device_settings.dart';

import '../shared/motion.dart';

/// A journal's page: a masthead over a double rule, and a foot with sections
/// named in words and the "+" at the far end.
Widget inkShell(BuildContext context, ShellParts parts) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        appBar: _Masthead(parts),
        body: ReplayOnChange(
          value: parts.selectedTab,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          builder: (context, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          child: parts.body,
        ),
        bottomNavigationBar: _Foot(parts),
      ),
    );

/// The dates come first, as a page's heading, and the controls rule off the
/// content below.
Widget inkPlanner(BuildContext context, PlannerParts parts) => Column(
  children: [
    parts.dates,
    parts.goals,
    parts.nudge,
    parts.controls,
    Expanded(
      child: ReplayOnDayChange(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        child: parts.panels,
      ),
    ),
  ],
);

/// Words on one ruled line: an underline draws under the range, and small
/// squares fill in for the panels showing.
Widget inkControls(BuildContext context, PlannerControls controls) {
  final l = context.l10n;
  final rule = Theme.of(context).colorScheme.outlineVariant;
  return DecoratedBox(
    decoration: BoxDecoration(
      border: Border.symmetric(horizontal: BorderSide(color: rule)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _RangeWord(
            key: const Key('range-week'),
            label: l.rangeWeek,
            selected: controls.range == PlannerRange.week,
            onTap: () => controls.onRange(PlannerRange.week),
          ),
          const SizedBox(width: 16),
          _RangeWord(
            key: const Key('range-month'),
            label: l.rangeMonth,
            selected: controls.range == PlannerRange.month,
            onTap: () => controls.onRange(PlannerRange.month),
          ),
          const Spacer(),
          _PanelWord(
            key: const Key('toggle-timeline'),
            label: l.panelTimeline,
            selected: controls.showTimeline,
            onTap: controls.onTimeline,
          ),
          const SizedBox(width: 14),
          _PanelWord(
            key: const Key('toggle-todo'),
            label: l.panelTodo,
            selected: controls.showTodo,
            onTap: controls.onTodo,
          ),
        ],
      ),
    ),
  );
}

class _Masthead extends StatelessWidget implements PreferredSizeWidget {
  const _Masthead(this.parts);

  final ShellParts parts;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DefaultTextStyle.merge(
                        style: theme.textTheme.headlineMedium,
                        maxLines: 1,
                        child: parts.title,
                      ),
                    ),
                  ),
                ),
                parts.account,
                parts.settings,
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 2, color: theme.colorScheme.onSurface),
                  const SizedBox(height: 2),
                  Container(height: 1, color: theme.colorScheme.onSurface),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Foot extends StatelessWidget {
  const _Foot(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final add = parts.addButton;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
            child: Row(
              children: [
                for (final (i, tab) in parts.tabs.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: _RangeWord(
                      key: tab.key,
                      label: tab.label,
                      selected: i == parts.selectedTab,
                      onTap: () => parts.onTab(i),
                      large: true,
                    ),
                  ),
                const Spacer(),
                ?add,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeWord extends StatelessWidget {
  const _RangeWord({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.large = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = large
        ? theme.textTheme.titleMedium
        : theme.textTheme.bodyLarge;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: style!.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                  ),
                  child: Text(label),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeInOutCubic,
                    widthFactor: selected ? 1 : 0,
                    child: Container(height: 2, color: colors.onSurface),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelWord extends StatelessWidget {
  const _PanelWord({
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
      toggled: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: selected ? colors.onSurface : Colors.transparent,
                  border: Border.all(color: colors.onSurface),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The new page slides over the old one, which drifts back under it, like
/// turning a page.
class InkPageTurn extends PageTransitionsBuilder {
  const InkPageTurn();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final ease = CurveTween(curve: Curves.easeInOutCubic);
    return SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(1, 0), end: Offset.zero).chain(ease),
      ),
      child: SlideTransition(
        position: secondaryAnimation.drive(
          Tween(begin: Offset.zero, end: const Offset(-0.28, 0)).chain(ease),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 18)],
          ),
          child: child,
        ),
      ),
    );
  }
}
