import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:selfwright/modules/planner/planner_providers.dart';

/// The same page transition on every platform.
PageTransitionsTheme pageTransitions(PageTransitionsBuilder builder) =>
    PageTransitionsTheme(
      builders: {for (final p in TargetPlatform.values) p: builder},
    );

/// Moves in visible jumps, like a screen being redrawn.
class StepCurve extends Curve {
  const StepCurve(this.steps);

  final int steps;

  @override
  double transformInternal(double t) => (t * steps).floorToDouble() / steps;
}

/// Plays an animation whenever [value] changes, for moments when the same
/// widget stays but shows something else, such as another tab or day.
/// [builder] also gets the direction of the change: 1 forward, -1 back.
class ReplayOnChange<T> extends StatefulWidget {
  const ReplayOnChange({
    super.key,
    required this.value,
    required this.duration,
    this.curve = Curves.linear,
    required this.builder,
    required this.child,
  });

  final T value;
  final Duration duration;
  final Curve curve;
  final Widget Function(
    BuildContext context,
    Animation<double> animation,
    int direction,
    Widget child,
  )
  builder;
  final Widget child;

  @override
  State<ReplayOnChange<T>> createState() => _ReplayOnChangeState<T>();
}

class _ReplayOnChangeState<T> extends State<ReplayOnChange<T>>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late final _animation = _controller.drive(CurveTween(curve: widget.curve));
  int _direction = 1;

  @override
  void didUpdateWidget(ReplayOnChange<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = widget.value;
    if (now == oldWidget.value) return;
    _direction = now is Comparable && now.compareTo(oldWidget.value) < 0
        ? -1
        : 1;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _animation, _direction, widget.child);
}

/// [ReplayOnChange] for the day selected in the Planner.
class ReplayOnDayChange extends ConsumerWidget {
  const ReplayOnDayChange({
    super.key,
    required this.duration,
    this.curve = Curves.linear,
    required this.builder,
    required this.child,
  });

  final Duration duration;
  final Curve curve;
  final Widget Function(
    BuildContext context,
    Animation<double> animation,
    int direction,
    Widget child,
  )
  builder;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ReplayOnChange(
    value: ref.watch(plannerViewProvider.select((v) => v.selected)),
    duration: duration,
    curve: curve,
    builder: builder,
    child: child,
  );
}
