# Selfwright (clientv2)

A local-first planner for Android and iOS, built from the
[design spec](../../Selfwright-Design-Spec.pdf), which was revised on
24 October 2026 to match this build. This client implements the MVP:
**Phases 0 to 2** of the roadmap. It runs fully offline as a guest, on an
encrypted on-device database.

Accounts, sync, Budget, Meals, payments and the assistant are later phases and
are not built yet. See [What comes next](#what-comes-next).

## Run it

The scripts find a Flutter SDK in `.tools/flutter`, in a shared `.tools` next
to the client folder, in `%USERPROFILE%\develop\flutter`, or on the PATH.

```powershell
.\scripts\flutter.ps1 pub get
.\scripts\flutter.ps1 devices
.\scripts\flutter.ps1 run -d <device-id>
.\scripts\flutter.ps1 build apk --debug
```

In VS Code, press **Ctrl+Shift+B** to run the app on the emulator. It starts
the emulator if needed, and the terminal takes `r`, `R` and `q`. Other tasks
are under **Terminal > Run Task**. With the recommended Flutter extension
installed, **F5** runs the "Selfwright (emulator)" configuration with the
debugger. `scripts\run-emulator.ps1` does the same from any terminal.

`python scripts\run.py` shows a menu of all of these: run, tests, the smoke
test, analyze, code generation, a debug APK and clearing app data. Each one
also works as a command, such as `python scripts\run.py test`. In VS Code it
is the "Selfwright runner (Python menu)" configuration under Run and Debug.

After changing database tables, regenerate the Drift code:

```powershell
.\scripts\dart.ps1 run build_runner build
```

Strings live in `lib/l10n/app_en.arb`. The Dart classes regenerate on every
build; Romanian becomes one more ARB file.

## Test it

```powershell
.\scripts\flutter.ps1 analyze
.\scripts\flutter.ps1 test
.\scripts\flutter.ps1 test integration_test\app_smoke_test.dart -d <device-id>
```

| Suite | What it covers |
|---|---|
| `test/core` | Dates, the sync clock, sort keys, repeat rules, notifications, backups, encryption, device settings |
| `test/planner` | Derivation rules, expansion, overdue, agenda, timeline, streaks, digest, repository and edit scopes, custom reminders |
| `test/goals` | Pace, daily goals, baselines, periods and streaks |
| `test/widget` | First run, guided creation, editing one occurrence, goals, app lock, Trash, panels and panel layouts, custom reminders, month views |
| `integration_test` | The real app on a device: first run, quick add, check off |

## What works

**Foundations (Phase 0)**
- Guest-only launch loop: welcome, module choice, "Set up your routine", app lock on cold start and after five minutes away.
- One encrypted SQLite database per profile. The 256-bit key lives in the Keystore or Keychain, and opening fails closed without the cipher.
- Every record is sync-ready: UUIDv7 ids, a hybrid logical clock, tombstones and an outbox. Restores already merge by "newer clock wins".
- The module contract from the spec, extended with Planner feeds. Modules can be turned on and off without rebuilding navigation.

**Planner (Phase 1)**
- Routines and Plans, derived from date, time and repeat, with checkability as a separate answer. The review card shows the reason for each derived value and keeps hand-set values.
- Guided creation, one question per screen, with Skip to form, a full-form setting, quick add and slot taps on the timeline.
- Repeat rules: daily, weekly days, monthly by date, last day or Nth weekday, yearly, intervals, end dates and counts, and repeat-after-done.
- Edit and delete with This event, This and following, or All events. Splits keep one series id, so goals and streaks keep their history.
- Week and month views, independent Timeline and To-do panels and a draggable divider. Settings → Panel layout chooses Automatic (side by side on tablets and in landscape), Stacked or Side by side, per phone. The side divider is remembered separately, and narrow panels switch to a compact header and short hour labels.
- To-do sections: Overdue, Today, Anytime and Done, with swipe to check off and swipe for Tomorrow, Pick a date, Skip or Delete. Long press reorders.
- Overdue rules from the refinements: one-time items and the latest miss of a repeating Plan carry over with a count; routines never pile up.
- Overnight events show on both days. Fixed-time-zone events convert to the phone's time.
- Reminders: presets plus custom ones, either a span before the start (25 min, 3 h, 2 days) or a day and time ("the day before at 20:00", which also works for untimed to-dos), up to 30 days ahead. Exact alarms when Android allows them, with an explainer and a fallback. Done and Snooze buttons work without opening the app. A morning digest is projected per day and rebuilt after every change.
- Trash for 30 days with Undo, an encrypted backup file, JSON and CSV exports, and a backup reminder every 30 days.

**Planner goals (Phase 2)**
- The generic goal engine: count, sum, average or latest value, at least or at most, per day, week, month or by a date.
- Pace from the later of the period start and the goal's start. Daily goals show what is left. Latest-value goals count from a baseline.
- Attendance goals follow one or more repeating tasks: sessions attended out of those scheduled ("11 of 16 this month"), and attendance as the share of sessions due so far, against an aim such as 80%. Skipped sessions don't count against you, and today's counts once it is done or over. Each goal can be viewed by week, month or year, with a total and a row per task. Tag and "everything" goals keep their target number.
- Streaks per series and per goal. One active goal is free, as the spec decides; a goal with several tasks is still one goal.
- Goals shown inline in the Planner and in the opt-in Goals tab.

## How it is built

```
lib/
  app/          shell, router, theme, launch flow, reminders coordinator
  core/         db, sync clock, recurrence, notifications, backup, time, modules
  modules/
    planner/    domain/ data/ ui/ reminders/ planner_module.dart
  features/
    goals/      domain/ data/ ui/ goals_module.dart
    settings/   settings, Trash, backup flows
```

- **State:** Riverpod providers over Drift streams. Domain code is plain Dart and tested without widgets.
- **Occurrences:** never stored. A snapshot expands events for the requested months and caches them.
- **Reminders:** one pure function builds every notification from the data. The app and the background action handler both call it, so they always agree.
- **Undo:** each change records the rows it touches, and Undo writes them back as new edits, which sync like any other.

## Decisions taken while building

- Repeat-after-done items are always Plans, because their dates move with each check-off.
- Check-offs and single-day changes use ids derived from the event and the day, so two phones never create duplicates.
- Quick add on today's list creates an anytime task; on another day's list it creates a to-do for that day.
- The database key is passed to SQLCipher as a raw key. It is already random, so the slow passphrase derivation only delayed every launch.
- Snoozes belong to the phone and do not sync.
- Delete forever keeps an empty tombstone, so the deletion can still sync later.

## What comes next

- **Phase 3, accounts and sync:** Firebase project, sign-in, the KMS-wrapped data key, the sync engine on top of the existing outbox and merge, guest upgrade and account deletion.
- **Phase 4, launch prep:** Romanian strings, privacy policy, store listings, release signing and a hosted macOS build.
- **iOS** has not been built or run. It needs a Mac or a hosted macOS build service.
- Android was verified on an emulator running API 37: first run, creation, editing, exact reminders, Done from the notification, reboot restore, goals, settings and dark mode.
