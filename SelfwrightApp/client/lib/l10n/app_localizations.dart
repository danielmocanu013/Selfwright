import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Selfwright'**
  String get appTitle;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @noneValue.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noneValue;

  /// No description provided for @accountTooltip.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get accountTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @assistantTooltip.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantTooltip;

  /// No description provided for @moreModules.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreModules;

  /// No description provided for @syncGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest on this phone'**
  String get syncGuest;

  /// No description provided for @accountGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re using Selfwright as a guest'**
  String get accountGuestTitle;

  /// No description provided for @accountGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Your planner is stored in an encrypted database on this phone and works offline.'**
  String get accountGuestBody;

  /// No description provided for @accountSyncLater.
  ///
  /// In en, this message translates to:
  /// **'Accounts and encrypted sync come in a later version. Until then, keep a backup.'**
  String get accountSyncLater;

  /// No description provided for @accountBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get accountBackupNow;

  /// No description provided for @accountOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get accountOpenSettings;

  /// No description provided for @startupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your planner could not be opened'**
  String get startupFailedTitle;

  /// No description provided for @startupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your data has not been changed. Restart the app to try again. If the problem continues, keep the app installed so your data stays safe.'**
  String get startupFailedBody;

  /// No description provided for @welcomeTitle1.
  ///
  /// In en, this message translates to:
  /// **'Never forget what matters'**
  String get welcomeTitle1;

  /// No description provided for @welcomeBody1.
  ///
  /// In en, this message translates to:
  /// **'Reminders that fire on time, even offline, and one calm view of your day.'**
  String get welcomeBody1;

  /// No description provided for @welcomeTitle2.
  ///
  /// In en, this message translates to:
  /// **'Routine and to-dos at a glance'**
  String get welcomeTitle2;

  /// No description provided for @welcomeBody2.
  ///
  /// In en, this message translates to:
  /// **'The fixed rhythm of your week and the things to get done always look different.'**
  String get welcomeBody2;

  /// No description provided for @welcomeTitle3.
  ///
  /// In en, this message translates to:
  /// **'Private by design'**
  String get welcomeTitle3;

  /// No description provided for @welcomeBody3.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this phone in an encrypted database. No account needed.'**
  String get welcomeBody3;

  /// No description provided for @welcomeContinueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get welcomeContinueGuest;

  /// No description provided for @welcomeAccountsLater.
  ///
  /// In en, this message translates to:
  /// **'Accounts and sync arrive in a later version.'**
  String get welcomeAccountsLater;

  /// No description provided for @chooseModulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your modules'**
  String get chooseModulesTitle;

  /// No description provided for @chooseModulesBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on only what you want. You can change this any time in Settings.'**
  String get chooseModulesBody;

  /// No description provided for @moduleAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get moduleAlwaysOn;

  /// No description provided for @modulePlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get modulePlanner;

  /// No description provided for @moduleGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get moduleGoals;

  /// No description provided for @modulePlannerDescription.
  ///
  /// In en, this message translates to:
  /// **'Routines, plans and to-dos, with reminders.'**
  String get modulePlannerDescription;

  /// No description provided for @moduleGoalsDescription.
  ///
  /// In en, this message translates to:
  /// **'Targets for what you check off, with progress you can see.'**
  String get moduleGoalsDescription;

  /// No description provided for @routineSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your routine'**
  String get routineSetupTitle;

  /// No description provided for @routineSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Add the fixed rhythm of your week first, so your schedule has a skeleton from day one.'**
  String get routineSetupBody;

  /// No description provided for @routineSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get routineSleep;

  /// No description provided for @routineWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get routineWork;

  /// No description provided for @routineGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get routineGym;

  /// No description provided for @routineLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get routineLunch;

  /// No description provided for @routineDaysEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get routineDaysEveryDay;

  /// No description provided for @routineDaysWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get routineDaysWeekdays;

  /// No description provided for @routineDaysMonWedFri.
  ///
  /// In en, this message translates to:
  /// **'Mon, Wed, Fri'**
  String get routineDaysMonWedFri;

  /// No description provided for @routineTimeRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String routineTimeRange(String start, String end);

  /// No description provided for @routineSetupFinish.
  ///
  /// In en, this message translates to:
  /// **'Start planning'**
  String get routineSetupFinish;

  /// No description provided for @routineSetupSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get routineSetupSkip;

  /// No description provided for @routineSetupCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing selected} one{1 routine} other{{count} routines}}'**
  String routineSetupCount(int count);

  /// No description provided for @rangeWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get rangeWeek;

  /// No description provided for @rangeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get rangeMonth;

  /// No description provided for @panelTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get panelTimeline;

  /// No description provided for @panelTodo.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get panelTodo;

  /// No description provided for @todayButton.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayButton;

  /// No description provided for @previousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousPeriod;

  /// No description provided for @nextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextPeriod;

  /// No description provided for @routinesChip.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get routinesChip;

  /// No description provided for @todoScopeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get todoScopeDay;

  /// No description provided for @todoScopeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get todoScopeMonth;

  /// No description provided for @newPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get newPlan;

  /// No description provided for @keepOnePanel.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one panel open.'**
  String get keepOnePanel;

  /// No description provided for @sectionOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get sectionOverdue;

  /// No description provided for @sectionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get sectionToday;

  /// No description provided for @sectionAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get sectionAnytime;

  /// No description provided for @sectionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sectionDone;

  /// No description provided for @sectionMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get sectionMissed;

  /// No description provided for @sectionTodo.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get sectionTodo;

  /// No description provided for @quickAddHintToday.
  ///
  /// In en, this message translates to:
  /// **'Add an anytime to-do'**
  String get quickAddHintToday;

  /// No description provided for @quickAddHintDay.
  ///
  /// In en, this message translates to:
  /// **'Add a to-do for {date}'**
  String quickAddHintDay(String date);

  /// No description provided for @missedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{missed once} other{missed {count} times}}'**
  String missedCount(int count);

  /// No description provided for @emptyTodoToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. Enjoy the calm.'**
  String get emptyTodoToday;

  /// No description provided for @emptyTodoDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get emptyTodoDay;

  /// No description provided for @showCompleted.
  ///
  /// In en, this message translates to:
  /// **'Show completed'**
  String get showCompleted;

  /// No description provided for @monthTodoEmpty.
  ///
  /// In en, this message translates to:
  /// **'No to-dos for the rest of this month.'**
  String get monthTodoEmpty;

  /// No description provided for @monthTodoPast.
  ///
  /// In en, this message translates to:
  /// **'This month has passed.'**
  String get monthTodoPast;

  /// No description provided for @anytimeLabel.
  ///
  /// In en, this message translates to:
  /// **'anytime'**
  String get anytimeLabel;

  /// No description provided for @overdueLabel.
  ///
  /// In en, this message translates to:
  /// **'overdue'**
  String get overdueLabel;

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get dueToday;

  /// No description provided for @actionTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get actionTomorrow;

  /// No description provided for @actionPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get actionPickDate;

  /// No description provided for @actionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this one'**
  String get actionSkip;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionCheck.
  ///
  /// In en, this message translates to:
  /// **'Check off'**
  String get actionCheck;

  /// No description provided for @actionUncheck.
  ///
  /// In en, this message translates to:
  /// **'Mark not done'**
  String get actionUncheck;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionMoveTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Move to tomorrow'**
  String get actionMoveTomorrow;

  /// No description provided for @actionMoveDate.
  ///
  /// In en, this message translates to:
  /// **'Move to another day'**
  String get actionMoveDate;

  /// No description provided for @timelineHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an empty slot to plan something.'**
  String get timelineHint;

  /// No description provided for @untilTime.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String untilTime(String time);

  /// No description provided for @fromPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'since yesterday'**
  String get fromPreviousDay;

  /// No description provided for @kindRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get kindRoutine;

  /// No description provided for @kindPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get kindPlan;

  /// No description provided for @notCheckable.
  ///
  /// In en, this message translates to:
  /// **'Not checked off'**
  String get notCheckable;

  /// No description provided for @doneOn.
  ///
  /// In en, this message translates to:
  /// **'Done {date}'**
  String doneOn(String date);

  /// No description provided for @skippedOn.
  ///
  /// In en, this message translates to:
  /// **'Skipped {date}'**
  String skippedOn(String date);

  /// No description provided for @streakCurrent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No streak yet} one{1 in a row} other{{count} in a row}}'**
  String streakCurrent(int count);

  /// No description provided for @streakBest.
  ///
  /// In en, this message translates to:
  /// **'Best {count}'**
  String streakBest(int count);

  /// No description provided for @fromModule.
  ///
  /// In en, this message translates to:
  /// **'From {module}'**
  String fromModule(String module);

  /// No description provided for @scopeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change which events?'**
  String get scopeEditTitle;

  /// No description provided for @scopeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete which events?'**
  String get scopeDeleteTitle;

  /// No description provided for @scopeThis.
  ///
  /// In en, this message translates to:
  /// **'This event'**
  String get scopeThis;

  /// No description provided for @scopeFollowing.
  ///
  /// In en, this message translates to:
  /// **'This and following'**
  String get scopeFollowing;

  /// No description provided for @scopeAll.
  ///
  /// In en, this message translates to:
  /// **'All events'**
  String get scopeAll;

  /// No description provided for @deletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Deleted. It stays in Trash for 30 days.'**
  String get deletedSnack;

  /// No description provided for @movedSnack.
  ///
  /// In en, this message translates to:
  /// **'Moved to {date}'**
  String movedSnack(String date);

  /// No description provided for @checkedSnack.
  ///
  /// In en, this message translates to:
  /// **'Checked off'**
  String get checkedSnack;

  /// No description provided for @skippedSnack.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skippedSnack;

  /// No description provided for @savedSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedSnack;

  /// No description provided for @kindChangedSnack.
  ///
  /// In en, this message translates to:
  /// **'Without a time and a repeat, this is now a Plan.'**
  String get kindChangedSnack;

  /// No description provided for @qTitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call it?'**
  String get qTitle;

  /// No description provided for @qTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get qTitleHint;

  /// No description provided for @qDetails.
  ///
  /// In en, this message translates to:
  /// **'Any details?'**
  String get qDetails;

  /// No description provided for @qDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Notes, links, anything that helps'**
  String get qDetailsHint;

  /// No description provided for @qWhen.
  ///
  /// In en, this message translates to:
  /// **'When does it need to happen?'**
  String get qWhen;

  /// No description provided for @whenOnDay.
  ///
  /// In en, this message translates to:
  /// **'On a specific day'**
  String get whenOnDay;

  /// No description provided for @whenAsap.
  ///
  /// In en, this message translates to:
  /// **'As soon as I can'**
  String get whenAsap;

  /// No description provided for @qDeadline.
  ///
  /// In en, this message translates to:
  /// **'Is there a deadline?'**
  String get qDeadline;

  /// No description provided for @deadlineNone.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get deadlineNone;

  /// No description provided for @deadlineToday.
  ///
  /// In en, this message translates to:
  /// **'due today'**
  String get deadlineToday;

  /// No description provided for @deadlineTomorrow.
  ///
  /// In en, this message translates to:
  /// **'by tomorrow'**
  String get deadlineTomorrow;

  /// No description provided for @deadlineBy.
  ///
  /// In en, this message translates to:
  /// **'by {date}'**
  String deadlineBy(String date);

  /// No description provided for @qRemindDeadline.
  ///
  /// In en, this message translates to:
  /// **'Remind you every day until then?'**
  String get qRemindDeadline;

  /// No description provided for @remindDailyAt.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String remindDailyAt(String time);

  /// No description provided for @reminderBodyDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get reminderBodyDueToday;

  /// No description provided for @reminderBodyDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get reminderBodyDueTomorrow;

  /// No description provided for @reminderBodyDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String reminderBodyDueOn(String date);

  /// No description provided for @digestDeadline.
  ///
  /// In en, this message translates to:
  /// **'{title} ({deadline})'**
  String digestDeadline(String title, String deadline);

  /// No description provided for @fieldDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get fieldDeadline;

  /// No description provided for @qWhichDay.
  ///
  /// In en, this message translates to:
  /// **'Which day?'**
  String get qWhichDay;

  /// No description provided for @chipThisWeekend.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get chipThisWeekend;

  /// No description provided for @chipNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get chipNextWeek;

  /// No description provided for @chipPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get chipPickDate;

  /// No description provided for @qTime.
  ///
  /// In en, this message translates to:
  /// **'At what time?'**
  String get qTime;

  /// No description provided for @timeAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time that day'**
  String get timeAnyTime;

  /// No description provided for @timePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get timePick;

  /// No description provided for @qDuration.
  ///
  /// In en, this message translates to:
  /// **'How long?'**
  String get qDuration;

  /// No description provided for @durationCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get durationCustom;

  /// No description provided for @qRepeat.
  ///
  /// In en, this message translates to:
  /// **'Does it repeat?'**
  String get qRepeat;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Just once'**
  String get repeatOnce;

  /// No description provided for @repeatEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get repeatEveryDay;

  /// No description provided for @repeatWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get repeatWeekdays;

  /// No description provided for @repeatWeeklyOn.
  ///
  /// In en, this message translates to:
  /// **'Every week on {weekday}'**
  String repeatWeeklyOn(String weekday);

  /// No description provided for @repeatMonthlyOnDay.
  ///
  /// In en, this message translates to:
  /// **'Every month on day {day}'**
  String repeatMonthlyOnDay(int day);

  /// No description provided for @repeatCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get repeatCustom;

  /// No description provided for @qRoutineOrMust.
  ///
  /// In en, this message translates to:
  /// **'Is this a routine activity, or something you must accomplish?'**
  String get qRoutineOrMust;

  /// No description provided for @answerRoutine.
  ///
  /// In en, this message translates to:
  /// **'A routine activity'**
  String get answerRoutine;

  /// No description provided for @answerRoutineHint.
  ///
  /// In en, this message translates to:
  /// **'Part of the rhythm. Not checked off.'**
  String get answerRoutineHint;

  /// No description provided for @answerMust.
  ///
  /// In en, this message translates to:
  /// **'Something I must accomplish'**
  String get answerMust;

  /// No description provided for @answerMustHint.
  ///
  /// In en, this message translates to:
  /// **'Checked off each time.'**
  String get answerMustHint;

  /// No description provided for @qAttendOrDone.
  ///
  /// In en, this message translates to:
  /// **'Is this something you attend, or something you must get done?'**
  String get qAttendOrDone;

  /// No description provided for @answerAttend.
  ///
  /// In en, this message translates to:
  /// **'Something I attend'**
  String get answerAttend;

  /// No description provided for @answerAttendHint.
  ///
  /// In en, this message translates to:
  /// **'Like an appointment. Not checked off.'**
  String get answerAttendHint;

  /// No description provided for @answerGetDone.
  ///
  /// In en, this message translates to:
  /// **'Something I must get done'**
  String get answerGetDone;

  /// No description provided for @answerGetDoneHint.
  ///
  /// In en, this message translates to:
  /// **'Checked off when finished.'**
  String get answerGetDoneHint;

  /// No description provided for @qRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind you?'**
  String get qRemind;

  /// No description provided for @remindNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get remindNone;

  /// No description provided for @remindAtTime.
  ///
  /// In en, this message translates to:
  /// **'At the time'**
  String get remindAtTime;

  /// No description provided for @remindMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, one{1 min before} other{{minutes} min before}}'**
  String remindMinutesBefore(int minutes);

  /// No description provided for @remindHoursBefore.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, one{1 h before} other{{hours} h before}}'**
  String remindHoursBefore(int hours);

  /// No description provided for @remindMorning.
  ///
  /// In en, this message translates to:
  /// **'The morning of'**
  String get remindMorning;

  /// No description provided for @qImportance.
  ///
  /// In en, this message translates to:
  /// **'How important is it?'**
  String get qImportance;

  /// No description provided for @importanceNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get importanceNormal;

  /// No description provided for @importanceHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get importanceHigh;

  /// No description provided for @skipToForm.
  ///
  /// In en, this message translates to:
  /// **'Skip to form'**
  String get skipToForm;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @newPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get newPlanTitle;

  /// No description provided for @editPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editPlanTitle;

  /// No description provided for @stepCounter.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepCounter(int current, int total);

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldTitle;

  /// No description provided for @fieldDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get fieldDetails;

  /// No description provided for @fieldDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get fieldDay;

  /// No description provided for @fieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get fieldTime;

  /// No description provided for @fieldDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get fieldDuration;

  /// No description provided for @fieldRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get fieldRepeat;

  /// No description provided for @fieldKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get fieldKind;

  /// No description provided for @fieldCheckable.
  ///
  /// In en, this message translates to:
  /// **'Checked off'**
  String get fieldCheckable;

  /// No description provided for @fieldReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get fieldReminders;

  /// No description provided for @fieldImportance.
  ///
  /// In en, this message translates to:
  /// **'Importance'**
  String get fieldImportance;

  /// No description provided for @fieldTimeZone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get fieldTimeZone;

  /// No description provided for @fieldTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get fieldTags;

  /// No description provided for @tagsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a tag and press Enter'**
  String get tagsHint;

  /// No description provided for @noTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get noTime;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get addReminder;

  /// No description provided for @timeModeFloating.
  ///
  /// In en, this message translates to:
  /// **'Follows you'**
  String get timeModeFloating;

  /// No description provided for @timeModeFloatingHint.
  ///
  /// In en, this message translates to:
  /// **'Gym at 7:00 stays at 7:00 local time when you travel.'**
  String get timeModeFloatingHint;

  /// No description provided for @timeModeFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed to {zone}'**
  String timeModeFixed(String zone);

  /// No description provided for @timeModeFixedHint.
  ///
  /// In en, this message translates to:
  /// **'Stays at the same moment in that time zone, like a call with someone abroad.'**
  String get timeModeFixedHint;

  /// No description provided for @remindersLate.
  ///
  /// In en, this message translates to:
  /// **'Reminders may arrive late on this phone.'**
  String get remindersLate;

  /// No description provided for @reasonRoutine.
  ///
  /// In en, this message translates to:
  /// **'It repeats at a set time'**
  String get reasonRoutine;

  /// No description provided for @reasonKindByYou.
  ///
  /// In en, this message translates to:
  /// **'You chose this'**
  String get reasonKindByYou;

  /// No description provided for @reasonNoDate.
  ///
  /// In en, this message translates to:
  /// **'It has no date'**
  String get reasonNoDate;

  /// No description provided for @reasonNoTime.
  ///
  /// In en, this message translates to:
  /// **'It has no fixed time'**
  String get reasonNoTime;

  /// No description provided for @reasonOnce.
  ///
  /// In en, this message translates to:
  /// **'It happens once'**
  String get reasonOnce;

  /// No description provided for @reasonAfterDone.
  ///
  /// In en, this message translates to:
  /// **'It repeats after you finish it'**
  String get reasonAfterDone;

  /// No description provided for @reasonCheckNoTime.
  ///
  /// In en, this message translates to:
  /// **'It has no fixed time'**
  String get reasonCheckNoTime;

  /// No description provided for @reasonCheckMust.
  ///
  /// In en, this message translates to:
  /// **'You must get it done'**
  String get reasonCheckMust;

  /// No description provided for @reasonCheckAttend.
  ///
  /// In en, this message translates to:
  /// **'You attend it'**
  String get reasonCheckAttend;

  /// No description provided for @reasonCheckRoutine.
  ///
  /// In en, this message translates to:
  /// **'It\'s part of your routine'**
  String get reasonCheckRoutine;

  /// No description provided for @reasonCheckByYou.
  ///
  /// In en, this message translates to:
  /// **'You chose this'**
  String get reasonCheckByYou;

  /// No description provided for @reasonCheckAfterDone.
  ///
  /// In en, this message translates to:
  /// **'The next date counts from each check-off'**
  String get reasonCheckAfterDone;

  /// No description provided for @treatAsPlan.
  ///
  /// In en, this message translates to:
  /// **'Treat as a Plan'**
  String get treatAsPlan;

  /// No description provided for @treatAsRoutine.
  ///
  /// In en, this message translates to:
  /// **'Treat as a Routine'**
  String get treatAsRoutine;

  /// No description provided for @useSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use the suggestion'**
  String get useSuggestion;

  /// No description provided for @errTitle.
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get errTitle;

  /// No description provided for @errTimeNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'A time needs a day.'**
  String get errTimeNeedsDate;

  /// No description provided for @errDuration.
  ///
  /// In en, this message translates to:
  /// **'The duration must be between 1 minute and 24 hours.'**
  String get errDuration;

  /// No description provided for @errRepeatNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'A repeat needs a start day.'**
  String get errRepeatNeedsDate;

  /// No description provided for @errRepeatEnd.
  ///
  /// In en, this message translates to:
  /// **'The repeat must end on or after the start day.'**
  String get errRepeatEnd;

  /// No description provided for @errGap.
  ///
  /// In en, this message translates to:
  /// **'Choose a gap between 1 and 366 days.'**
  String get errGap;

  /// No description provided for @errWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one weekday.'**
  String get errWeekdays;

  /// No description provided for @errZone.
  ///
  /// In en, this message translates to:
  /// **'Pick a time zone.'**
  String get errZone;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @repeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatTitle;

  /// No description provided for @repeatModeSchedule.
  ///
  /// In en, this message translates to:
  /// **'On a schedule'**
  String get repeatModeSchedule;

  /// No description provided for @repeatModeAfterDone.
  ///
  /// In en, this message translates to:
  /// **'After I finish it'**
  String get repeatModeAfterDone;

  /// No description provided for @repeatEvery.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get repeatEvery;

  /// No description provided for @unitDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{day} other{days}}'**
  String unitDays(int count);

  /// No description provided for @unitWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{week} other{weeks}}'**
  String unitWeeks(int count);

  /// No description provided for @unitMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{month} other{months}}'**
  String unitMonths(int count);

  /// No description provided for @unitYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{year} other{years}}'**
  String unitYears(int count);

  /// No description provided for @repeatOnDays.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get repeatOnDays;

  /// No description provided for @repeatOnDay.
  ///
  /// In en, this message translates to:
  /// **'On day {day}'**
  String repeatOnDay(int day);

  /// No description provided for @repeatOnNth.
  ///
  /// In en, this message translates to:
  /// **'On the {ordinal} {weekday}'**
  String repeatOnNth(String ordinal, String weekday);

  /// No description provided for @repeatOnLastDay.
  ///
  /// In en, this message translates to:
  /// **'On the last day'**
  String get repeatOnLastDay;

  /// No description provided for @ordinalFirst.
  ///
  /// In en, this message translates to:
  /// **'first'**
  String get ordinalFirst;

  /// No description provided for @ordinalSecond.
  ///
  /// In en, this message translates to:
  /// **'second'**
  String get ordinalSecond;

  /// No description provided for @ordinalThird.
  ///
  /// In en, this message translates to:
  /// **'third'**
  String get ordinalThird;

  /// No description provided for @ordinalFourth.
  ///
  /// In en, this message translates to:
  /// **'fourth'**
  String get ordinalFourth;

  /// No description provided for @ordinalLast.
  ///
  /// In en, this message translates to:
  /// **'last'**
  String get ordinalLast;

  /// No description provided for @endsLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get endsLabel;

  /// No description provided for @endsNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get endsNever;

  /// No description provided for @endsOnDate.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get endsOnDate;

  /// No description provided for @endsAfterCount.
  ///
  /// In en, this message translates to:
  /// **'After a number of times'**
  String get endsAfterCount;

  /// No description provided for @endsAfterTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{After 1 time} other{After {count} times}}'**
  String endsAfterTimes(int count);

  /// No description provided for @afterDoneGap.
  ///
  /// In en, this message translates to:
  /// **'Repeat this many days after I finish it'**
  String get afterDoneGap;

  /// No description provided for @afterDoneWeeks.
  ///
  /// In en, this message translates to:
  /// **'Use weeks'**
  String get afterDoneWeeks;

  /// No description provided for @summaryDaily.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every day} other{Every {interval} days}}'**
  String summaryDaily(int interval);

  /// No description provided for @summaryWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get summaryWeekdays;

  /// No description provided for @summaryWeekly.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every week on {days}} other{Every {interval} weeks on {days}}}'**
  String summaryWeekly(int interval, String days);

  /// No description provided for @summaryMonthlyDay.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every month on day {day}} other{Every {interval} months on day {day}}}'**
  String summaryMonthlyDay(int interval, int day);

  /// No description provided for @summaryMonthlyNth.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every month on the {ordinal} {weekday}} other{Every {interval} months on the {ordinal} {weekday}}}'**
  String summaryMonthlyNth(int interval, String ordinal, String weekday);

  /// No description provided for @summaryMonthlyLastDay.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every month on the last day} other{Every {interval} months on the last day}}'**
  String summaryMonthlyLastDay(int interval);

  /// No description provided for @summaryYearlyDate.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every year on {date}} other{Every {interval} years on {date}}}'**
  String summaryYearlyDate(int interval, String date);

  /// No description provided for @summaryYearlyNth.
  ///
  /// In en, this message translates to:
  /// **'{interval, plural, =1{Every year on the {ordinal} {weekday} of {month}} other{Every {interval} years on the {ordinal} {weekday} of {month}}}'**
  String summaryYearlyNth(
    int interval,
    String ordinal,
    String weekday,
    String month,
  );

  /// No description provided for @summaryUntil.
  ///
  /// In en, this message translates to:
  /// **'{rule}, until {date}'**
  String summaryUntil(String rule, String date);

  /// No description provided for @summaryCount.
  ///
  /// In en, this message translates to:
  /// **'{rule}, {count, plural, one{once} other{{count} times}}'**
  String summaryCount(String rule, int count);

  /// No description provided for @summaryAfterDone.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day after you finish it} other{{days} days after you finish it}}'**
  String summaryAfterDone(int days);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sectionModules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get sectionModules;

  /// No description provided for @sectionPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get sectionPlanner;

  /// No description provided for @weekStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get weekStartsOn;

  /// No description provided for @startWithFullForm.
  ///
  /// In en, this message translates to:
  /// **'Start with the full form'**
  String get startWithFullForm;

  /// No description provided for @startWithFullFormBody.
  ///
  /// In en, this message translates to:
  /// **'Skip the questions and open the form directly.'**
  String get startWithFullFormBody;

  /// No description provided for @defaultReminder.
  ///
  /// In en, this message translates to:
  /// **'Default reminder for timed plans'**
  String get defaultReminder;

  /// No description provided for @sectionReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders on this phone'**
  String get sectionReminders;

  /// No description provided for @remindersToggle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersToggle;

  /// No description provided for @remindersToggleBody.
  ///
  /// In en, this message translates to:
  /// **'Applies to this phone only.'**
  String get remindersToggleBody;

  /// No description provided for @digestToggle.
  ///
  /// In en, this message translates to:
  /// **'Daily digest'**
  String get digestToggle;

  /// No description provided for @digestToggleBody.
  ///
  /// In en, this message translates to:
  /// **'One morning notification with today\'s plans, overdue items and anytime tasks.'**
  String get digestToggleBody;

  /// No description provided for @morningTime.
  ///
  /// In en, this message translates to:
  /// **'Morning time'**
  String get morningTime;

  /// No description provided for @morningTimeBody.
  ///
  /// In en, this message translates to:
  /// **'Used by the digest and \"morning of\" reminders.'**
  String get morningTimeBody;

  /// No description provided for @exactOn.
  ///
  /// In en, this message translates to:
  /// **'Reminders arrive on time'**
  String get exactOn;

  /// No description provided for @exactOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders may arrive late'**
  String get exactOff;

  /// No description provided for @exactFix.
  ///
  /// In en, this message translates to:
  /// **'Allow exact timing'**
  String get exactFix;

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Selfwright'**
  String get notificationsOff;

  /// No description provided for @notificationsFix.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get notificationsFix;

  /// No description provided for @batteryHint.
  ///
  /// In en, this message translates to:
  /// **'If reminders still arrive late, exempt Selfwright from battery saving in your phone\'s settings.'**
  String get batteryHint;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @sectionSecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy and security'**
  String get sectionSecurity;

  /// No description provided for @appLockToggle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockToggle;

  /// No description provided for @appLockBody.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint, face or device PIN when Selfwright opens.'**
  String get appLockBody;

  /// No description provided for @appLockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock on this phone to use App lock.'**
  String get appLockUnavailable;

  /// No description provided for @sectionData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get sectionData;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Back up to a file'**
  String get backupExport;

  /// No description provided for @backupExportBody.
  ///
  /// In en, this message translates to:
  /// **'A password-protected file for Files, Drive or iCloud.'**
  String get backupExportBody;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get backupImport;

  /// No description provided for @backupImportBody.
  ///
  /// In en, this message translates to:
  /// **'Adds what\'s missing. Newer changes on this phone are kept.'**
  String get backupImportBody;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export as JSON'**
  String get exportJson;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export plans as CSV'**
  String get exportCsv;

  /// No description provided for @exportBody.
  ///
  /// In en, this message translates to:
  /// **'Readable copies of your data. They are not encrypted.'**
  String get exportBody;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @sectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get sectionAbout;

  /// No description provided for @aboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your planner is stored in an encrypted database on this phone. Nothing leaves it unless you export it.'**
  String get aboutPrivacy;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licenses;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @backupPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup password'**
  String get backupPasswordTitle;

  /// No description provided for @backupPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need it to restore. It can\'t be recovered if you forget it.'**
  String get backupPasswordBody;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat the password'**
  String get passwordRepeat;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get passwordMismatch;

  /// No description provided for @backupWorking.
  ///
  /// In en, this message translates to:
  /// **'Encrypting your backup…'**
  String get backupWorking;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup ready to save.'**
  String get backupDone;

  /// No description provided for @restorePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the backup password'**
  String get restorePasswordTitle;

  /// No description provided for @restoreWorking.
  ///
  /// In en, this message translates to:
  /// **'Decrypting the backup…'**
  String get restoreWorking;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing new in this backup.} one{Restored 1 record.} other{Restored {count} records.}}'**
  String restoreDone(int count);

  /// No description provided for @restoreWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password, or the file is damaged.'**
  String get restoreWrongPassword;

  /// No description provided for @restoreUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a Selfwright backup.'**
  String get restoreUnsupported;

  /// No description provided for @exportDone.
  ///
  /// In en, this message translates to:
  /// **'Export ready to save.'**
  String get exportDone;

  /// No description provided for @backupNudgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plans live only on this phone'**
  String get backupNudgeTitle;

  /// No description provided for @backupNudgeBody.
  ///
  /// In en, this message translates to:
  /// **'Save a backup so a lost phone doesn\'t mean lost plans.'**
  String get backupNudgeBody;

  /// No description provided for @backupNudgeAction.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get backupNudgeAction;

  /// No description provided for @backupNudgeLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get backupNudgeLater;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty.'**
  String get trashEmpty;

  /// No description provided for @trashBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted plans stay here for 30 days.'**
  String get trashBody;

  /// No description provided for @trashRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// No description provided for @trashDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get trashDeleteForever;

  /// No description provided for @trashDeletedOn.
  ///
  /// In en, this message translates to:
  /// **'Deleted {date}'**
  String trashDeletedOn(String date);

  /// No description provided for @trashRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get trashRestored;

  /// No description provided for @lockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Selfwright is locked'**
  String get lockedTitle;

  /// No description provided for @unlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockButton;

  /// No description provided for @unlockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock your planner'**
  String get unlockReason;

  /// No description provided for @unlockFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unlock. Try again.'**
  String get unlockFailed;

  /// No description provided for @notificationsDeniedSnack.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off, so reminders can\'t appear. You can turn them on in Settings.'**
  String get notificationsDeniedSnack;

  /// No description provided for @exactExplainTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow on-time reminders?'**
  String get exactExplainTitle;

  /// No description provided for @exactExplainBody.
  ///
  /// In en, this message translates to:
  /// **'Android asks for your permission before reminders can fire at the exact minute. Without it, they may arrive a few minutes late.'**
  String get exactExplainBody;

  /// No description provided for @exactExplainAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get exactExplainAllow;

  /// No description provided for @exactExplainLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get exactExplainLater;

  /// No description provided for @notifChannelReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifChannelReminders;

  /// No description provided for @notifChannelRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Reminders for your plans and routines'**
  String get notifChannelRemindersBody;

  /// No description provided for @notifChannelDigest.
  ///
  /// In en, this message translates to:
  /// **'Daily digest'**
  String get notifChannelDigest;

  /// No description provided for @notifChannelDigestBody.
  ///
  /// In en, this message translates to:
  /// **'A morning summary of your day'**
  String get notifChannelDigestBody;

  /// No description provided for @notifActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notifActionDone;

  /// No description provided for @notifActionSnoozeHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get notifActionSnoozeHour;

  /// No description provided for @notifActionSnoozeMorning.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get notifActionSnoozeMorning;

  /// No description provided for @reminderBodyAt.
  ///
  /// In en, this message translates to:
  /// **'At {time}'**
  String reminderBodyAt(String time);

  /// No description provided for @reminderBodyIn.
  ///
  /// In en, this message translates to:
  /// **'{time}, in {minutes} min'**
  String reminderBodyIn(String time, int minutes);

  /// No description provided for @reminderBodyInHours.
  ///
  /// In en, this message translates to:
  /// **'{time}, in {hours} h'**
  String reminderBodyInHours(String time, int hours);

  /// No description provided for @reminderBodyInHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{time}, in {hours} h {minutes} min'**
  String reminderBodyInHoursMinutes(String time, int hours, int minutes);

  /// No description provided for @reminderBodyToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reminderBodyToday;

  /// No description provided for @reminderBodySnoozed.
  ///
  /// In en, this message translates to:
  /// **'Snoozed reminder'**
  String get reminderBodySnoozed;

  /// No description provided for @digestTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day: {date}'**
  String digestTitle(String date);

  /// No description provided for @digestOverdue.
  ///
  /// In en, this message translates to:
  /// **'{title} (overdue)'**
  String digestOverdue(String title);

  /// No description provided for @digestMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String digestMore(int count);

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsTitle;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'See your progress'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick something you check off, like a run or a routine, and set a target.'**
  String get goalsEmptyBody;

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newGoal;

  /// No description provided for @goalFreeLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'One active goal is free'**
  String get goalFreeLimitTitle;

  /// No description provided for @goalFreeLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Unlimited and cross-module goals come with Empowered in a later version. Archive your current goal to start another.'**
  String get goalFreeLimitBody;

  /// No description provided for @goalOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get goalOnTrack;

  /// No description provided for @goalBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind'**
  String get goalBehind;

  /// No description provided for @goalMet.
  ///
  /// In en, this message translates to:
  /// **'Met'**
  String get goalMet;

  /// No description provided for @goalMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get goalMissed;

  /// No description provided for @goalOver.
  ///
  /// In en, this message translates to:
  /// **'Over the limit'**
  String get goalOver;

  /// No description provided for @goalWithin.
  ///
  /// In en, this message translates to:
  /// **'Within the limit'**
  String get goalWithin;

  /// No description provided for @goalNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String goalNotStarted(String date);

  /// No description provided for @goalEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get goalEnded;

  /// No description provided for @goalLeftToReach.
  ///
  /// In en, this message translates to:
  /// **'{count} to go'**
  String goalLeftToReach(String count);

  /// No description provided for @goalLeftUnderLimit.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String goalLeftUnderLimit(String count);

  /// No description provided for @goalProgress.
  ///
  /// In en, this message translates to:
  /// **'{value} of {target}'**
  String goalProgress(String value, String target);

  /// No description provided for @periodToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get periodToday;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'this week'**
  String get periodThisWeek;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'this month'**
  String get periodThisMonth;

  /// No description provided for @periodThisYear.
  ///
  /// In en, this message translates to:
  /// **'this year'**
  String get periodThisYear;

  /// No description provided for @periodByDate.
  ///
  /// In en, this message translates to:
  /// **'by {date}'**
  String periodByDate(String date);

  /// No description provided for @goalStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No streak yet} one{Met 1 period in a row} other{Met {count} periods in a row}}'**
  String goalStreak(int count);

  /// No description provided for @goalWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you want to track?'**
  String get goalWhatTitle;

  /// No description provided for @goalPickSeries.
  ///
  /// In en, this message translates to:
  /// **'Tasks that repeat'**
  String get goalPickSeries;

  /// No description provided for @goalPickSeriesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more to see how often you show up'**
  String get goalPickSeriesHint;

  /// No description provided for @goalSeriesNext.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Continue with 1 task} other{Continue with {count} tasks}}'**
  String goalSeriesNext(int count);

  /// No description provided for @goalAimTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your aim'**
  String get goalAimTitle;

  /// No description provided for @goalAimBody.
  ///
  /// In en, this message translates to:
  /// **'How many sessions do you want to make? Shorter months and other periods keep the same share.'**
  String get goalAimBody;

  /// No description provided for @goalAimSessions.
  ///
  /// In en, this message translates to:
  /// **'sessions {period} · {percent}'**
  String goalAimSessions(String period, String percent);

  /// No description provided for @goalAttendance.
  ///
  /// In en, this message translates to:
  /// **'{percent} attendance'**
  String goalAttendance(String percent);

  /// No description provided for @goalAim.
  ///
  /// In en, this message translates to:
  /// **'Aim {aim}'**
  String goalAim(String aim);

  /// No description provided for @goalNoneDue.
  ///
  /// In en, this message translates to:
  /// **'No sessions in this period · aim {aim}'**
  String goalNoneDue(String aim);

  /// No description provided for @goalAttendanceNameDefault.
  ///
  /// In en, this message translates to:
  /// **'{tasks}: {aim} attendance'**
  String goalAttendanceNameDefault(String tasks, String aim);

  /// No description provided for @goalShowPeriod.
  ///
  /// In en, this message translates to:
  /// **'Show on the card'**
  String get goalShowPeriod;

  /// No description provided for @goalTabWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get goalTabWeek;

  /// No description provided for @goalTabMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get goalTabMonth;

  /// No description provided for @goalTabYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get goalTabYear;

  /// No description provided for @goalTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get goalTasks;

  /// No description provided for @goalPickTag.
  ///
  /// In en, this message translates to:
  /// **'Everything with a tag'**
  String get goalPickTag;

  /// No description provided for @goalPickAll.
  ///
  /// In en, this message translates to:
  /// **'Everything you check off'**
  String get goalPickAll;

  /// No description provided for @goalNoRepeating.
  ///
  /// In en, this message translates to:
  /// **'Add something that repeats first, like a run three times a week.'**
  String get goalNoRepeating;

  /// No description provided for @goalNoTags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Add tags to plans on the review card.'**
  String get goalNoTags;

  /// No description provided for @goalHowOftenTitle.
  ///
  /// In en, this message translates to:
  /// **'Set the target'**
  String get goalHowOftenTitle;

  /// No description provided for @goalAtLeast.
  ///
  /// In en, this message translates to:
  /// **'At least'**
  String get goalAtLeast;

  /// No description provided for @goalAtMost.
  ///
  /// In en, this message translates to:
  /// **'At most'**
  String get goalAtMost;

  /// No description provided for @goalTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 time} other{{count} times}}'**
  String goalTimes(int count);

  /// No description provided for @goalPeriodDay.
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get goalPeriodDay;

  /// No description provided for @goalPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'a week'**
  String get goalPeriodWeek;

  /// No description provided for @goalPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'a month'**
  String get goalPeriodMonth;

  /// No description provided for @goalPeriodYear.
  ///
  /// In en, this message translates to:
  /// **'a year'**
  String get goalPeriodYear;

  /// No description provided for @goalPeriodUntil.
  ///
  /// In en, this message translates to:
  /// **'by a date'**
  String get goalPeriodUntil;

  /// No description provided for @goalNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your goal'**
  String get goalNameTitle;

  /// No description provided for @goalNameDefault.
  ///
  /// In en, this message translates to:
  /// **'{title}: {count} times {period}'**
  String goalNameDefault(String title, int count, String period);

  /// No description provided for @goalEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get goalEverything;

  /// No description provided for @goalTagLabel.
  ///
  /// In en, this message translates to:
  /// **'#{tag}'**
  String goalTagLabel(String tag);

  /// No description provided for @goalCheckinsOn.
  ///
  /// In en, this message translates to:
  /// **'Check-ins are now on for {title}.'**
  String goalCheckinsOn(String title);

  /// No description provided for @goalArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get goalArchive;

  /// No description provided for @goalDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get goalDelete;

  /// No description provided for @goalHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent periods'**
  String get goalHistory;

  /// No description provided for @goalSave.
  ///
  /// In en, this message translates to:
  /// **'Save goal'**
  String get goalSave;

  /// No description provided for @goalArchived.
  ///
  /// In en, this message translates to:
  /// **'Goal archived'**
  String get goalArchived;

  /// No description provided for @goalMeasureCompletions.
  ///
  /// In en, this message translates to:
  /// **'Check-offs'**
  String get goalMeasureCompletions;

  /// No description provided for @goalsSeeAll.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsSeeAll;

  /// No description provided for @remindHoursMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min before'**
  String remindHoursMinutesBefore(int hours, int minutes);

  /// No description provided for @remindDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day before} other{{days} days before}}'**
  String remindDaysBefore(int days);

  /// No description provided for @remindOnDayAt.
  ///
  /// In en, this message translates to:
  /// **'On the day at {time}'**
  String remindOnDayAt(String time);

  /// No description provided for @remindDayBeforeAt.
  ///
  /// In en, this message translates to:
  /// **'The day before at {time}'**
  String remindDayBeforeAt(String time);

  /// No description provided for @remindDaysBeforeAt.
  ///
  /// In en, this message translates to:
  /// **'{days} days before at {time}'**
  String remindDaysBeforeAt(int days, String time);

  /// No description provided for @reminderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reminderCustom;

  /// No description provided for @customReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom reminder'**
  String get customReminderTitle;

  /// No description provided for @customBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Before it starts'**
  String get customBeforeStart;

  /// No description provided for @customAtTime.
  ///
  /// In en, this message translates to:
  /// **'At a time'**
  String get customAtTime;

  /// No description provided for @customHowLongBefore.
  ///
  /// In en, this message translates to:
  /// **'How long before?'**
  String get customHowLongBefore;

  /// No description provided for @customWhichDay.
  ///
  /// In en, this message translates to:
  /// **'Which day?'**
  String get customWhichDay;

  /// No description provided for @customAtWhatTime.
  ///
  /// In en, this message translates to:
  /// **'At what time?'**
  String get customAtWhatTime;

  /// No description provided for @customOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get customOnTheDay;

  /// No description provided for @customDayBefore.
  ///
  /// In en, this message translates to:
  /// **'The day before'**
  String get customDayBefore;

  /// No description provided for @customDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'Days before'**
  String get customDaysBefore;

  /// No description provided for @customTooFar.
  ///
  /// In en, this message translates to:
  /// **'Choose up to 30 days ahead.'**
  String get customTooFar;

  /// No description provided for @customAdd.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get customAdd;

  /// No description provided for @unitMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{minute} other{minutes}}'**
  String unitMinutes(int count);

  /// No description provided for @unitHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{hour} other{hours}}'**
  String unitHours(int count);

  /// No description provided for @reminderBodyDayAt.
  ///
  /// In en, this message translates to:
  /// **'{day} at {time}'**
  String reminderBodyDayAt(String day, String time);

  /// No description provided for @panelLayout.
  ///
  /// In en, this message translates to:
  /// **'Panel layout'**
  String get panelLayout;

  /// No description provided for @panelLayoutBody.
  ///
  /// In en, this message translates to:
  /// **'Automatic places the panels side by side on tablets and in landscape.'**
  String get panelLayoutBody;

  /// No description provided for @panelLayoutAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get panelLayoutAutomatic;

  /// No description provided for @panelLayoutStacked.
  ///
  /// In en, this message translates to:
  /// **'Stacked'**
  String get panelLayoutStacked;

  /// No description provided for @panelLayoutSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Side by side'**
  String get panelLayoutSideBySide;

  /// No description provided for @quickAddHintShort.
  ///
  /// In en, this message translates to:
  /// **'Add a to-do'**
  String get quickAddHintShort;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
