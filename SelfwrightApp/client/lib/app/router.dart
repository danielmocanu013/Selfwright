import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/settings_page.dart';
import '../features/settings/trash_page.dart';
import 'launch/welcome_flow.dart';
import 'providers.dart';
import 'shell.dart';

/// Re-runs the router's redirect when first-run state changes.
class _FirstRunListenable extends ChangeNotifier {
  void changed() => notifyListeners();
}

/// Every registered module gets a branch, so turning modules on and off
/// never rebuilds the router or shifts another module's saved state. The
/// module bar shows only the enabled ones.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _FirstRunListenable();
  ref.listen(
    deviceSettingsProvider.select((s) => s.isFirstRun),
    (_, _) => refresh.changed(),
  );
  final modules = ref.read(registeredModulesProvider);
  final router = GoRouter(
    initialLocation: '/planner',
    refreshListenable: refresh,
    redirect: (context, state) {
      final firstRun = ref.read(deviceSettingsProvider).isFirstRun;
      final atWelcome = state.matchedLocation == '/welcome';
      if (firstRun && !atWelcome) return '/welcome';
      if (!firstRun && atWelcome) return '/planner';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeFlow()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [for (final m in modules) m.branch()],
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsPage(),
        routes: [GoRoute(path: 'trash', builder: (_, _) => const TrashPage())],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
