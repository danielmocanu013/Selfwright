import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/modules/app_module.dart';
import '../features/settings/backup_flows.dart';
import '../modules/planner/ui/actions.dart';
import 'context.dart';
import 'providers.dart';
import 'style.dart';

/// The fixed frame around every module: the top bar and the module bar.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// The bar shows at most five buttons; the rest go to a More sheet.
  static const maxBarItems = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final registered = ref.watch(registeredModulesProvider);
    final enabled = ref.watch(enabledModulesProvider);
    final current = registered[shell.currentIndex];
    if (!enabled.contains(current)) {
      // The active module was just turned off.
      WidgetsBinding.instance.addPostFrameCallback((_) => shell.goBranch(0));
    }
    final overflow = enabled.length > maxBarItems;
    final inBar = overflow ? enabled.take(maxBarItems - 1).toList() : enabled;
    final barIndex = inBar.indexOf(current);
    final settings = IconButton(
      key: const Key('open-settings'),
      tooltip: l.settingsTooltip,
      onPressed: () => context.push('/settings'),
      icon: const Icon(Icons.settings_outlined),
    );
    void selectTab(int i) {
      if (i >= inBar.length) {
        _showMore(context, registered, enabled.skip(inBar.length).toList());
      } else {
        shell.goBranch(
          registered.indexOf(inBar[i]),
          initialLocation: inBar[i] == current,
        );
      }
    }

    final frame = activeStyle.shell;
    if (frame != null) {
      return frame(
        context,
        ShellParts(
          title: current.title(context),
          account: const _AccountButton(),
          settings: settings,
          body: shell,
          addButton: current.addButton(context),
          tabs: enabled.length < 2
              ? const []
              : [
                  for (final m in inBar)
                    ShellTab(
                      key: Key('nav-${m.id}'),
                      icon: m.icon,
                      selectedIcon: m.selectedIcon,
                      label: m.label(l),
                    ),
                  if (overflow)
                    ShellTab(
                      icon: Icons.more_horiz,
                      selectedIcon: Icons.more_horiz,
                      label: l.moreModules,
                    ),
                ],
          selectedTab: barIndex < 0 ? inBar.length : barIndex,
          onTab: selectTab,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const _AccountButton(),
        title: current.title(context),
        actions: [settings, const SizedBox(width: 4)],
      ),
      body: shell,
      floatingActionButton: current.addButton(context),
      // With a single module enabled, the bar is hidden.
      bottomNavigationBar: enabled.length < 2
          ? null
          : NavigationBar(
              selectedIndex: barIndex < 0 ? inBar.length : barIndex,
              onDestinationSelected: selectTab,
              destinations: [
                for (final m in inBar)
                  NavigationDestination(
                    key: Key('nav-${m.id}'),
                    icon: Icon(m.icon),
                    selectedIcon: Icon(m.selectedIcon),
                    label: m.label(l),
                  ),
                if (overflow)
                  NavigationDestination(
                    icon: const Icon(Icons.more_horiz),
                    label: l.moreModules,
                  ),
              ],
            ),
    );
  }

  void _showMore(
    BuildContext context,
    List<AppModule> registered,
    List<AppModule> rest,
  ) {
    final l = context.l10n;
    showAppSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in rest)
              ListTile(
                leading: Icon(m.icon),
                title: Text(m.label(l)),
                onTap: () {
                  Navigator.pop(sheet);
                  shell.goBranch(registered.indexOf(m));
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// The avatar opens the Account sheet. Its dot shows the sync state; a
/// guest is never synced.
class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l = context.l10n;
    return IconButton(
      key: const Key('account-button'),
      tooltip: l.accountTooltip,
      onPressed: () => showAppSheet<void>(
        context: context,
        useRootNavigator: true,
        builder: (_) => const _AccountSheet(),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colors.primaryContainer,
            child: Icon(Icons.person_outline, size: 20, color: colors.primary),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Tooltip(
              message: l.syncGuest,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: colors.outline,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 36,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(l.accountGuestTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l.accountGuestBody),
            const SizedBox(height: 8),
            Text(
              l.accountSyncLater,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      router.push('/settings');
                    },
                    child: Text(l.accountOpenSettings),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final navigatorContext = Navigator.of(
                        context,
                        rootNavigator: true,
                      ).context;
                      final container = containerOf(context);
                      Navigator.pop(context);
                      exportBackup(navigatorContext, container);
                    },
                    child: Text(l.accountBackupNow),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
