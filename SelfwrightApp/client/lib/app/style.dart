import 'package:flutter/material.dart';

import '../core/device/device_settings.dart';
import 'theme.dart';

/// How the app looks and moves. [defaultStyle] is the app itself; the templates
/// in styles/ are separate entry points that set [activeStyle] before starting
/// it, so the normal build never contains them.
///
/// Everything but [theme] is optional, and left out means the app's own layout
/// and motion. A style places the app's parts differently: what they do stays
/// the same.
@immutable
class AppStyle {
  const AppStyle({
    required this.theme,
    this.backdrop,
    this.shell,
    this.planner,
    this.plannerControls,
    this.sheetMotion,
    this.animatesRoutes = false,
    this.calendarDuration = const Duration(milliseconds: 220),
    this.calendarCurve = Curves.easeOutCubic,
  });

  final ThemeData Function(Brightness brightness) theme;

  /// Painted behind every screen, for a style whose screens are see-through.
  final WidgetBuilder? backdrop;

  /// The frame around every module: its top and bottom bars and "+" button.
  final Widget Function(BuildContext context, ShellParts parts)? shell;

  /// The order of the Planner's parts.
  final Widget Function(BuildContext context, PlannerParts parts)? planner;

  /// The Planner's range and panel buttons.
  final Widget Function(BuildContext context, PlannerControls controls)?
  plannerControls;

  /// How bottom sheets come and go.
  final AnimationStyle? sheetMotion;

  /// Whether Settings opens with the theme's page transition, as other pages
  /// do. The router's own pages have none unless a style asks for it.
  final bool animatesRoutes;

  /// How the calendar changes between a week and a month.
  final Duration calendarDuration;
  final Curve calendarCurve;
}

/// One button of the module bar.
@immutable
class ShellTab {
  const ShellTab({
    this.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Key? key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// What a style has to place in its frame.
@immutable
class ShellParts {
  const ShellParts({
    required this.title,
    required this.account,
    required this.settings,
    required this.body,
    required this.addButton,
    required this.tabs,
    required this.selectedTab,
    required this.onTab,
  });

  final Widget title;
  final Widget account;
  final Widget settings;
  final Widget body;
  final Widget? addButton;

  /// Empty when a single module is enabled, which hides the bar.
  final List<ShellTab> tabs;
  final int selectedTab;
  final ValueChanged<int> onTab;
}

@immutable
class PlannerParts {
  const PlannerParts({
    required this.controls,
    required this.dates,
    required this.goals,
    required this.nudge,
    required this.panels,
  });

  final Widget controls;
  final Widget dates;
  final Widget goals;
  final Widget nudge;

  /// Fills the height it is given.
  final Widget panels;
}

/// The state behind the Planner's range and panel buttons.
@immutable
class PlannerControls {
  const PlannerControls({
    required this.range,
    required this.showTimeline,
    required this.showTodo,
    required this.onRange,
    required this.onTimeline,
    required this.onTodo,
  });

  final PlannerRange range;
  final bool showTimeline;
  final bool showTodo;
  final ValueChanged<PlannerRange> onRange;
  final VoidCallback onTimeline;
  final VoidCallback onTodo;
}

const defaultStyle = AppStyle(theme: appTheme);

AppStyle activeStyle = defaultStyle;

/// A bottom sheet that moves the way the active style does.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool isScrollControlled = false,
}) => showModalBottomSheet<T>(
  context: context,
  builder: builder,
  useRootNavigator: useRootNavigator,
  isScrollControlled: isScrollControlled,
  sheetAnimationStyle: activeStyle.sheetMotion,
);
