import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:selfwright/app/context.dart';
import 'package:selfwright/app/style.dart';
import 'package:selfwright/core/device/device_settings.dart';

import '../shared/motion.dart';

const _black = Color(0xFF111111);
const _white = Color(0xFFFFFFFF);
const _pink = Color(0xFFFF4F8B);
const _mint = Color(0xFF2ED9A3);

BoxDecoration _slab({Color color = _white, double shadow = 4}) => BoxDecoration(
  color: color,
  border: Border.all(color: _black, width: 2.5),
  borderRadius: BorderRadius.circular(6),
  boxShadow: [
    if (shadow > 0) BoxShadow(color: _black, offset: Offset(shadow, shadow)),
  ],
);

/// A tilted sticker for a title, and a bar floating over the page with the
/// "+" in its middle. Tabs slide in with a bounce.
Widget popShell(BuildContext context, ShellParts parts) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        appBar: _StickerBar(parts),
        body: ClipRect(
          child: ReplayOnChange(
            value: parts.selectedTab,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            builder: (context, animation, direction, child) => AnimatedBuilder(
              animation: animation,
              builder: (context, child) => FractionalTranslation(
                translation: Offset(direction * (1 - animation.value), 0),
                child: child,
              ),
              child: child,
            ),
            child: parts.body,
          ),
        ),
        bottomNavigationBar: _FloatingBar(parts),
      ),
    );

/// The dates on a sticker of their own, under the controls.
Widget popPlanner(BuildContext context, PlannerParts parts) => Column(
  children: [
    parts.controls,
    Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 16, 8),
      decoration: _slab(),
      child: parts.dates,
    ),
    parts.goals,
    parts.nudge,
    const Divider(height: 2.5),
    Expanded(
      child: ReplayOnDayChange(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (context, animation, _, child) => ScaleTransition(
          scale: animation.drive(Tween(begin: 0.96, end: 1)),
          child: child,
        ),
        child: parts.panels,
      ),
    ),
  ],
);

/// One big slab for the range, beside two square keys that stay pressed in
/// while their panel shows.
Widget popControls(BuildContext context, PlannerControls controls) {
  final l = context.l10n;
  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 16, 10),
    child: Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            clipBehavior: Clip.none,
            decoration: _slab(),
            child: Row(
              children: [
                Expanded(
                  child: _RangeHalf(
                    key: const Key('range-week'),
                    label: l.rangeWeek,
                    selected: controls.range == PlannerRange.week,
                    onTap: () => controls.onRange(PlannerRange.week),
                  ),
                ),
                Container(width: 2.5, color: _black),
                Expanded(
                  child: _RangeHalf(
                    key: const Key('range-month'),
                    label: l.rangeMonth,
                    selected: controls.range == PlannerRange.month,
                    onTap: () => controls.onRange(PlannerRange.month),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),
        _PressKey(
          key: const Key('toggle-timeline'),
          icon: Icons.view_timeline_outlined,
          label: l.panelTimeline,
          pressed: controls.showTimeline,
          onTap: controls.onTimeline,
        ),
        const SizedBox(width: 12),
        _PressKey(
          key: const Key('toggle-todo'),
          icon: Icons.checklist,
          label: l.panelTodo,
          pressed: controls.showTodo,
          onTap: controls.onTodo,
        ),
      ],
    ),
  );
}

class _RangeHalf extends StatelessWidget {
  const _RangeHalf({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        color: selected ? _pink : Colors.transparent,
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    ),
  );
}

class _PressKey extends StatelessWidget {
  const _PressKey({
    super.key,
    required this.icon,
    required this.label,
    required this.pressed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool pressed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: pressed,
    label: label,
    excludeSemantics: true,
    child: Tooltip(
      message: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: pressed ? 1 : 0),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          builder: (context, t, child) {
            final depth = 4 * t.clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(depth, depth),
              child: Container(
                width: 46,
                height: 46,
                decoration: _slab(
                  color: Color.lerp(_white, _mint, t.clamp(0.0, 1.0))!,
                  shadow: 4 - depth,
                ),
                child: child,
              ),
            );
          },
          child: Icon(icon, size: 23, color: _black),
        ),
      ),
    ),
  );
}

class _StickerBar extends StatelessWidget implements PreferredSizeWidget {
  const _StickerBar(this.parts);

  final ShellParts parts;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 8, 0),
      child: Row(
        children: [
          Flexible(
            child: Transform.rotate(
              angle: -0.035,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                color: _black,
                child: DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: _white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: parts.title,
                ),
              ),
            ),
          ),
          const Spacer(),
          parts.account,
          parts.settings,
        ],
      ),
    ),
  );
}

class _FloatingBar extends StatelessWidget {
  const _FloatingBar(this.parts);

  final ShellParts parts;

  @override
  Widget build(BuildContext context) {
    final add = parts.addButton;
    final middle = (parts.tabs.length + 1) ~/ 2;
    Widget tab(int i) => Expanded(
      child: _BarTab(
        key: parts.tabs[i].key,
        tab: parts.tabs[i],
        selected: i == parts.selectedTab,
        onTap: () => parts.onTab(i),
      ),
    );
    return SafeArea(
      top: false,
      child: Container(
        height: 66,
        margin: const EdgeInsets.fromLTRB(12, 4, 16, 12),
        decoration: _slab(),
        child: Row(
          children: [
            for (var i = 0; i < middle; i++) tab(i),
            if (add != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Transform.translate(
                  offset: const Offset(0, -12),
                  child: add,
                ),
              ),
            for (var i = middle; i < parts.tabs.length; i++) tab(i),
          ],
        ),
      ),
    );
  }
}

class _BarTab extends StatelessWidget {
  const _BarTab({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        scale: selected ? 1.12 : 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? tab.selectedIcon : tab.icon, color: _black),
            const SizedBox(height: 2),
            Text(
              tab.label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: _black,
                decoration: selected ? TextDecoration.underline : null,
                decorationThickness: 2.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The new page jumps up from the bottom, a little crooked, and overshoots
/// into place.
class PopBounce extends PageTransitionsBuilder {
  const PopBounce();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bounce = CurveTween(curve: Curves.easeOutBack);
    return ScaleTransition(
      scale: secondaryAnimation.drive(Tween(begin: 1, end: 0.92)),
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0, 1), end: Offset.zero).chain(bounce),
        ),
        child: RotationTransition(
          turns: animation.drive(Tween(begin: 0.025, end: 0.0).chain(bounce)),
          child: child,
        ),
      ),
    );
  }
}
