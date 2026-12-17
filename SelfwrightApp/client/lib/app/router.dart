import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/settings_page.dart';
import '../features/settings/trash_page.dart';
import 'launch/welcome_flow.dart';
import 'providers.dart';
import 'shell.dart';
import 'style.dart';

/// Re-runs the router's redirect when first-run state changes.
class _FirstRunListenable extends ChangeNotifier {
  void changed() => notifyListeners();
}

/// A page of the router, which a style can give its page transition.
GoRoute _page(String path, Widget page, {List<RouteBase> routes = const []}) =>
    activeStyle.animatesRoutes
    ? GoRoute(
        path: path,
        pageBuilder: (_, state) =>
            MaterialPage<void>(key: state.pageKey, child: page),
        routes: routes,
      )
    : GoRoute(path: path, builder: (_, _) => page, routes: routes);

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
      _page(
        '/settings',
        const SettingsPage(),
        routes: [_page('trash', const TrashPage())],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
