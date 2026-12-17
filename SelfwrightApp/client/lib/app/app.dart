import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/device/device_settings.dart';
import '../core/notifications/gateway.dart';
import '../core/notifications/notice.dart';
import '../core/time/local_date.dart';
import '../core/time/time_zones.dart';
import '../l10n/app_localizations.dart';
import '../modules/planner/planner_providers.dart';
import 'launch/lock_gate.dart';
import 'providers.dart';
import 'reminders.dart';
import 'router.dart';
import 'style.dart';

class SelfwrightApp extends ConsumerStatefulWidget {
  const SelfwrightApp({super.key});

  @override
  ConsumerState<SelfwrightApp> createState() => _SelfwrightAppState();
}

class _SelfwrightAppState extends ConsumerState<SelfwrightApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startNotifications());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _startNotifications() async {
    final gateway = ref.read(notificationGatewayProvider);
    try {
      await gateway.initialize(
        ref.read(appLocalizationsProvider),
        onResponse: _onNotice,
        onBackgroundResponse: notificationBackgroundHandler,
      );
      final launch = await gateway.launchResponse();
      if (launch != null) await _onNotice(launch);
    } on Object catch (error) {
      debugPrint('Notifications unavailable: $error');
    }
    if (mounted) ref.read(reminderCoordinatorProvider).refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A reminder action may have written from another isolate, the day may
    // have changed, and the phone may be in another time zone.
    ref.read(databaseProvider).notifyExternalChange();
    ref.read(nowProvider.notifier).refresh();
    TimeZones.initialize().then((_) {
      if (mounted) ref.invalidate(zoneConverterProvider);
    });
    ref.read(reminderCoordinatorProvider).refresh();
  }

  Future<void> _onNotice(NoticeResponse response) async {
    if (response.actionId != null) {
      await applyNoticeAction(
        db: ref.read(databaseProvider),
        response: response,
        settings: ref.read(deviceSettingsProvider),
        now: ref.read(clockProvider)(),
        convertZone: ref.read(zoneConverterProvider),
      );
      ref.read(reminderCoordinatorProvider).schedule();
      return;
    }
    final day = LocalDate.tryParse(
      NoticePayload.decode(response.payload)?.date,
    );
    if (day != null && mounted) {
      ref.read(plannerViewProvider.notifier).select(day);
      ref.read(routerProvider).go('/planner');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(deviceSettingsProvider.select((s) => s.theme));
    // Keep the reminder coordinator alive for the life of the app.
    ref.watch(reminderCoordinatorProvider);
    return MaterialApp.router(
      title: 'Selfwright',
      debugShowCheckedModeBanner: false,
      theme: activeStyle.theme(Brightness.light),
      darkTheme: activeStyle.theme(Brightness.dark),
      themeMode: switch (theme) {
        AppTheme.system => ThemeMode.system,
        AppTheme.light => ThemeMode.light,
        AppTheme.dark => ThemeMode.dark,
      },
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        _followClockFormat(context);
        // Until the first data arrives, a calm splash instead of an empty
        // planner that would claim there is nothing to do.
        final ready =
            ref.watch(plannerLoadedProvider) &&
            ref.watch(profileSettingsLoadedProvider);
        if (!ready) return const _Splash();
        final screens = LockGate(child: child ?? const SizedBox.shrink());
        final backdrop = activeStyle.backdrop;
        if (backdrop == null) return screens;
        return Stack(
          fit: StackFit.expand,
          children: [backdrop(context), screens],
        );
      },
    );
  }

  /// Notifications are built without a widget, so the phone's 12- or
  /// 24-hour preference is stored where they can read it.
  void _followClockFormat(BuildContext context) {
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    if (use24h == ref.read(deviceSettingsProvider).use24h) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(deviceSettingsProvider.notifier)
          .change((s) => s.copyWith(use24h: use24h));
    });
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Center(
        child: Icon(Icons.spa_outlined, size: 48, color: colors.primary),
      ),
    );
  }
}
