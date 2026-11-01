// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Selfwright';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get done => 'Done';

  @override
  String get undo => 'Undo';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Try again';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get noneValue => 'None';

  @override
  String get accountTooltip => 'Your account';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get assistantTooltip => 'Assistant';

  @override
  String get moreModules => 'More';

  @override
  String get syncGuest => 'Guest on this phone';

  @override
  String get accountGuestTitle => 'You\'re using Selfwright as a guest';

  @override
  String get accountGuestBody =>
      'Your planner is stored in an encrypted database on this phone and works offline.';

  @override
  String get accountSyncLater =>
      'Accounts and encrypted sync come in a later version. Until then, keep a backup.';

  @override
  String get accountBackupNow => 'Back up now';

  @override
  String get accountOpenSettings => 'Open settings';

  @override
  String get startupFailedTitle => 'Your planner could not be opened';

  @override
  String get startupFailedBody =>
      'Your data has not been changed. Restart the app to try again. If the problem continues, keep the app installed so your data stays safe.';

  @override
  String get welcomeTitle1 => 'Never forget what matters';

  @override
  String get welcomeBody1 =>
      'Reminders that fire on time, even offline, and one calm view of your day.';

  @override
  String get welcomeTitle2 => 'Routine and to-dos at a glance';

  @override
  String get welcomeBody2 =>
      'The fixed rhythm of your week and the things to get done always look different.';

  @override
  String get welcomeTitle3 => 'Private by design';

  @override
  String get welcomeBody3 =>
      'Everything stays on this phone in an encrypted database. No account needed.';

  @override
  String get welcomeContinueGuest => 'Continue as guest';

  @override
  String get welcomeAccountsLater =>
      'Accounts and sync arrive in a later version.';

  @override
  String get chooseModulesTitle => 'Choose your modules';

  @override
  String get chooseModulesBody =>
      'Turn on only what you want. You can change this any time in Settings.';

  @override
  String get moduleAlwaysOn => 'Always on';

  @override
  String get modulePlanner => 'Planner';

  @override
  String get moduleGoals => 'Goals';

  @override
  String get modulePlannerDescription =>
      'Routines, plans and to-dos, with reminders.';

  @override
  String get moduleGoalsDescription =>
      'Targets for what you check off, with progress you can see.';

  @override
  String get routineSetupTitle => 'Set up your routine';

  @override
  String get routineSetupBody =>
      'Add the fixed rhythm of your week first, so your schedule has a skeleton from day one.';

  @override
  String get routineSleep => 'Sleep';

  @override
  String get routineWork => 'Work';

  @override
  String get routineGym => 'Gym';

  @override
  String get routineLunch => 'Lunch';

  @override
  String get routineDaysEveryDay => 'Every day';

  @override
  String get routineDaysWeekdays => 'Weekdays';

  @override
  String get routineDaysMonWedFri => 'Mon, Wed, Fri';

  @override
  String routineTimeRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String get routineSetupFinish => 'Start planning';

  @override
  String get routineSetupSkip => 'Skip for now';

  @override
  String routineSetupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count routines',
      one: '1 routine',
      zero: 'Nothing selected',
    );
    return '$_temp0';
  }

  @override
  String get rangeWeek => 'Week';

  @override
  String get rangeMonth => 'Month';

  @override
  String get panelTimeline => 'Timeline';

  @override
  String get panelTodo => 'To-do';

  @override
  String get todayButton => 'Today';

  @override
  String get previousPeriod => 'Previous';

  @override
  String get nextPeriod => 'Next';

  @override
  String get routinesChip => 'Routines';

  @override
  String get todoScopeDay => 'Day';

  @override
  String get todoScopeMonth => 'Month';

  @override
  String get newPlan => 'New plan';

  @override
  String get keepOnePanel => 'Keep at least one panel open.';

  @override
  String get sectionOverdue => 'Overdue';

  @override
  String get sectionToday => 'Today';

  @override
  String get sectionAnytime => 'Anytime';

  @override
  String get sectionDone => 'Done';

  @override
  String get sectionMissed => 'Missed';

  @override
  String get sectionTodo => 'To-do';

  @override
  String get quickAddHintToday => 'Add an anytime to-do';

  @override
  String quickAddHintDay(String date) {
    return 'Add a to-do for $date';
  }

  @override
  String missedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'missed $count times',
      one: 'missed once',
    );
    return '$_temp0';
  }

  @override
  String get emptyTodoToday => 'Nothing to do. Enjoy the calm.';

  @override
  String get emptyTodoDay => 'Nothing planned for this day.';

  @override
  String get showCompleted => 'Show completed';

  @override
  String get monthTodoEmpty => 'No to-dos for the rest of this month.';

  @override
  String get monthTodoPast => 'This month has passed.';

  @override
  String get anytimeLabel => 'anytime';

  @override
  String get overdueLabel => 'overdue';

  @override
  String get dueToday => 'today';

  @override
  String get actionTomorrow => 'Tomorrow';

  @override
  String get actionPickDate => 'Pick a date';

  @override
  String get actionSkip => 'Skip this one';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionCheck => 'Check off';

  @override
  String get actionUncheck => 'Mark not done';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionMoveTomorrow => 'Move to tomorrow';

  @override
  String get actionMoveDate => 'Move to another day';

  @override
  String get timelineHint => 'Tap an empty slot to plan something.';

  @override
  String untilTime(String time) {
    return 'until $time';
  }

  @override
  String get fromPreviousDay => 'since yesterday';

  @override
  String get kindRoutine => 'Routine';

  @override
  String get kindPlan => 'Plan';

  @override
  String get notCheckable => 'Not checked off';

  @override
  String doneOn(String date) {
    return 'Done $date';
  }

  @override
  String skippedOn(String date) {
    return 'Skipped $date';
  }

  @override
  String streakCurrent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in a row',
      one: '1 in a row',
      zero: 'No streak yet',
    );
    return '$_temp0';
  }

  @override
  String streakBest(int count) {
    return 'Best $count';
  }

  @override
  String fromModule(String module) {
    return 'From $module';
  }

  @override
  String get scopeEditTitle => 'Change which events?';

  @override
  String get scopeDeleteTitle => 'Delete which events?';

  @override
  String get scopeThis => 'This event';

  @override
  String get scopeFollowing => 'This and following';

  @override
  String get scopeAll => 'All events';

  @override
  String get deletedSnack => 'Deleted. It stays in Trash for 30 days.';

  @override
  String movedSnack(String date) {
    return 'Moved to $date';
  }

  @override
  String get checkedSnack => 'Checked off';

  @override
  String get skippedSnack => 'Skipped';

  @override
  String get savedSnack => 'Saved';

  @override
  String get kindChangedSnack =>
      'Without a time and a repeat, this is now a Plan.';

  @override
  String get qTitle => 'What should we call it?';

  @override
  String get qTitleHint => 'Name';

  @override
  String get qDetails => 'Any details?';

  @override
  String get qDetailsHint => 'Notes, links, anything that helps';

  @override
  String get qWhen => 'When does it need to happen?';

  @override
  String get whenOnDay => 'On a specific day';

  @override
  String get whenAsap => 'As soon as I can';

  @override
  String get qDeadline => 'Is there a deadline?';

  @override
  String get deadlineNone => 'No deadline';

  @override
  String get deadlineToday => 'due today';

  @override
  String get deadlineTomorrow => 'by tomorrow';

  @override
  String deadlineBy(String date) {
    return 'by $date';
  }

  @override
  String get qRemindDeadline => 'Remind you every day until then?';

  @override
  String remindDailyAt(String time) {
    return 'Every day at $time';
  }

  @override
  String get reminderBodyDueToday => 'Due today';

  @override
  String get reminderBodyDueTomorrow => 'Due tomorrow';

  @override
  String reminderBodyDueOn(String date) {
    return 'Due $date';
  }

  @override
  String digestDeadline(String title, String deadline) {
    return '$title ($deadline)';
  }

  @override
  String get fieldDeadline => 'Deadline';

  @override
  String get qWhichDay => 'Which day?';

  @override
  String get chipThisWeekend => 'This weekend';

  @override
  String get chipNextWeek => 'Next week';

  @override
  String get chipPickDate => 'Pick a date';

  @override
  String get qTime => 'At what time?';

  @override
  String get timeAnyTime => 'Any time that day';

  @override
  String get timePick => 'Pick a time';

  @override
  String get qDuration => 'How long?';

  @override
  String get durationCustom => 'Custom';

  @override
  String get qRepeat => 'Does it repeat?';

  @override
  String get repeatOnce => 'Just once';

  @override
  String get repeatEveryDay => 'Every day';

  @override
  String get repeatWeekdays => 'Weekdays';

  @override
  String repeatWeeklyOn(String weekday) {
    return 'Every week on $weekday';
  }

  @override
  String repeatMonthlyOnDay(int day) {
    return 'Every month on day $day';
  }

  @override
  String get repeatCustom => 'Custom';

  @override
  String get qRoutineOrMust =>
      'Is this a routine activity, or something you must accomplish?';

  @override
  String get answerRoutine => 'A routine activity';

  @override
  String get answerRoutineHint => 'Part of the rhythm. Not checked off.';

  @override
  String get answerMust => 'Something I must accomplish';

  @override
  String get answerMustHint => 'Checked off each time.';

  @override
  String get qAttendOrDone =>
      'Is this something you attend, or something you must get done?';

  @override
  String get answerAttend => 'Something I attend';

  @override
  String get answerAttendHint => 'Like an appointment. Not checked off.';

  @override
  String get answerGetDone => 'Something I must get done';

  @override
  String get answerGetDoneHint => 'Checked off when finished.';

  @override
  String get qRemind => 'Remind you?';

  @override
  String get remindNone => 'No reminder';

  @override
  String get remindAtTime => 'At the time';

  @override
  String remindMinutesBefore(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min before',
      one: '1 min before',
    );
    return '$_temp0';
  }

  @override
  String remindHoursBefore(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours h before',
      one: '1 h before',
    );
    return '$_temp0';
  }

  @override
  String get remindMorning => 'The morning of';

  @override
  String get qImportance => 'How important is it?';

  @override
  String get importanceNormal => 'Normal';

  @override
  String get importanceHigh => 'High';

  @override
  String get skipToForm => 'Skip to form';

  @override
  String get reviewTitle => 'Review';

  @override
  String get newPlanTitle => 'New plan';

  @override
  String get editPlanTitle => 'Edit';

  @override
  String stepCounter(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get fieldTitle => 'Name';

  @override
  String get fieldDetails => 'Details';

  @override
  String get fieldDay => 'Day';

  @override
  String get fieldTime => 'Time';

  @override
  String get fieldDuration => 'Duration';

  @override
  String get fieldRepeat => 'Repeat';

  @override
  String get fieldKind => 'Kind';

  @override
  String get fieldCheckable => 'Checked off';

  @override
  String get fieldReminders => 'Reminders';

  @override
  String get fieldImportance => 'Importance';

  @override
  String get fieldTimeZone => 'Time zone';

  @override
  String get fieldTags => 'Tags';

  @override
  String get tagsHint => 'Add a tag and press Enter';

  @override
  String get noTime => 'Any time';

  @override
  String get addReminder => 'Add a reminder';

  @override
  String get timeModeFloating => 'Follows you';

  @override
  String get timeModeFloatingHint =>
      'Gym at 7:00 stays at 7:00 local time when you travel.';

  @override
  String timeModeFixed(String zone) {
    return 'Fixed to $zone';
  }

  @override
  String get timeModeFixedHint =>
      'Stays at the same moment in that time zone, like a call with someone abroad.';

  @override
  String get remindersLate => 'Reminders may arrive late on this phone.';

  @override
  String get reasonRoutine => 'It repeats at a set time';

  @override
  String get reasonKindByYou => 'You chose this';

  @override
  String get reasonNoDate => 'It has no date';

  @override
  String get reasonNoTime => 'It has no fixed time';

  @override
  String get reasonOnce => 'It happens once';

  @override
  String get reasonAfterDone => 'It repeats after you finish it';

  @override
  String get reasonCheckNoTime => 'It has no fixed time';

  @override
  String get reasonCheckMust => 'You must get it done';

  @override
  String get reasonCheckAttend => 'You attend it';

  @override
  String get reasonCheckRoutine => 'It\'s part of your routine';

  @override
  String get reasonCheckByYou => 'You chose this';

  @override
  String get reasonCheckAfterDone => 'The next date counts from each check-off';

  @override
  String get treatAsPlan => 'Treat as a Plan';

  @override
  String get treatAsRoutine => 'Treat as a Routine';

  @override
  String get useSuggestion => 'Use the suggestion';

  @override
  String get errTitle => 'Give it a name.';

  @override
  String get errTimeNeedsDate => 'A time needs a day.';

  @override
  String get errDuration =>
      'The duration must be between 1 minute and 24 hours.';

  @override
  String get errRepeatNeedsDate => 'A repeat needs a start day.';

  @override
  String get errRepeatEnd => 'The repeat must end on or after the start day.';

  @override
  String get errGap => 'Choose a gap between 1 and 366 days.';

  @override
  String get errWeekdays => 'Pick at least one weekday.';

  @override
  String get errZone => 'Pick a time zone.';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get repeatTitle => 'Repeat';

  @override
  String get repeatModeSchedule => 'On a schedule';

  @override
  String get repeatModeAfterDone => 'After I finish it';

  @override
  String get repeatEvery => 'Every';

  @override
  String unitDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String unitWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'weeks',
      one: 'week',
    );
    return '$_temp0';
  }

  @override
  String unitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'months',
      one: 'month',
    );
    return '$_temp0';
  }

  @override
  String unitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    return '$_temp0';
  }

  @override
  String get repeatOnDays => 'On';

  @override
  String repeatOnDay(int day) {
    return 'On day $day';
  }

  @override
  String repeatOnNth(String ordinal, String weekday) {
    return 'On the $ordinal $weekday';
  }

  @override
  String get repeatOnLastDay => 'On the last day';

  @override
  String get ordinalFirst => 'first';

  @override
  String get ordinalSecond => 'second';

  @override
  String get ordinalThird => 'third';

  @override
  String get ordinalFourth => 'fourth';

  @override
  String get ordinalLast => 'last';

  @override
  String get endsLabel => 'Ends';

  @override
  String get endsNever => 'Never';

  @override
  String get endsOnDate => 'On a date';

  @override
  String get endsAfterCount => 'After a number of times';

  @override
  String endsAfterTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'After $count times',
      one: 'After 1 time',
    );
    return '$_temp0';
  }

  @override
  String get afterDoneGap => 'Repeat this many days after I finish it';

  @override
  String get afterDoneWeeks => 'Use weeks';

  @override
  String summaryDaily(int interval) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String get summaryWeekdays => 'Every weekday';

  @override
  String summaryWeekly(int interval, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval weeks on $days',
      one: 'Every week on $days',
    );
    return '$_temp0';
  }

  @override
  String summaryMonthlyDay(int interval, int day) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval months on day $day',
      one: 'Every month on day $day',
    );
    return '$_temp0';
  }

  @override
  String summaryMonthlyNth(int interval, String ordinal, String weekday) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval months on the $ordinal $weekday',
      one: 'Every month on the $ordinal $weekday',
    );
    return '$_temp0';
  }

  @override
  String summaryMonthlyLastDay(int interval) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval months on the last day',
      one: 'Every month on the last day',
    );
    return '$_temp0';
  }

  @override
  String summaryYearlyDate(int interval, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval years on $date',
      one: 'Every year on $date',
    );
    return '$_temp0';
  }

  @override
  String summaryYearlyNth(
    int interval,
    String ordinal,
    String weekday,
    String month,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      interval,
      locale: localeName,
      other: 'Every $interval years on the $ordinal $weekday of $month',
      one: 'Every year on the $ordinal $weekday of $month',
    );
    return '$_temp0';
  }

  @override
  String summaryUntil(String rule, String date) {
    return '$rule, until $date';
  }

  @override
  String summaryCount(String rule, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: 'once',
    );
    return '$rule, $_temp0';
  }

  @override
  String summaryAfterDone(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days after you finish it',
      one: '1 day after you finish it',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionModules => 'Modules';

  @override
  String get sectionPlanner => 'Planner';

  @override
  String get weekStartsOn => 'Week starts on';

  @override
  String get startWithFullForm => 'Start with the full form';

  @override
  String get startWithFullFormBody =>
      'Skip the questions and open the form directly.';

  @override
  String get defaultReminder => 'Default reminder for timed plans';

  @override
  String get sectionReminders => 'Reminders on this phone';

  @override
  String get remindersToggle => 'Reminders';

  @override
  String get remindersToggleBody => 'Applies to this phone only.';

  @override
  String get digestToggle => 'Daily digest';

  @override
  String get digestToggleBody =>
      'One morning notification with today\'s plans, overdue items and anytime tasks.';

  @override
  String get morningTime => 'Morning time';

  @override
  String get morningTimeBody =>
      'Used by the digest and \"morning of\" reminders.';

  @override
  String get exactOn => 'Reminders arrive on time';

  @override
  String get exactOff => 'Reminders may arrive late';

  @override
  String get exactFix => 'Allow exact timing';

  @override
  String get notificationsOff => 'Notifications are off for Selfwright';

  @override
  String get notificationsFix => 'Turn on';

  @override
  String get batteryHint =>
      'If reminders still arrive late, exempt Selfwright from battery saving in your phone\'s settings.';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sectionSecurity => 'Privacy and security';

  @override
  String get appLockToggle => 'App lock';

  @override
  String get appLockBody =>
      'Ask for your fingerprint, face or device PIN when Selfwright opens.';

  @override
  String get appLockUnavailable =>
      'Set up a screen lock on this phone to use App lock.';

  @override
  String get sectionData => 'Your data';

  @override
  String get backupExport => 'Back up to a file';

  @override
  String get backupExportBody =>
      'A password-protected file for Files, Drive or iCloud.';

  @override
  String get backupImport => 'Restore from a backup';

  @override
  String get backupImportBody =>
      'Adds what\'s missing. Newer changes on this phone are kept.';

  @override
  String get exportJson => 'Export as JSON';

  @override
  String get exportCsv => 'Export plans as CSV';

  @override
  String get exportBody =>
      'Readable copies of your data. They are not encrypted.';

  @override
  String get trash => 'Trash';

  @override
  String get sectionAbout => 'About';

  @override
  String get aboutPrivacy =>
      'Your planner is stored in an encrypted database on this phone. Nothing leaves it unless you export it.';

  @override
  String get licenses => 'Open-source licences';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get backupPasswordTitle => 'Choose a backup password';

  @override
  String get backupPasswordBody =>
      'You\'ll need it to restore. It can\'t be recovered if you forget it.';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRepeat => 'Repeat the password';

  @override
  String get passwordTooShort => 'Use at least 12 characters.';

  @override
  String get passwordMismatch => 'The passwords don\'t match.';

  @override
  String get backupWorking => 'Encrypting your backup…';

  @override
  String get backupDone => 'Backup ready to save.';

  @override
  String get restorePasswordTitle => 'Enter the backup password';

  @override
  String get restoreWorking => 'Decrypting the backup…';

  @override
  String restoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restored $count records.',
      one: 'Restored 1 record.',
      zero: 'Nothing new in this backup.',
    );
    return '$_temp0';
  }

  @override
  String get restoreWrongPassword => 'Wrong password, or the file is damaged.';

  @override
  String get restoreUnsupported => 'This file isn\'t a Selfwright backup.';

  @override
  String get exportDone => 'Export ready to save.';

  @override
  String get backupNudgeTitle => 'Your plans live only on this phone';

  @override
  String get backupNudgeBody =>
      'Save a backup so a lost phone doesn\'t mean lost plans.';

  @override
  String get backupNudgeAction => 'Back up';

  @override
  String get backupNudgeLater => 'Later';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmpty => 'Trash is empty.';

  @override
  String get trashBody => 'Deleted plans stay here for 30 days.';

  @override
  String get trashRestore => 'Restore';

  @override
  String get trashDeleteForever => 'Delete forever';

  @override
  String trashDeletedOn(String date) {
    return 'Deleted $date';
  }

  @override
  String get trashRestored => 'Restored';

  @override
  String get lockedTitle => 'Selfwright is locked';

  @override
  String get unlockButton => 'Unlock';

  @override
  String get unlockReason => 'Unlock your planner';

  @override
  String get unlockFailed => 'Couldn\'t unlock. Try again.';

  @override
  String get notificationsDeniedSnack =>
      'Notifications are off, so reminders can\'t appear. You can turn them on in Settings.';

  @override
  String get exactExplainTitle => 'Allow on-time reminders?';

  @override
  String get exactExplainBody =>
      'Android asks for your permission before reminders can fire at the exact minute. Without it, they may arrive a few minutes late.';

  @override
  String get exactExplainAllow => 'Allow';

  @override
  String get exactExplainLater => 'Not now';

  @override
  String get notifChannelReminders => 'Reminders';

  @override
  String get notifChannelRemindersBody =>
      'Reminders for your plans and routines';

  @override
  String get notifChannelDigest => 'Daily digest';

  @override
  String get notifChannelDigestBody => 'A morning summary of your day';

  @override
  String get notifActionDone => 'Done';

  @override
  String get notifActionSnoozeHour => '1 hour';

  @override
  String get notifActionSnoozeMorning => 'Tomorrow';

  @override
  String reminderBodyAt(String time) {
    return 'At $time';
  }

  @override
  String reminderBodyIn(String time, int minutes) {
    return '$time, in $minutes min';
  }

  @override
  String reminderBodyInHours(String time, int hours) {
    return '$time, in $hours h';
  }

  @override
  String reminderBodyInHoursMinutes(String time, int hours, int minutes) {
    return '$time, in $hours h $minutes min';
  }

  @override
  String get reminderBodyToday => 'Today';

  @override
  String get reminderBodySnoozed => 'Snoozed reminder';

  @override
  String digestTitle(String date) {
    return 'Your day: $date';
  }

  @override
  String digestOverdue(String title) {
    return '$title (overdue)';
  }

  @override
  String digestMore(int count) {
    return '+$count more';
  }

  @override
  String get goalsTitle => 'Goals';

  @override
  String get goalsEmptyTitle => 'See your progress';

  @override
  String get goalsEmptyBody =>
      'Pick something you check off, like a run or a routine, and set a target.';

  @override
  String get newGoal => 'New goal';

  @override
  String get goalFreeLimitTitle => 'One active goal is free';

  @override
  String get goalFreeLimitBody =>
      'Unlimited and cross-module goals come with Empowered in a later version. Archive your current goal to start another.';

  @override
  String get goalOnTrack => 'On track';

  @override
  String get goalBehind => 'Behind';

  @override
  String get goalMet => 'Met';

  @override
  String get goalMissed => 'Missed';

  @override
  String get goalOver => 'Over the limit';

  @override
  String get goalWithin => 'Within the limit';

  @override
  String goalNotStarted(String date) {
    return 'Starts $date';
  }

  @override
  String get goalEnded => 'Ended';

  @override
  String goalLeftToReach(String count) {
    return '$count to go';
  }

  @override
  String goalLeftUnderLimit(String count) {
    return '$count left';
  }

  @override
  String goalProgress(String value, String target) {
    return '$value of $target';
  }

  @override
  String get periodToday => 'today';

  @override
  String get periodThisWeek => 'this week';

  @override
  String get periodThisMonth => 'this month';

  @override
  String get periodThisYear => 'this year';

  @override
  String periodByDate(String date) {
    return 'by $date';
  }

  @override
  String goalStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Met $count periods in a row',
      one: 'Met 1 period in a row',
      zero: 'No streak yet',
    );
    return '$_temp0';
  }

  @override
  String get goalWhatTitle => 'What do you want to track?';

  @override
  String get goalPickSeries => 'Tasks that repeat';

  @override
  String get goalPickSeriesHint =>
      'Pick one or more to see how often you show up';

  @override
  String goalSeriesNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continue with $count tasks',
      one: 'Continue with 1 task',
    );
    return '$_temp0';
  }

  @override
  String get goalAimTitle => 'Set your aim';

  @override
  String get goalAimBody =>
      'How many sessions do you want to make? Shorter months and other periods keep the same share.';

  @override
  String goalAimSessions(String period, String percent) {
    return 'sessions $period · $percent';
  }

  @override
  String goalAttendance(String percent) {
    return '$percent attendance';
  }

  @override
  String goalAim(String aim) {
    return 'Aim $aim';
  }

  @override
  String goalNoneDue(String aim) {
    return 'No sessions in this period · aim $aim';
  }

  @override
  String goalAttendanceNameDefault(String tasks, String aim) {
    return '$tasks: $aim attendance';
  }

  @override
  String get goalShowPeriod => 'Show on the card';

  @override
  String get goalTabWeek => 'Week';

  @override
  String get goalTabMonth => 'Month';

  @override
  String get goalTabYear => 'Year';

  @override
  String get goalTasks => 'Tasks';

  @override
  String get goalPickTag => 'Everything with a tag';

  @override
  String get goalPickAll => 'Everything you check off';

  @override
  String get goalNoRepeating =>
      'Add something that repeats first, like a run three times a week.';

  @override
  String get goalNoTags => 'No tags yet. Add tags to plans on the review card.';

  @override
  String get goalHowOftenTitle => 'Set the target';

  @override
  String get goalAtLeast => 'At least';

  @override
  String get goalAtMost => 'At most';

  @override
  String goalTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String get goalPeriodDay => 'a day';

  @override
  String get goalPeriodWeek => 'a week';

  @override
  String get goalPeriodMonth => 'a month';

  @override
  String get goalPeriodYear => 'a year';

  @override
  String get goalPeriodUntil => 'by a date';

  @override
  String get goalNameTitle => 'Name your goal';

  @override
  String goalNameDefault(String title, int count, String period) {
    return '$title: $count times $period';
  }

  @override
  String get goalEverything => 'Everything';

  @override
  String goalTagLabel(String tag) {
    return '#$tag';
  }

  @override
  String goalCheckinsOn(String title) {
    return 'Check-ins are now on for $title.';
  }

  @override
  String get goalArchive => 'Archive';

  @override
  String get goalDelete => 'Delete goal';

  @override
  String get goalHistory => 'Recent periods';

  @override
  String get goalSave => 'Save goal';

  @override
  String get goalArchived => 'Goal archived';

  @override
  String get goalMeasureCompletions => 'Check-offs';

  @override
  String get goalsSeeAll => 'Goals';

  @override
  String remindHoursMinutesBefore(int hours, int minutes) {
    return '$hours h $minutes min before';
  }

  @override
  String remindDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String remindOnDayAt(String time) {
    return 'On the day at $time';
  }

  @override
  String remindDayBeforeAt(String time) {
    return 'The day before at $time';
  }

  @override
  String remindDaysBeforeAt(int days, String time) {
    return '$days days before at $time';
  }

  @override
  String get reminderCustom => 'Custom';

  @override
  String get customReminderTitle => 'Custom reminder';

  @override
  String get customBeforeStart => 'Before it starts';

  @override
  String get customAtTime => 'At a time';

  @override
  String get customHowLongBefore => 'How long before?';

  @override
  String get customWhichDay => 'Which day?';

  @override
  String get customAtWhatTime => 'At what time?';

  @override
  String get customOnTheDay => 'On the day';

  @override
  String get customDayBefore => 'The day before';

  @override
  String get customDaysBefore => 'Days before';

  @override
  String get customTooFar => 'Choose up to 30 days ahead.';

  @override
  String get customAdd => 'Add reminder';

  @override
  String unitMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'minutes',
      one: 'minute',
    );
    return '$_temp0';
  }

  @override
  String unitHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hours',
      one: 'hour',
    );
    return '$_temp0';
  }

  @override
  String reminderBodyDayAt(String day, String time) {
    return '$day at $time';
  }

  @override
  String get panelLayout => 'Panel layout';

  @override
  String get panelLayoutBody =>
      'Automatic places the panels side by side on tablets and in landscape.';

  @override
  String get panelLayoutAutomatic => 'Automatic';

  @override
  String get panelLayoutStacked => 'Stacked';

  @override
  String get panelLayoutSideBySide => 'Side by side';

  @override
  String get quickAddHintShort => 'Add a to-do';
}
