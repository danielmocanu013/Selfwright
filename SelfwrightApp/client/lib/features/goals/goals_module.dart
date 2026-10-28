import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/context.dart';
import '../../core/modules/app_module.dart';
import '../../l10n/app_localizations.dart';
import 'ui/goals_page.dart';

/// The opt-in Goals tab.
class GoalsModule implements AppModule {
  const GoalsModule();

  static const moduleId = 'goals';

  @override
  String get id => moduleId;

  @override
  String label(AppLocalizations l10n) => l10n.moduleGoals;

  @override
  IconData get icon => Icons.track_changes_outlined;

  @override
  IconData get selectedIcon => Icons.track_changes;

  @override
  bool get requiresEmpowered => false;

  @override
  bool get alwaysEnabled => false;

  @override
  StatefulShellBranch branch() => StatefulShellBranch(
    routes: [GoRoute(path: '/goals', builder: (_, _) => const GoalsPage())],
  );

  @override
  Widget title(BuildContext context) => Text(context.l10n.goalsTitle);

  @override
  Widget? addButton(BuildContext context) => const NewGoalButton();

  @override
  List<MetricDefinition> metrics() => const [];

  @override
  List<AssistantTool> tools() => const [
    AssistantTool(
      name: 'list_goals',
      description: 'List active goals with their progress.',
      parameters: {'type': 'object', 'properties': {}},
    ),
  ];

  @override
  List<PlannerFeed> plannerFeeds() => const [];
}
