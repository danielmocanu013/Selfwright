import '../core/modules/app_module.dart';
import '../features/goals/goals_module.dart';
import '../modules/planner/planner_module.dart';

/// Every module the app knows, in module-bar order. Adding Fitness later
/// means adding one entry here.
const appModules = <AppModule>[PlannerModule(), GoalsModule()];
