import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database_opener.dart';
import '../../core/ids.dart';
import '../../core/recurrence/repeat_rule.dart';
import '../../core/settings/profile_settings.dart';
import '../../core/time/local_date.dart';
import '../../features/goals/goals_module.dart';
import '../../l10n/app_localizations.dart';
import '../../modules/planner/domain/event.dart';
import '../../modules/planner/planner_providers.dart';
import '../../modules/planner/ui/creation/pickers.dart';
import '../context.dart';
import '../providers.dart';

/// First run: what Selfwright does, which modules to use, and the weekly
/// routine that gives the schedule a skeleton from day one.
class WelcomeFlow extends ConsumerStatefulWidget {
  const WelcomeFlow({super.key});

  @override
  ConsumerState<WelcomeFlow> createState() => _WelcomeFlowState();
}

enum _Stage { intro, modules, routine }

class _WelcomeFlowState extends ConsumerState<WelcomeFlow> {
  _Stage stage = _Stage.intro;
  final _pages = PageController();
  int page = 0;
  bool goals = true;
  late final List<_Template> templates = _Template.defaults();
  bool saving = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool createRoutines}) async {
    setState(() => saving = true);
    final now = ref.read(clockProvider)();
    final today = LocalDate.of(now);
    final repo = ref.read(plannerRepositoryProvider);
    if (createRoutines) {
      for (final t in templates.where((t) => t.enabled)) {
        final id = newId();
        await repo.create(
          EventFields(
            id: id,
            seriesId: id,
            title: t.name(context.l10n),
            createdAt: now.toUtc(),
            date: today,
            startMinute: t.start,
            durationMin: t.duration,
            repeat: t.rule(today),
            intent: t.intent,
          ),
        );
      }
    }
    final profile = ref.read(profileSettingsRepositoryProvider);
    await profile.set(ProfileSettings.keys.enabledModules, [
      if (goals) GoalsModule.moduleId,
    ]);
    await profile.set(ProfileSettings.keys.routineSetupOffered, true);
    // Setting the profile ends the first run; the router moves on.
    await ref
        .read(deviceSettingsProvider.notifier)
        .change((s) => s.copyWith(lastProfile: guestProfile, installedAt: now));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: switch (stage) {
          _Stage.intro => _intro(context),
          _Stage.modules => _modules(context),
          _Stage.routine => _routine(context),
        },
      ),
    ),
  );

  Widget _intro(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final slides = [
      (Icons.notifications_active_outlined, l.welcomeTitle1, l.welcomeBody1),
      (Icons.view_week_outlined, l.welcomeTitle2, l.welcomeBody2),
      (Icons.shield_outlined, l.welcomeTitle3, l.welcomeBody3),
    ];
    final last = page == slides.length - 1;
    return Padding(
      key: const ValueKey('intro'),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.spa_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(l.appTitle, style: theme.textTheme.titleLarge),
            ],
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => page = i),
              children: [
                for (final (icon, title, body) in slides)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 56, color: theme.colorScheme.primary),
                      const SizedBox(height: 24),
                      Text(title, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 12),
                      Text(body, style: theme.textTheme.bodyLarge),
                    ],
                  ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == page ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == page
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (last) ...[
            FilledButton(
              key: const Key('continue-guest'),
              onPressed: () => setState(() => stage = _Stage.modules),
              child: Text(l.welcomeContinueGuest),
            ),
            const SizedBox(height: 8),
            Text(
              l.welcomeAccountsLater,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ] else
            Row(
              children: [
                TextButton(
                  key: const Key('welcome-skip'),
                  onPressed: () => _pages.animateToPage(
                    slides.length - 1,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  ),
                  child: Text(l.skip),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('welcome-next'),
                  onPressed: () => _pages.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  ),
                  child: Text(l.next),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _modules(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      key: const ValueKey('modules'),
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
      children: [
        Text(l.chooseModulesTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(l.chooseModulesBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 24),
        Card.outlined(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.calendar_today_outlined),
                title: Text(l.modulePlanner),
                subtitle: Text(
                  '${l.modulePlannerDescription} ${l.moduleAlwaysOn}.',
                ),
                value: true,
                onChanged: null,
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('choose-goals'),
                secondary: const Icon(Icons.track_changes_outlined),
                title: Text(l.moduleGoals),
                subtitle: Text(l.moduleGoalsDescription),
                value: goals,
                onChanged: (v) => setState(() => goals = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        FilledButton(
          key: const Key('modules-next'),
          onPressed: () => setState(() => stage = _Stage.routine),
          child: Text(l.next),
        ),
      ],
    );
  }

  Widget _routine(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final f = ref.watch(formatsProvider);
    final selected = templates.where((t) => t.enabled).length;
    return ListView(
      key: const ValueKey('routine'),
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
      children: [
        Text(l.routineSetupTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(l.routineSetupBody, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 20),
        for (final t in templates)
          Card.outlined(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              key: Key('template-${t.key}'),
              contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              leading: Icon(t.icon),
              title: Text(t.name(l)),
              subtitle: Text(
                '${l.routineTimeRange(f.time(t.start), f.time(t.start + t.duration))}'
                ' · ${t.days(l)}',
              ),
              onTap: () async {
                final picked = await pickTime(context, t.start);
                if (picked != null) {
                  setState(() {
                    t.start = picked;
                    t.enabled = true;
                  });
                }
              },
              trailing: Switch(
                value: t.enabled,
                onChanged: (v) => setState(() => t.enabled = v),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          l.routineSetupCount(selected),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('routine-finish'),
          onPressed: saving || selected == 0
              ? null
              : () => _finish(createRoutines: true),
          child: Text(l.routineSetupFinish),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('routine-skip'),
          onPressed: saving ? null : () => _finish(createRoutines: false),
          child: Text(l.routineSetupSkip),
        ),
      ],
    );
  }
}

class _Template {
  _Template({
    required this.key,
    required this.icon,
    required this.name,
    required this.start,
    required this.duration,
    required this.rule,
    required this.days,
    required this.intent,
    required this.enabled,
  });

  static List<_Template> defaults() => [
    _Template(
      key: 'sleep',
      icon: Icons.bedtime_outlined,
      name: (l) => l.routineSleep,
      start: 23 * 60,
      duration: 8 * 60,
      rule: (_) => RepeatRule.daily(),
      days: (l) => l.routineDaysEveryDay,
      intent: EventIntent.attend,
      enabled: true,
    ),
    _Template(
      key: 'work',
      icon: Icons.work_outline,
      name: (l) => l.routineWork,
      start: 9 * 60,
      duration: 8 * 60,
      rule: (_) => RepeatRule.weekdays(),
      days: (l) => l.routineDaysWeekdays,
      intent: EventIntent.attend,
      enabled: true,
    ),
    _Template(
      key: 'gym',
      icon: Icons.fitness_center,
      name: (l) => l.routineGym,
      start: 18 * 60,
      duration: 60,
      rule: (today) => RepeatRule.weekly(today, days: {1, 3, 5}),
      days: (l) => l.routineDaysMonWedFri,
      // Something you must accomplish: a routine you check off.
      intent: EventIntent.accomplish,
      enabled: false,
    ),
    _Template(
      key: 'lunch',
      icon: Icons.restaurant_outlined,
      name: (l) => l.routineLunch,
      start: 13 * 60,
      duration: 30,
      rule: (_) => RepeatRule.daily(),
      days: (l) => l.routineDaysEveryDay,
      intent: EventIntent.attend,
      enabled: false,
    ),
  ];

  final String key;
  final IconData icon;
  final String Function(AppLocalizations) name;
  int start;
  final int duration;
  final RepeatRule Function(LocalDate today) rule;
  final String Function(AppLocalizations) days;
  final EventIntent intent;
  bool enabled;
}
