// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get trackers => 'Trackers';

  @override
  String get noTrackers => 'No trackers yet.';

  @override
  String get addTracker => 'Add tracker';

  @override
  String todayTotal(String amount) {
    return 'Today · $amount';
  }

  @override
  String get addEntry => 'Add entry';

  @override
  String addEntryFor(String tracker) {
    return 'Add entry for $tracker';
  }

  @override
  String get recentEntries => 'Recent entries';

  @override
  String get currentTotal => 'Today\'s total';

  @override
  String get dailyGoal => 'Daily goal';

  @override
  String get addGoal => 'Add goal';

  @override
  String get goalProgress => 'Daily goal progress';

  @override
  String get goalReached => 'Goal reached';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get removeGoal => 'Remove goal';

  @override
  String get history => 'Entry history';

  @override
  String get noEntries => 'No entries yet.';

  @override
  String get entryActions => 'Entry options';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get defaultUnit => 'count';

  @override
  String get create => 'Create';

  @override
  String get trackerName => 'Tracker name';

  @override
  String get missingName => 'Enter a tracker name.';

  @override
  String get unit => 'Unit';

  @override
  String get missingUnit => 'Enter a unit.';

  @override
  String get amount => 'Value';

  @override
  String get editEntry => 'Edit entry';

  @override
  String get confirmDelete => 'Delete this entry?';

  @override
  String get deleteEntry => 'Delete entry';

  @override
  String get deleteEffect => 'This entry will be removed from the daily total.';

  @override
  String get dailyMinimum => 'Daily minimum';

  @override
  String get save => 'Save';

  @override
  String get saving => 'Saving…';

  @override
  String get invalidAmount =>
      'Enter a positive value with up to two decimal places.';

  @override
  String get removeGoalFailed => 'Could not remove the goal. Try again.';

  @override
  String get entryMissing => 'This entry was deleted in another session.';

  @override
  String get localOpenFailed => 'Could not open local data.';

  @override
  String get retry => 'Try again';

  @override
  String get saveFailed => 'Could not save locally. Try again.';

  @override
  String get cancel => 'Cancel';

  @override
  String get account => 'Account';

  @override
  String get signOut => 'Sign out';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get email => 'Email address';

  @override
  String get sendSignInCode => 'Send sign-in code';

  @override
  String get emailCodeHint => 'Enter the code from your email.';

  @override
  String get emailCode => 'Email code';

  @override
  String get verifySignInCode => 'Verify code';

  @override
  String get resendSignInCode => 'Send another code';

  @override
  String get waitToResendCode =>
      'Wait a minute before requesting another code.';

  @override
  String get changeSignInEmail => 'Change email';

  @override
  String get openLocalData => 'Open local records';

  @override
  String get accountActionFailed =>
      'Could not complete the account action. Check the details and try again.';

  @override
  String get decimalSeparator => '.';

  @override
  String get chooseTemplate => 'Choose a template';

  @override
  String get startWithTemplate => 'Start with a template';

  @override
  String get metricsSection => 'Metrics';

  @override
  String get addMetric => 'Add metric';

  @override
  String get removeMetric => 'Remove metric';

  @override
  String get metricLabel => 'Metric label';

  @override
  String get missingMetricLabel => 'Enter a metric label.';

  @override
  String get metricType => 'Metric type';

  @override
  String get requiredMetric => 'Required';

  @override
  String get categoryOptionsLabel => 'Options (comma-separated)';

  @override
  String get missingCategoryOptions => 'Enter at least one option.';

  @override
  String get sensitiveTracker => 'Sensitive / personal only';

  @override
  String get sensitiveBadge => 'Private';

  @override
  String get quickIncrement => '+1';

  @override
  String quickIncrementFor(String tracker) {
    return 'Add +1 for $tracker';
  }

  @override
  String get entryDateTime => 'Entry time';

  @override
  String get entryNote => 'Note';

  @override
  String get addNote => 'Add note';

  @override
  String sourceReadonly(String source) {
    return 'Source: $source';
  }

  @override
  String get sourceManual => 'Manual';

  @override
  String get sourceTimer => 'Timer';

  @override
  String get sourceImportCsv => 'CSV import';

  @override
  String get sourceDevice => 'Device';

  @override
  String get sourceExternal => 'External';

  @override
  String get archiveTracker => 'Archive tracker';

  @override
  String get unarchiveTracker => 'Unarchive tracker';

  @override
  String archivedTrackers(int count) {
    return 'Archived ($count)';
  }

  @override
  String get invalidTypedValue => 'Enter a valid value.';

  @override
  String get missingRequiredValue => 'This metric is required.';

  @override
  String get selectOption => 'Choose an option';

  @override
  String get selectDateTime => 'Choose date and time';

  @override
  String get clearSelection => 'Clear';

  @override
  String get booleanYes => 'Yes';

  @override
  String get booleanNo => 'No';

  @override
  String get kindNumber => 'Number';

  @override
  String get kindCounter => 'Counter';

  @override
  String get kindDuration => 'Duration (s)';

  @override
  String get kindDistance => 'Distance (m)';

  @override
  String get kindMass => 'Mass (g)';

  @override
  String get kindEnergy => 'Energy (kcal)';

  @override
  String get kindBoolean => 'Yes / No';

  @override
  String get kindCategory => 'Category';

  @override
  String get kindText => 'Text';

  @override
  String get kindDatetime => 'Date / Time';

  @override
  String get latestEntry => 'Latest entry';

  @override
  String get timerTitle => 'Timer';

  @override
  String get timerStart => 'Start';

  @override
  String get timerPause => 'Pause';

  @override
  String get timerResume => 'Resume';

  @override
  String get timerFinish => 'Finish';

  @override
  String get timerDiscard => 'Discard';

  @override
  String get timerRunning => 'Running';

  @override
  String get timerPaused => 'Paused';

  @override
  String get timerClockDriftWarning =>
      'Clock change detected. Confirm or adjust the duration.';

  @override
  String get timerReviewDuration => 'Adjust timer duration';

  @override
  String get timerDurationSeconds => 'Duration (seconds)';

  @override
  String get groups => 'Groups';

  @override
  String get noGroups => 'No groups yet.';

  @override
  String get groupsSubtitle =>
      'Create a group for shared hobbies and goals, or join with an invite code.';

  @override
  String get createGroup => 'Create group';

  @override
  String get joinWithCode => 'Join with code';

  @override
  String get trySampleHobbyGroup => 'Try sample hobby group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupDescription => 'Description (optional)';

  @override
  String get missingGroupName => 'Enter a group name.';

  @override
  String get copyInviteLink => 'Create and copy invite link';

  @override
  String get inviteFailed => 'Could not copy invite link.';

  @override
  String get inviteCode => 'Invite code';

  @override
  String get invalidInviteCode => 'No matching invite code found.';

  @override
  String groupSummary(int members, int trackers) {
    return '$members members · $trackers shared trackers';
  }

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleMember => 'Member';

  @override
  String get sharedTrackersTab => 'Shared Trackers';

  @override
  String get groupFeedTab => 'Feed';

  @override
  String get leaderboardTab => 'Leaderboard';

  @override
  String get membersTab => 'Members';

  @override
  String get addGroupTracker => 'Add shared tracker';

  @override
  String pooledTotal(String amount) {
    return 'Group total: $amount';
  }

  @override
  String pooledGoal(String current, String target) {
    return 'Group goal: $current / $target';
  }

  @override
  String get pooledGoalOptional => 'Group goal (optional)';

  @override
  String get joinTracker => 'Join';

  @override
  String get joinedTracker => 'Joined';

  @override
  String get addContribution => 'Add contribution';

  @override
  String get competitionSwitch => 'Enable leaderboard';

  @override
  String get competitionDisabled =>
      'Leaderboard is disabled for this tracker. Group admins can enable it.';

  @override
  String get leaderboardOptIn => 'Show me on leaderboard';

  @override
  String get criterionTotal => 'Total';

  @override
  String get criterionFrequency => 'Frequency';

  @override
  String get criterionConsistency => 'Consistency';

  @override
  String activeDaysCount(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get noFeedEvents => 'No shared activity yet.';

  @override
  String get revokeShare => 'Unshare';

  @override
  String get shareToGroups => 'Share to groups';

  @override
  String get leaveGroup => 'Leave group';

  @override
  String get ownerCannotLeave =>
      'Owner must transfer ownership before leaving.';

  @override
  String inviteCodeLabel(String code) {
    return 'Invite: $code';
  }

  @override
  String get navPersonal => 'Feed';

  @override
  String get readyGroupTemplates => 'Ready group templates';

  @override
  String get showMemberBreakdown => 'Show member breakdown';

  @override
  String groupGoalCompletedBanner(String tracker) {
    return 'Group goal completed: $tracker';
  }

  @override
  String get gentleNudge => 'Gentle nudge';

  @override
  String get nudgedToday => 'Nudged today';

  @override
  String get muteNudges => 'Mute nudges';

  @override
  String nudgeSent(String member) {
    return 'Sent a gentle nudge to $member.';
  }

  @override
  String get focusModeStopwatch => 'Stopwatch';

  @override
  String get focusModePomodoro25 => 'Pomodoro 25m';

  @override
  String get focusModePomodoro50 => 'Focus 50m';

  @override
  String get topicTagLabel => 'Topic tag (optional)';

  @override
  String get recoveredSessionBanner => 'Unfinished session recovered';

  @override
  String get insightsTitle => 'Insights & Streak';

  @override
  String currentStreakLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Current streak: $_temp0';
  }

  @override
  String longestStreakLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Longest streak: $_temp0';
  }

  @override
  String personalRecordLabel(String value) {
    return 'Personal record: $value';
  }

  @override
  String productiveDayLabel(String day, String avg) {
    return 'Most productive: $day (avg $avg)';
  }

  @override
  String get last28DaysLabel => 'Last 28 days';

  @override
  String get weekdayMon => 'Monday';

  @override
  String get weekdayTue => 'Tuesday';

  @override
  String get weekdayWed => 'Wednesday';

  @override
  String get weekdayThu => 'Thursday';

  @override
  String get weekdayFri => 'Friday';

  @override
  String get weekdaySat => 'Saturday';

  @override
  String get weekdaySun => 'Sunday';

  @override
  String milestoneBadgeDays(int days) {
    return '$days-day badge';
  }

  @override
  String get challengesTab => 'Challenges';

  @override
  String get createChallenge => 'Create challenge';

  @override
  String get challengeTitleLabel => 'Challenge title';

  @override
  String get challengeTargetLabel => 'Target total';

  @override
  String get challengeTimerOnly => 'Timer entries only';

  @override
  String get challengeShowRanking => 'Show ranking (off = Finishers list)';

  @override
  String get challengeFinishersMode => 'Finishers list';

  @override
  String get challengeCompletedBadge => 'Completed';

  @override
  String get challengeUnderReview => 'Under review';

  @override
  String get joinChallenge => 'Join';

  @override
  String get leaveChallenge => 'Leave';

  @override
  String get noChallenges => 'No challenges yet.';

  @override
  String get sendQuickCheer => 'Send cheer';

  @override
  String get cheerGreatGoing => 'Great going!';

  @override
  String get cheerStudyTogether => 'Study together?';

  @override
  String get cheerKeepItUp => 'Keep it up!';

  @override
  String get memberActions => 'Member actions';

  @override
  String get blockMember => 'Block';

  @override
  String get unblockMember => 'Unblock';

  @override
  String get blockedBadge => 'Blocked';

  @override
  String get reportMember => 'Report';

  @override
  String get reportSubmitted => 'Report recorded. Your identity is not shared.';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonSuspicious => 'Suspicious entry';

  @override
  String get reportReasonHarassment => 'Harassment';

  @override
  String get insightsTab => 'Stats';

  @override
  String get settingsDataTab => 'Profile';

  @override
  String get themeModeLabel => 'Theme appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get exportDataTitle => 'Personal Data Export';

  @override
  String get exportDataSubtitle =>
      'Your data is always portable without any paywall.';

  @override
  String get exportJson => 'Export JSON';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get copyLabel => 'Copy';

  @override
  String get syncStatusTitle => 'Sync Status';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncIdle => 'Up to date';

  @override
  String get syncSyncing => 'Syncing...';

  @override
  String get syncOfflineLocal => 'Local-only mode';

  @override
  String syncConflictsCount(int count) {
    return '$count conflicts pending';
  }

  @override
  String get resolveConflicts => 'Resolve conflicts';

  @override
  String get keepLocal => 'Keep local';

  @override
  String get acceptServer => 'Accept server';

  @override
  String get deleteAccountTitle => 'Delete Account & Data';

  @override
  String get deleteAccountOwnerBlocked =>
      'Transfer group ownership before deleting your account while other members remain.';

  @override
  String get deleteAccountConfirm => 'Delete data';

  @override
  String get deleteAccountConfirmMessage =>
      'All local trackers and entries will be erased. Continue?';

  @override
  String get unitSystemLabel => 'Unit System';

  @override
  String get unitMetric => 'Metric (km / kg)';

  @override
  String get unitImperial => 'Imperial (mi / lb)';

  @override
  String get shareCardButton => 'Share achievement card';

  @override
  String get shareCardTitle => 'Shareable Card Preview';

  @override
  String get shareCardIncludeStreak => 'Show current streak';

  @override
  String get shareCardIncludeActiveDays => 'Show active days in last 28 days';

  @override
  String get shareCardIncludeRecord => 'Show personal record';

  @override
  String get shareCardIrreversibleWarning =>
      'Once shared, the app cannot delete this image.';

  @override
  String get shareCardCopyAction => 'Copy card summary';

  @override
  String get seasonSummaryTitle => 'Season Summary (28 Days)';

  @override
  String seasonSummaryBody(int entries, int members) {
    return '$entries entries · $members active members';
  }

  @override
  String seasonMostConsistent(String member) {
    return 'Most consistent: $member';
  }

  @override
  String seasonRecordDay(String day, int count) {
    return 'Record day: $day ($count entries)';
  }

  @override
  String get shareGroupTemplate => 'Share group template';

  @override
  String get templateCodeCopied => 'Template code copied to clipboard';

  @override
  String get importGroupTemplate => 'Import template';

  @override
  String get templateCodeLabel => 'Template code';

  @override
  String get invalidTemplateCode => 'Invalid template code';

  @override
  String paceProjectionLabel(String projected, int percent) {
    return 'At this pace: $projected ($percent% of monthly goal)';
  }

  @override
  String get promoteToAdmin => 'Make admin';

  @override
  String get demoteToMember => 'Make member';

  @override
  String get transferOwnership => 'Transfer ownership';

  @override
  String ownershipTransferred(String member) {
    return 'Group ownership transferred to $member.';
  }

  @override
  String invitePreviewLabel(String group, int members) {
    return 'Group preview: $group ($members members)';
  }

  @override
  String get notificationsTitle => 'Notification Preferences';

  @override
  String get notifWeeklyDigest => 'Weekly group digest';

  @override
  String get notifGentleNudges => 'Gentle nudges';

  @override
  String get notifChallengeUpdates => 'Challenge updates';

  @override
  String get legacyClaimTitle => 'Claim Local Records';

  @override
  String legacyClaimBody(int trackers, int entries) {
    return '$trackers trackers and $entries entries will be attached to your account with zero automatic group sharing.';
  }

  @override
  String get legacyClaimConfirm => 'Claim records';

  @override
  String get legacyClaimLater => 'Later';

  @override
  String get advancedGoalTitle => 'Period Goal & Rest-Day Joker';

  @override
  String get configureAdvancedGoal => 'Configure period goal';

  @override
  String get clearAdvancedGoal => 'Clear period goal';

  @override
  String get goalPeriodDay => 'Daily';

  @override
  String get goalPeriodWeek => 'Weekly';

  @override
  String get goalPeriodMonth => 'Monthly';

  @override
  String get goalCompGte => 'At least (≥)';

  @override
  String get goalCompLte => 'At most (≤)';

  @override
  String get goalCompBetween => 'Range (a–b)';

  @override
  String get goalCompEq => 'Exact (=)';

  @override
  String get goalTargetLabel => 'Target value';

  @override
  String get goalUpperTargetLabel => 'Upper target';

  @override
  String get goalFrequencyDaysLabel => 'Days per week target (1–7, optional)';

  @override
  String get goalStatusNoData => 'No data';

  @override
  String get goalStatusInProgress => 'In progress';

  @override
  String get goalStatusCompleted => 'Completed';

  @override
  String get goalStatusFailed => 'Failed / exceeded';

  @override
  String goalFrequencyProgress(int active, int target) {
    return '$active/$target days';
  }

  @override
  String get restDayTitle => 'Rest-Day Joker';

  @override
  String get markTodayRestDay => 'Mark today as rest day';

  @override
  String get unmarkTodayRestDay => 'Rest day active today';

  @override
  String restDaysRemaining(int remaining) {
    return 'Rest days left this month: $remaining/2';
  }

  @override
  String get restDayLimitReached => 'Maximum 2 rest days per month reached.';

  @override
  String get scheduleAndChecklistTitle => 'Schedule, Reminder & Checklist';

  @override
  String get scheduleOff => 'Off';

  @override
  String get scheduleDaily => 'Daily';

  @override
  String get scheduleWeekdays => 'Weekdays';

  @override
  String get scheduleWeekly => 'Weekly';

  @override
  String nextDueLabel(String date) {
    return 'Next due: $date';
  }

  @override
  String get reminderUnavailable =>
      'Device notifications unavailable. Your reminder is visible in the app.';

  @override
  String get remoteEntry => 'Shared an entry';

  @override
  String get remoteGoal => 'Group goal reached';

  @override
  String get remoteStreak => 'Streak milestone';

  @override
  String get remoteSeason => 'Season summary';

  @override
  String get localReminderToggle => 'Local reminder';

  @override
  String reminderTimeLabel(String time) {
    return 'Reminder: $time';
  }

  @override
  String get checklistTitle => 'Checklist';

  @override
  String get addChecklistItemHint => 'Add step...';

  @override
  String get addChecklistItemAction => 'Add step';

  @override
  String checklistProgressLabel(int done, int total) {
    return '$done/$total completed';
  }

  @override
  String get importCsvAction => 'Import CSV';

  @override
  String get importCsvTitle => 'CSV Import (With Preview)';

  @override
  String get importCsvHint => 'tracker_name,recorded_at_utc,value,unit,note';

  @override
  String get importCsvPreviewAction => 'Preview';

  @override
  String get importCsvConfirmAction => 'Confirm import';

  @override
  String importCsvSummary(int valid, int skipped) {
    return '$valid valid rows · $skipped skipped · 0 auto-shares';
  }

  @override
  String importCsvCompleted(int count) {
    return 'Imported $count entries';
  }

  @override
  String get legacyClaimCardTitle => 'Attach Local Records to Account';

  @override
  String get legacyClaimAction => 'Review local claim';

  @override
  String get legacyClaimDone =>
      'Local records stayed private with zero auto-sharing.';

  @override
  String get onboardingTitle1 => 'Track your hobbies and goals';

  @override
  String get onboardingBody1 =>
      'Record counters, focus timers, distance, and multi-metric logs daily or across custom periods—even offline.';

  @override
  String get onboardingTitle2 => 'Optional goals without pressure';

  @override
  String get onboardingBody2 =>
      'Use weekly day goals, Pomodoro focus mode, and monthly rest-day jokers to keep going cleanly.';

  @override
  String get onboardingTitle3 => 'Private shared hobby groups';

  @override
  String get onboardingBody3 =>
      'Only entries you explicitly select leave your device. Sensitive trackers and notes always remain private.';

  @override
  String onboardingPageIndicator(int current, int total) {
    return 'Page $current / $total';
  }

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get replayOnboarding => 'Open welcome tour';

  @override
  String get notificationsInboxTitle => 'Notifications';

  @override
  String get notificationsInboxEmpty => 'No notifications yet.';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String notificationsUnreadBadge(int count) {
    return '$count unread';
  }

  @override
  String get notifUnreadLabel => 'Unread';

  @override
  String get notifCategoryAll => 'All';

  @override
  String get notifCategoryGroup => 'Group';

  @override
  String get notifCategoryChallenge => 'Challenge';

  @override
  String get notifCategorySystem => 'System';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageTr => 'Türkçe';

  @override
  String get languageEn => 'English';

  @override
  String get weekStartLabel => 'Week Starts On';

  @override
  String get weekStartMonday => 'Monday';

  @override
  String get weekStartSunday => 'Sunday';

  @override
  String get blockedUsersTitle => 'Blocked Members';

  @override
  String get noBlockedUsers => 'No blocked members.';

  @override
  String get reorderTrackersTitle => 'Reorder Trackers';

  @override
  String get reorderTrackersTooltip => 'Reorder trackers';

  @override
  String get moveUpTooltip => 'Move up';

  @override
  String get moveDownTooltip => 'Move down';

  @override
  String get derivedSummaryTitle => 'Derived Summary';

  @override
  String get leaderboardTimerOnly => 'Verified timer only';

  @override
  String get weeklyHighlightsTitle => 'Weekly Highlights';

  @override
  String weeklyHighlightsTie(String winners, String total) {
    return '$winners (Tied · $total)';
  }

  @override
  String weeklyHighlightsWinner(String winner, String total) {
    return '$winner · $total';
  }

  @override
  String get groupEventsTitle => 'Group Events';

  @override
  String get createEventAction => 'Create event';

  @override
  String get eventTitleLabel => 'Event title';

  @override
  String get eventDescriptionLabel => 'Description (optional)';

  @override
  String get noGroupEvents => 'No events scheduled yet.';

  @override
  String get eventRsvpGoing => 'Going';

  @override
  String get eventRsvpJoin => 'RSVP';

  @override
  String eventAttendeesCount(int count) {
    return '$count attending';
  }

  @override
  String get eventCancelledBadge => 'Cancelled';

  @override
  String get cancelEventAction => 'Cancel event';

  @override
  String get leaveGroupConfirmTitle => 'Leave group';

  @override
  String get leaveGroupRemoveContributions =>
      'Remove my contributions from group (recommended)';

  @override
  String get leaveGroupKeepAnonymous =>
      'Keep my contributions in anonymous total';

  @override
  String get pendingSyncBanner => 'Saved on this device. Waiting to sync.';

  @override
  String get maintenanceBanner =>
      'Server is under maintenance. Local logging remains active.';

  @override
  String get updateRequiredBanner =>
      'Update the app to resume cloud synchronization.';

  @override
  String get savePngAction => 'Save as PNG';

  @override
  String pngSavedMessage(String path) {
    return 'Card PNG saved to: $path';
  }

  @override
  String exportSavedMessage(String path) {
    return 'Export file saved to: $path';
  }

  @override
  String get saveFileAction => 'Save file';

  @override
  String get chartPeriod7d => '7d';

  @override
  String get chartPeriod30d => '30d';

  @override
  String get chartPeriod90d => '90d';

  @override
  String get viewModeChart => 'Chart';

  @override
  String get viewModeTable => 'Data table';

  @override
  String get monthCalendarTitle => 'Month Calendar';

  @override
  String get noDataLabel => 'No data';

  @override
  String get entryDetailTitle => 'Entry Details';

  @override
  String get entryValuesHeading => 'Measurements';

  @override
  String get entrySourceHeading => 'Source';

  @override
  String get quickEntryTitle => 'Quick Log';

  @override
  String get quickEntrySelectTracker => 'Select tracker';

  @override
  String get quickEntrySave => 'Save';

  @override
  String get quickEntrySaved => 'Quick entry saved';

  @override
  String get profileConsentTitle => 'Profile, Consent & Support';

  @override
  String get profileConsentSubtitle =>
      'Display name, timezone, KVKK/GDPR consents and support';

  @override
  String get profileDisplayNameLabel => 'Display name';

  @override
  String get profileTimezoneLabel => 'Timezone (IANA)';

  @override
  String get consentKvkkCore => 'Core service & privacy notice acknowledgement';

  @override
  String get consentAnalytics =>
      'Privacy-preserving product analytics (optional)';

  @override
  String get consentGroupProjection =>
      'Permitted summary projection in chosen groups';

  @override
  String get consentExternalShare => 'External share card generation consent';

  @override
  String get saveProfileAndConsent => 'Save profile & consents';

  @override
  String get profileConsentSaved => 'Profile and consents saved';

  @override
  String get supportSectionTitle => 'In-App Support / Report Issue';

  @override
  String get supportMessageHint =>
      'Briefly describe the issue (do not include sensitive logs)';

  @override
  String get supportSendAction => 'Send report';

  @override
  String get supportSentMessage =>
      'Support request recorded without personal measurement payloads.';

  @override
  String get discardDraftTitle => 'Discard draft?';

  @override
  String get discardDraftMessage => 'Discard your unsaved entry changes?';

  @override
  String get discardDraftAction => 'Discard';

  @override
  String get stayInEditorAction => 'Keep editing';

  @override
  String get quickEntryTooltip => 'New log';

  @override
  String get addTrackerSheetTitle => 'What do you want to count?';

  @override
  String get customTemplateLabel => 'Custom';

  @override
  String get changeTemplateAction => 'Change';

  @override
  String get trackerNamePlaceholder => 'e.g. Morning run';

  @override
  String get onlyVisibleToMe => 'Only visible to me';

  @override
  String get customizeMetricsLabel => 'Customize metrics';

  @override
  String get logAction => 'Log';

  @override
  String get addOptionalNote => 'Add note';

  @override
  String get editedTag => 'Edited';

  @override
  String get noGroupContributions =>
      'This entry has not been shared with any group yet.';

  @override
  String get revokeShareAction => 'Revoke share';

  @override
  String homeSummaryCounts(int trackers, int entries) {
    String _temp0 = intl.Intl.pluralLogic(
      trackers,
      locale: localeName,
      other: '$trackers trackers',
      one: '1 tracker',
    );
    return '$_temp0 · $entries today';
  }

  @override
  String membersCountLabel(int count) {
    return '$count members';
  }

  @override
  String get emptyHeroTitle => 'Start your first count';

  @override
  String get emptyHeroSubtitle => 'Pick a template, log in seconds.';

  @override
  String get heatmapNoDataLegend => '–: no data';

  @override
  String get heatmapZeroLegend => '0: zero logged';

  @override
  String get quickLogPrompt => 'What did you count today?';

  @override
  String get inviteFriendsCta => 'Invite friends';

  @override
  String get privateBadge => 'Private';

  @override
  String get proBadge => 'Pro';

  @override
  String get profileSettingsTitle => 'Settings & Data';

  @override
  String get crewSectionLabel => 'Crew';

  @override
  String get seeAllAction => 'See all';

  @override
  String get rawEntriesStayPrivate => 'Raw entries stay private';

  @override
  String get youLabel => 'You';

  @override
  String get logItAction => 'Log it';

  @override
  String get todayStripTitle => 'Today';

  @override
  String get cheerBackAction => 'Cheer back';

  @override
  String get personalFeedGroup => 'Personal';

  @override
  String loggedActivity(String actor, String activity) {
    return '$actor logged $activity';
  }
}
