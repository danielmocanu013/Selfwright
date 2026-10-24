import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../app/providers.dart';
import '../../core/device/device_settings.dart';
import '../../core/time/local_date.dart';
import 'data/planner_repository.dart';
import 'domain/agenda.dart';
import 'domain/snapshot.dart';
import 'domain/streaks.dart';
import 'domain/timeline.dart';

final plannerRepositoryProvider = Provider(
  (ref) => PlannerRepository(
    ref.watch(databaseProvider),
    now: ref.watch(clockProvider),
  ),
);

final plannerDataProvider = StreamProvider<PlannerData>(
  (ref) => ref.watch(plannerRepositoryProvider).watch(),
);

final plannerLoadedProvider = Provider<bool>(
  (ref) => ref.watch(plannerDataProvider).hasValue,
);

final plannerSnapshotProvider = Provider<PlannerSnapshot>((ref) {
  final data = ref.watch(plannerDataProvider).value;
  if (data == null) return PlannerSnapshot.empty;
  return PlannerSnapshot(
    events: data.events,
    exceptions: data.exceptions,
    completions: data.completions,
    convertZone: ref.watch(zoneConverterProvider),
  );
});

@immutable
class PlannerViewState {
  const PlannerViewState({
    required this.selected,
    required this.layout,
    this.monthCollapsed = false,
  });

  final LocalDate selected;
  final PlannerLayout layout;

  /// In month range, the grid folds to one week row while panels scroll.
  final bool monthCollapsed;

  PlannerViewState copyWith({
    LocalDate? selected,
    PlannerLayout? layout,
    bool? monthCollapsed,
  }) => PlannerViewState(
    selected: selected ?? this.selected,
    layout: layout ?? this.layout,
    monthCollapsed: monthCollapsed ?? this.monthCollapsed,
  );

  @override
  bool operator ==(Object other) =>
      other is PlannerViewState &&
      other.selected == selected &&
      other.layout == layout &&
      other.monthCollapsed == monthCollapsed;

  @override
  int get hashCode => Object.hash(selected, layout, monthCollapsed);
}

class PlannerViewController extends Notifier<PlannerViewState> {
  @override
  PlannerViewState build() {
    // The arrangement is chosen in Settings; follow it so a later layout
    // change here never writes the old choice back.
    ref.listen(
      deviceSettingsProvider.select((s) => s.planner.arrangement),
      (_, next) => state = state.copyWith(
        layout: state.layout.copyWith(arrangement: next),
      ),
    );
    return PlannerViewState(
      selected: ref.read(todayProvider),
      layout: ref.read(deviceSettingsProvider).planner,
    );
  }

  void select(LocalDate day) =>
      state = state.copyWith(selected: day, monthCollapsed: false);

  void goToday() => select(ref.read(todayProvider));

  /// Moves a week or a month, keeping the weekday or the day number.
  void shift(int direction) {
    final s = state.selected;
    final next = state.layout.range == PlannerRange.week
        ? s.addDays(7 * direction)
        : s.addMonths(direction);
    state = state.copyWith(selected: next);
  }

  void setRange(PlannerRange range) =>
      _layout(state.layout.copyWith(range: range));

  /// At least one panel always stays on. Returns false when the change was
  /// refused for that reason.
  bool toggleTimeline() {
    final l = state.layout;
    if (l.showTimeline && !l.showTodo) return false;
    _layout(l.copyWith(showTimeline: !l.showTimeline));
    return true;
  }

  bool toggleTodo() {
    final l = state.layout;
    if (l.showTodo && !l.showTimeline) return false;
    _layout(l.copyWith(showTodo: !l.showTodo));
    return true;
  }

  void setTodoScope(TodoScope scope) =>
      _layout(state.layout.copyWith(todoScope: scope));

  void toggleRoutines() =>
      _layout(state.layout.copyWith(showRoutines: !state.layout.showRoutines));

  /// Updates the divider while dragging; [persist] saves it when the drag
  /// ends.
  void setDivider(double fraction, {bool persist = false}) {
    final layout = state.layout.copyWith(
      dividerFraction: fraction.clamp(0.15, 0.85),
    );
    if (persist) {
      _layout(layout);
    } else {
      state = state.copyWith(layout: layout);
    }
  }

  /// The side-by-side divider, like [setDivider].
  void setSideDivider(double fraction, {bool persist = false}) {
    final layout = state.layout.copyWith(
      sideDividerFraction: fraction.clamp(0.25, 0.75),
    );
    if (persist) {
      _layout(layout);
    } else {
      state = state.copyWith(layout: layout);
    }
  }

  void setArrangement(PanelArrangement arrangement) =>
      _layout(state.layout.copyWith(arrangement: arrangement));

  void setMonthCollapsed(bool collapsed) {
    if (collapsed != state.monthCollapsed) {
      state = state.copyWith(monthCollapsed: collapsed);
    }
  }

  void _layout(PlannerLayout layout) {
    state = state.copyWith(layout: layout);
    ref
        .read(deviceSettingsProvider.notifier)
        .change((s) => s.copyWith(planner: layout));
  }
}

final plannerViewProvider =
    NotifierProvider<PlannerViewController, PlannerViewState>(
      PlannerViewController.new,
    );

final dayAgendaProvider = Provider.family<DayAgenda, LocalDate>(
  (ref, day) => dayAgenda(
    ref.watch(plannerSnapshotProvider),
    day,
    ref.watch(nowProvider),
  ),
);

final monthTodosProvider = Provider.family<MonthTodos, (LocalDate, bool)>(
  (ref, args) => monthTodos(
    ref.watch(plannerSnapshotProvider),
    args.$1,
    ref.watch(nowProvider),
    showCompleted: args.$2,
  ),
);

final markersProvider =
    Provider.family<Map<LocalDate, DayMarker>, (LocalDate, LocalDate)>(
      (ref, range) => markersBetween(
        ref.watch(plannerSnapshotProvider),
        range.$1,
        range.$2,
      ),
    );

final timelineProvider =
    Provider.family<List<TimelineEntry>, (LocalDate, bool)>(
      (ref, args) => timelineFor(
        ref.watch(plannerSnapshotProvider),
        args.$1,
        includeRoutines: args.$2,
      ),
    );

final streakProvider = Provider.family<Streak?, String>(
  (ref, seriesId) => seriesStreak(
    ref.watch(plannerSnapshotProvider),
    seriesId,
    ref.watch(nowProvider),
  ),
);
