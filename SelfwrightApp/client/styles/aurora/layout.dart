import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:selfwright/app/context.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/core/device/device_settings.dart';

import '../shared/motion.dart';

const _glass = Color(0x1FFFFFFF);
const _edge = Color(0x2BFFFFFF);
const _thumb = Color(0x3DFFFFFF);
const _aqua = Color(0xFF9BF6E8);

/// Dark enough to read over the lists running on underneath the dock. Not a
/// live blur, which took the Android emulator down when first drawn.
const _dock = Color(0xE02A1F5C);

/// No bars at all: a title in open air, and a dock floating over the content,
/// which runs on underneath it.
Widget auroraShell(BuildContext context, ShellParts parts) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _OpenHeader(parts),
              Expanded(
                child: ReplayOnChange(
                  value: parts.selectedTab,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, animation, _, child) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: animation.drive(Tween(begin: 0.97, end: 1)),
                      child: child,
                    ),
                  ),
                  child: parts.body,
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _Dock(parts),
      ),
    );

/// The panels share one sheet of glass, under the controls and dates.
Widget auroraPlanner(BuildContext context, PlannerParts parts) => Column(
  children: [
    parts.controls,
    parts.dates,
    parts.goals,
    parts.nudge,
    Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x0FFFFFFF),
              border: const Border(top: BorderSide(color: _edge)),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: ReplayOnDayChange(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, animation, _, child) =>
                  FadeTransition(opacity: animation, child: child),
              child: parts.panels,
            ),
          ),
        ),
      ),
    ),
  ],
);

/// A glass capsule with a thumb that glides between the two ranges, and round
/// icon toggles for the panels.
Widget auroraControls(BuildContext context, PlannerControls controls) {
  final l = context.l10n;
  final month = controls.range == PlannerRange.month;
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
    child: Row(
      children: [
        Container(
          width: 172,
          height: 44,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: _glass,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _edge),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                alignment: month ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _thumb,
                      borderRadius: BorderRadius.circular(19),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _CapsuleWord(
                      key: const Key('range-week'),
                      label: l.rangeWeek,
                      selected: !month,
                      onTap: () => controls.onRange(PlannerRange.week),
                    ),
                  ),
                  Expanded(
                    child: _CapsuleWord(
                      key: const Key('range-month'),
                      label: l.rangeMonth,
                      selected: month,
                      onTap: () => controls.onRange(PlannerRange.month),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        _RoundToggle(
          key: const Key('toggle-timeline'),
          icon: Icons.view_timeline_outlined,
          label: l.panelTimeline,
          selected: controls.showTimeline,
          onTap: controls.onTimeline,
        ),
        const SizedBox(width: 10),
        _RoundToggle(
          key: const Key('toggle-todo'),
          icon: Icons.checklist,
          label: l.panelTodo,
          selected: controls.showTodo,
          onTap: controls.onTodo,
        ),
      ],
    ),
  );
}

class _CapsuleWord extends StatelessWidget {
  const _CapsuleWord({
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
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: theme.textTheme.labelLarge!.copyWith(
              color: selected
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

class _RoundToggle extends StatelessWidget {
  const _RoundToggle({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      toggled: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? const Color(0x339BF6E8) : Colors.transparent,
              border: Border.all(color: selected ? _aqua : _edge),
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected ? _aqua : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenHeader extends StatelessWidget {
  const _OpenHeader(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 8, 6),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.headlineMedium,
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
  );
}

class _Dock extends StatelessWidget {
  const _Dock(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) {
    final add = parts.addButton;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Row(
          children: [
            if (parts.tabs.isNotEmpty)
              Container(
                height: 60,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _dock,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _edge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, tab) in parts.tabs.indexed)
                      _DockTab(
                        key: tab.key,
                        tab: tab,
                        selected: i == parts.selectedTab,
                        onTap: () => parts.onTab(i),
                      ),
                  ],
                ),
              ),
            const Spacer(),
            ?add,
          ],
        ),
      ),
    );
  }
}

/// Only the selected tab spells out its name.
class _DockTab extends StatelessWidget {
  const _DockTab({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? _thumb : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? tab.selectedIcon : tab.icon,
                  size: 22,
                  color: selected
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Text(tab.label, style: theme.textTheme.labelLarge),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The old page dissolves, then the new one blooms into focus. Glass pages
/// show through each other, so the two never fade at the same moment.
class AuroraBloom extends PageTransitionsBuilder {
  const AuroraBloom();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 340);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final ease = CurveTween(curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: animation.drive(
        CurveTween(curve: const Interval(0.38, 1, curve: Curves.easeOut)),
      ),
      child: ScaleTransition(
        scale: animation.drive(Tween(begin: 0.93, end: 1.0).chain(ease)),
        child: FadeTransition(
          opacity: secondaryAnimation.drive(
            Tween(begin: 1.0, end: 0.0).chain(
              CurveTween(curve: const Interval(0, 0.38, curve: Curves.easeIn)),
            ),
          ),
          child: ScaleTransition(
            scale: secondaryAnimation.drive(
              Tween(begin: 1.0, end: 1.04).chain(ease),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
