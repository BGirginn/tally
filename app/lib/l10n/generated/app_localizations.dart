import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('tr'),
    Locale('en'),
  ];

  /// No description provided for @trackers.
  ///
  /// In en, this message translates to:
  /// **'Trackers'**
  String get trackers;

  /// No description provided for @noTrackers.
  ///
  /// In en, this message translates to:
  /// **'No trackers yet.'**
  String get noTrackers;

  /// No description provided for @addTracker.
  ///
  /// In en, this message translates to:
  /// **'Add tracker'**
  String get addTracker;

  /// No description provided for @todayTotal.
  ///
  /// In en, this message translates to:
  /// **'Today · {amount}'**
  String todayTotal(String amount);

  /// No description provided for @addEntry.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get addEntry;

  /// No description provided for @addEntryFor.
  ///
  /// In en, this message translates to:
  /// **'Add entry for {tracker}'**
  String addEntryFor(String tracker);

  /// No description provided for @recentEntries.
  ///
  /// In en, this message translates to:
  /// **'Recent entries'**
  String get recentEntries;

  /// No description provided for @currentTotal.
  ///
  /// In en, this message translates to:
  /// **'Today\'s total'**
  String get currentTotal;

  /// No description provided for @dailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get dailyGoal;

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get addGoal;

  /// No description provided for @goalProgress.
  ///
  /// In en, this message translates to:
  /// **'Daily goal progress'**
  String get goalProgress;

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @removeGoal.
  ///
  /// In en, this message translates to:
  /// **'Remove goal'**
  String get removeGoal;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Entry history'**
  String get history;

  /// No description provided for @noEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet.'**
  String get noEntries;

  /// No description provided for @entryActions.
  ///
  /// In en, this message translates to:
  /// **'Entry options'**
  String get entryActions;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @defaultUnit.
  ///
  /// In en, this message translates to:
  /// **'count'**
  String get defaultUnit;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @trackerName.
  ///
  /// In en, this message translates to:
  /// **'Tracker name'**
  String get trackerName;

  /// No description provided for @missingName.
  ///
  /// In en, this message translates to:
  /// **'Enter a tracker name.'**
  String get missingName;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @missingUnit.
  ///
  /// In en, this message translates to:
  /// **'Enter a unit.'**
  String get missingUnit;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get amount;

  /// No description provided for @editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get editEntry;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get confirmDelete;

  /// No description provided for @deleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get deleteEntry;

  /// No description provided for @deleteEffect.
  ///
  /// In en, this message translates to:
  /// **'This entry will be removed from the daily total.'**
  String get deleteEffect;

  /// No description provided for @dailyMinimum.
  ///
  /// In en, this message translates to:
  /// **'Daily minimum'**
  String get dailyMinimum;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive value with up to two decimal places.'**
  String get invalidAmount;

  /// No description provided for @removeGoalFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the goal. Try again.'**
  String get removeGoalFailed;

  /// No description provided for @entryMissing.
  ///
  /// In en, this message translates to:
  /// **'This entry was deleted in another session.'**
  String get entryMissing;

  /// No description provided for @localOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open local data.'**
  String get localOpenFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save locally. Try again.'**
  String get saveFailed;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email;

  /// No description provided for @sendSignInCode.
  ///
  /// In en, this message translates to:
  /// **'Send sign-in code'**
  String get sendSignInCode;

  /// No description provided for @emailCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your email.'**
  String get emailCodeHint;

  /// No description provided for @emailCode.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get emailCode;

  /// No description provided for @verifySignInCode.
  ///
  /// In en, this message translates to:
  /// **'Verify code'**
  String get verifySignInCode;

  /// No description provided for @resendSignInCode.
  ///
  /// In en, this message translates to:
  /// **'Send another code'**
  String get resendSignInCode;

  /// No description provided for @waitToResendCode.
  ///
  /// In en, this message translates to:
  /// **'Wait a minute before requesting another code.'**
  String get waitToResendCode;

  /// No description provided for @changeSignInEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeSignInEmail;

  /// No description provided for @openLocalData.
  ///
  /// In en, this message translates to:
  /// **'Open local records'**
  String get openLocalData;

  /// No description provided for @accountActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the account action. Check the details and try again.'**
  String get accountActionFailed;

  /// No description provided for @decimalSeparator.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get decimalSeparator;

  /// No description provided for @chooseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Choose a template'**
  String get chooseTemplate;

  /// No description provided for @startWithTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start with a template'**
  String get startWithTemplate;

  /// No description provided for @metricsSection.
  ///
  /// In en, this message translates to:
  /// **'Metrics'**
  String get metricsSection;

  /// No description provided for @addMetric.
  ///
  /// In en, this message translates to:
  /// **'Add metric'**
  String get addMetric;

  /// No description provided for @removeMetric.
  ///
  /// In en, this message translates to:
  /// **'Remove metric'**
  String get removeMetric;

  /// No description provided for @metricLabel.
  ///
  /// In en, this message translates to:
  /// **'Metric label'**
  String get metricLabel;

  /// No description provided for @missingMetricLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter a metric label.'**
  String get missingMetricLabel;

  /// No description provided for @metricType.
  ///
  /// In en, this message translates to:
  /// **'Metric type'**
  String get metricType;

  /// No description provided for @requiredMetric.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredMetric;

  /// No description provided for @categoryOptionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Options (comma-separated)'**
  String get categoryOptionsLabel;

  /// No description provided for @missingCategoryOptions.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one option.'**
  String get missingCategoryOptions;

  /// No description provided for @sensitiveTracker.
  ///
  /// In en, this message translates to:
  /// **'Sensitive / personal only'**
  String get sensitiveTracker;

  /// No description provided for @sensitiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get sensitiveBadge;

  /// No description provided for @quickIncrement.
  ///
  /// In en, this message translates to:
  /// **'+1'**
  String get quickIncrement;

  /// No description provided for @quickIncrementFor.
  ///
  /// In en, this message translates to:
  /// **'Add +1 for {tracker}'**
  String quickIncrementFor(String tracker);

  /// No description provided for @entryDateTime.
  ///
  /// In en, this message translates to:
  /// **'Entry time'**
  String get entryDateTime;

  /// No description provided for @entryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get entryNote;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @sourceReadonly.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String sourceReadonly(String source);

  /// No description provided for @sourceManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get sourceManual;

  /// No description provided for @sourceTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get sourceTimer;

  /// No description provided for @sourceImportCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV import'**
  String get sourceImportCsv;

  /// No description provided for @sourceDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get sourceDevice;

  /// No description provided for @sourceExternal.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get sourceExternal;

  /// No description provided for @archiveTracker.
  ///
  /// In en, this message translates to:
  /// **'Archive tracker'**
  String get archiveTracker;

  /// No description provided for @unarchiveTracker.
  ///
  /// In en, this message translates to:
  /// **'Unarchive tracker'**
  String get unarchiveTracker;

  /// No description provided for @archivedTrackers.
  ///
  /// In en, this message translates to:
  /// **'Archived ({count})'**
  String archivedTrackers(int count);

  /// No description provided for @invalidTypedValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value.'**
  String get invalidTypedValue;

  /// No description provided for @missingRequiredValue.
  ///
  /// In en, this message translates to:
  /// **'This metric is required.'**
  String get missingRequiredValue;

  /// No description provided for @selectOption.
  ///
  /// In en, this message translates to:
  /// **'Choose an option'**
  String get selectOption;

  /// No description provided for @selectDateTime.
  ///
  /// In en, this message translates to:
  /// **'Choose date and time'**
  String get selectDateTime;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSelection;

  /// No description provided for @booleanYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get booleanYes;

  /// No description provided for @booleanNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get booleanNo;

  /// No description provided for @kindNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get kindNumber;

  /// No description provided for @kindCounter.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get kindCounter;

  /// No description provided for @kindDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (s)'**
  String get kindDuration;

  /// No description provided for @kindDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance (m)'**
  String get kindDistance;

  /// No description provided for @kindMass.
  ///
  /// In en, this message translates to:
  /// **'Mass (g)'**
  String get kindMass;

  /// No description provided for @kindEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy (kcal)'**
  String get kindEnergy;

  /// No description provided for @kindBoolean.
  ///
  /// In en, this message translates to:
  /// **'Yes / No'**
  String get kindBoolean;

  /// No description provided for @kindCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get kindCategory;

  /// No description provided for @kindText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get kindText;

  /// No description provided for @kindDatetime.
  ///
  /// In en, this message translates to:
  /// **'Date / Time'**
  String get kindDatetime;

  /// No description provided for @latestEntry.
  ///
  /// In en, this message translates to:
  /// **'Latest entry'**
  String get latestEntry;

  /// No description provided for @timerTitle.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timerTitle;

  /// No description provided for @timerStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timerStart;

  /// No description provided for @timerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get timerPause;

  /// No description provided for @timerResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get timerResume;

  /// No description provided for @timerFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get timerFinish;

  /// No description provided for @timerDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get timerDiscard;

  /// No description provided for @timerRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get timerRunning;

  /// No description provided for @timerPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get timerPaused;

  /// No description provided for @timerClockDriftWarning.
  ///
  /// In en, this message translates to:
  /// **'Clock change detected. Confirm or adjust the duration.'**
  String get timerClockDriftWarning;

  /// No description provided for @timerReviewDuration.
  ///
  /// In en, this message translates to:
  /// **'Adjust timer duration'**
  String get timerReviewDuration;

  /// No description provided for @timerDurationSeconds.
  ///
  /// In en, this message translates to:
  /// **'Duration (seconds)'**
  String get timerDurationSeconds;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @noGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups yet.'**
  String get noGroups;

  /// No description provided for @groupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a group for shared hobbies and goals, or join with an invite code.'**
  String get groupsSubtitle;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get createGroup;

  /// No description provided for @joinWithCode.
  ///
  /// In en, this message translates to:
  /// **'Join with code'**
  String get joinWithCode;

  /// No description provided for @trySampleHobbyGroup.
  ///
  /// In en, this message translates to:
  /// **'Try sample hobby group'**
  String get trySampleHobbyGroup;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get groupDescription;

  /// No description provided for @missingGroupName.
  ///
  /// In en, this message translates to:
  /// **'Enter a group name.'**
  String get missingGroupName;

  /// No description provided for @copyInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Create and copy invite link'**
  String get copyInviteLink;

  /// No description provided for @inviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy invite link.'**
  String get inviteFailed;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCode;

  /// No description provided for @invalidInviteCode.
  ///
  /// In en, this message translates to:
  /// **'No matching invite code found.'**
  String get invalidInviteCode;

  /// No description provided for @groupSummary.
  ///
  /// In en, this message translates to:
  /// **'{members} members · {trackers} shared trackers'**
  String groupSummary(int members, int trackers);

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roleMember;

  /// No description provided for @sharedTrackersTab.
  ///
  /// In en, this message translates to:
  /// **'Shared Trackers'**
  String get sharedTrackersTab;

  /// No description provided for @groupFeedTab.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get groupFeedTab;

  /// No description provided for @leaderboardTab.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTab;

  /// No description provided for @membersTab.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTab;

  /// No description provided for @addGroupTracker.
  ///
  /// In en, this message translates to:
  /// **'Add shared tracker'**
  String get addGroupTracker;

  /// No description provided for @pooledTotal.
  ///
  /// In en, this message translates to:
  /// **'Group total: {amount}'**
  String pooledTotal(String amount);

  /// No description provided for @pooledGoal.
  ///
  /// In en, this message translates to:
  /// **'Group goal: {current} / {target}'**
  String pooledGoal(String current, String target);

  /// No description provided for @pooledGoalOptional.
  ///
  /// In en, this message translates to:
  /// **'Group goal (optional)'**
  String get pooledGoalOptional;

  /// No description provided for @joinTracker.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinTracker;

  /// No description provided for @joinedTracker.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joinedTracker;

  /// No description provided for @addContribution.
  ///
  /// In en, this message translates to:
  /// **'Add contribution'**
  String get addContribution;

  /// No description provided for @competitionSwitch.
  ///
  /// In en, this message translates to:
  /// **'Enable leaderboard'**
  String get competitionSwitch;

  /// No description provided for @competitionDisabled.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard is disabled for this tracker. Group admins can enable it.'**
  String get competitionDisabled;

  /// No description provided for @leaderboardOptIn.
  ///
  /// In en, this message translates to:
  /// **'Show me on leaderboard'**
  String get leaderboardOptIn;

  /// No description provided for @criterionTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get criterionTotal;

  /// No description provided for @criterionFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get criterionFrequency;

  /// No description provided for @criterionConsistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get criterionConsistency;

  /// No description provided for @activeDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String activeDaysCount(int days);

  /// No description provided for @noFeedEvents.
  ///
  /// In en, this message translates to:
  /// **'No shared activity yet.'**
  String get noFeedEvents;

  /// No description provided for @revokeShare.
  ///
  /// In en, this message translates to:
  /// **'Unshare'**
  String get revokeShare;

  /// No description provided for @shareToGroups.
  ///
  /// In en, this message translates to:
  /// **'Share to groups'**
  String get shareToGroups;

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @ownerCannotLeave.
  ///
  /// In en, this message translates to:
  /// **'Owner must transfer ownership before leaving.'**
  String get ownerCannotLeave;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite: {code}'**
  String inviteCodeLabel(String code);

  /// No description provided for @navPersonal.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get navPersonal;

  /// No description provided for @readyGroupTemplates.
  ///
  /// In en, this message translates to:
  /// **'Ready group templates'**
  String get readyGroupTemplates;

  /// No description provided for @showMemberBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Show member breakdown'**
  String get showMemberBreakdown;

  /// No description provided for @groupGoalCompletedBanner.
  ///
  /// In en, this message translates to:
  /// **'Group goal completed: {tracker}'**
  String groupGoalCompletedBanner(String tracker);

  /// No description provided for @gentleNudge.
  ///
  /// In en, this message translates to:
  /// **'Gentle nudge'**
  String get gentleNudge;

  /// No description provided for @nudgedToday.
  ///
  /// In en, this message translates to:
  /// **'Nudged today'**
  String get nudgedToday;

  /// No description provided for @muteNudges.
  ///
  /// In en, this message translates to:
  /// **'Mute nudges'**
  String get muteNudges;

  /// No description provided for @nudgeSent.
  ///
  /// In en, this message translates to:
  /// **'Sent a gentle nudge to {member}.'**
  String nudgeSent(String member);

  /// No description provided for @focusModeStopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get focusModeStopwatch;

  /// No description provided for @focusModePomodoro25.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro 25m'**
  String get focusModePomodoro25;

  /// No description provided for @focusModePomodoro50.
  ///
  /// In en, this message translates to:
  /// **'Focus 50m'**
  String get focusModePomodoro50;

  /// No description provided for @topicTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Topic tag (optional)'**
  String get topicTagLabel;

  /// No description provided for @recoveredSessionBanner.
  ///
  /// In en, this message translates to:
  /// **'Unfinished session recovered'**
  String get recoveredSessionBanner;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights & Streak'**
  String get insightsTitle;

  /// No description provided for @currentStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Current streak: {days, plural, =1{1 day} other{{days} days}}'**
  String currentStreakLabel(int days);

  /// No description provided for @longestStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Longest streak: {days, plural, =1{1 day} other{{days} days}}'**
  String longestStreakLabel(int days);

  /// No description provided for @personalRecordLabel.
  ///
  /// In en, this message translates to:
  /// **'Personal record: {value}'**
  String personalRecordLabel(String value);

  /// No description provided for @productiveDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Most productive: {day} (avg {avg})'**
  String productiveDayLabel(String day, String avg);

  /// No description provided for @last28DaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Last 28 days'**
  String get last28DaysLabel;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySun;

  /// No description provided for @milestoneBadgeDays.
  ///
  /// In en, this message translates to:
  /// **'{days}-day badge'**
  String milestoneBadgeDays(int days);

  /// No description provided for @challengesTab.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get challengesTab;

  /// No description provided for @createChallenge.
  ///
  /// In en, this message translates to:
  /// **'Create challenge'**
  String get createChallenge;

  /// No description provided for @challengeTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Challenge title'**
  String get challengeTitleLabel;

  /// No description provided for @challengeTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target total'**
  String get challengeTargetLabel;

  /// No description provided for @challengeTimerOnly.
  ///
  /// In en, this message translates to:
  /// **'Timer entries only'**
  String get challengeTimerOnly;

  /// No description provided for @challengeShowRanking.
  ///
  /// In en, this message translates to:
  /// **'Show ranking (off = Finishers list)'**
  String get challengeShowRanking;

  /// No description provided for @challengeFinishersMode.
  ///
  /// In en, this message translates to:
  /// **'Finishers list'**
  String get challengeFinishersMode;

  /// No description provided for @challengeCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get challengeCompletedBadge;

  /// No description provided for @challengeUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get challengeUnderReview;

  /// No description provided for @joinChallenge.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinChallenge;

  /// No description provided for @leaveChallenge.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveChallenge;

  /// No description provided for @noChallenges.
  ///
  /// In en, this message translates to:
  /// **'No challenges yet.'**
  String get noChallenges;

  /// No description provided for @sendQuickCheer.
  ///
  /// In en, this message translates to:
  /// **'Send cheer'**
  String get sendQuickCheer;

  /// No description provided for @cheerGreatGoing.
  ///
  /// In en, this message translates to:
  /// **'Great going!'**
  String get cheerGreatGoing;

  /// No description provided for @cheerStudyTogether.
  ///
  /// In en, this message translates to:
  /// **'Study together?'**
  String get cheerStudyTogether;

  /// No description provided for @cheerKeepItUp.
  ///
  /// In en, this message translates to:
  /// **'Keep it up!'**
  String get cheerKeepItUp;

  /// No description provided for @memberActions.
  ///
  /// In en, this message translates to:
  /// **'Member actions'**
  String get memberActions;

  /// No description provided for @blockMember.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockMember;

  /// No description provided for @unblockMember.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockMember;

  /// No description provided for @blockedBadge.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blockedBadge;

  /// No description provided for @reportMember.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportMember;

  /// No description provided for @reportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Report recorded. Your identity is not shared.'**
  String get reportSubmitted;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonSuspicious.
  ///
  /// In en, this message translates to:
  /// **'Suspicious entry'**
  String get reportReasonSuspicious;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportReasonHarassment;

  /// No description provided for @insightsTab.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get insightsTab;

  /// No description provided for @settingsDataTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsDataTab;

  /// No description provided for @themeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme appearance'**
  String get themeModeLabel;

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

  /// No description provided for @exportDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Data Export'**
  String get exportDataTitle;

  /// No description provided for @exportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your data is always portable without any paywall.'**
  String get exportDataSubtitle;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get exportJson;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @copyLabel.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyLabel;

  /// No description provided for @syncStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Status'**
  String get syncStatusTitle;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncIdle.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncIdle;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncSyncing;

  /// No description provided for @syncOfflineLocal.
  ///
  /// In en, this message translates to:
  /// **'Local-only mode'**
  String get syncOfflineLocal;

  /// No description provided for @syncConflictsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} conflicts pending'**
  String syncConflictsCount(int count);

  /// No description provided for @resolveConflicts.
  ///
  /// In en, this message translates to:
  /// **'Resolve conflicts'**
  String get resolveConflicts;

  /// No description provided for @keepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep local'**
  String get keepLocal;

  /// No description provided for @acceptServer.
  ///
  /// In en, this message translates to:
  /// **'Accept server'**
  String get acceptServer;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account & Data'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountOwnerBlocked.
  ///
  /// In en, this message translates to:
  /// **'Transfer group ownership before deleting your account while other members remain.'**
  String get deleteAccountOwnerBlocked;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete data'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'All local trackers and entries will be erased. Continue?'**
  String get deleteAccountConfirmMessage;

  /// No description provided for @unitSystemLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit System'**
  String get unitSystemLabel;

  /// No description provided for @unitMetric.
  ///
  /// In en, this message translates to:
  /// **'Metric (km / kg)'**
  String get unitMetric;

  /// No description provided for @unitImperial.
  ///
  /// In en, this message translates to:
  /// **'Imperial (mi / lb)'**
  String get unitImperial;

  /// No description provided for @shareCardButton.
  ///
  /// In en, this message translates to:
  /// **'Share achievement card'**
  String get shareCardButton;

  /// No description provided for @shareCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Shareable Card Preview'**
  String get shareCardTitle;

  /// No description provided for @shareCardIncludeStreak.
  ///
  /// In en, this message translates to:
  /// **'Show current streak'**
  String get shareCardIncludeStreak;

  /// No description provided for @shareCardIncludeActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Show active days in last 28 days'**
  String get shareCardIncludeActiveDays;

  /// No description provided for @shareCardIncludeRecord.
  ///
  /// In en, this message translates to:
  /// **'Show personal record'**
  String get shareCardIncludeRecord;

  /// No description provided for @shareCardIrreversibleWarning.
  ///
  /// In en, this message translates to:
  /// **'Once shared, the app cannot delete this image.'**
  String get shareCardIrreversibleWarning;

  /// No description provided for @shareCardCopyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy card summary'**
  String get shareCardCopyAction;

  /// No description provided for @seasonSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Season Summary (28 Days)'**
  String get seasonSummaryTitle;

  /// No description provided for @seasonSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'{entries} entries · {members} active members'**
  String seasonSummaryBody(int entries, int members);

  /// No description provided for @seasonMostConsistent.
  ///
  /// In en, this message translates to:
  /// **'Most consistent: {member}'**
  String seasonMostConsistent(String member);

  /// No description provided for @seasonRecordDay.
  ///
  /// In en, this message translates to:
  /// **'Record day: {day} ({count} entries)'**
  String seasonRecordDay(String day, int count);

  /// No description provided for @shareGroupTemplate.
  ///
  /// In en, this message translates to:
  /// **'Share group template'**
  String get shareGroupTemplate;

  /// No description provided for @templateCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Template code copied to clipboard'**
  String get templateCodeCopied;

  /// No description provided for @importGroupTemplate.
  ///
  /// In en, this message translates to:
  /// **'Import template'**
  String get importGroupTemplate;

  /// No description provided for @templateCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Template code'**
  String get templateCodeLabel;

  /// No description provided for @invalidTemplateCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid template code'**
  String get invalidTemplateCode;

  /// No description provided for @paceProjectionLabel.
  ///
  /// In en, this message translates to:
  /// **'At this pace: {projected} ({percent}% of monthly goal)'**
  String paceProjectionLabel(String projected, int percent);

  /// No description provided for @promoteToAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get promoteToAdmin;

  /// No description provided for @demoteToMember.
  ///
  /// In en, this message translates to:
  /// **'Make member'**
  String get demoteToMember;

  /// No description provided for @transferOwnership.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership'**
  String get transferOwnership;

  /// No description provided for @ownershipTransferred.
  ///
  /// In en, this message translates to:
  /// **'Group ownership transferred to {member}.'**
  String ownershipTransferred(String member);

  /// No description provided for @invitePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Group preview: {group} ({members} members)'**
  String invitePreviewLabel(String group, int members);

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification Preferences'**
  String get notificationsTitle;

  /// No description provided for @notifWeeklyDigest.
  ///
  /// In en, this message translates to:
  /// **'Weekly group digest'**
  String get notifWeeklyDigest;

  /// No description provided for @notifGentleNudges.
  ///
  /// In en, this message translates to:
  /// **'Gentle nudges'**
  String get notifGentleNudges;

  /// No description provided for @notifChallengeUpdates.
  ///
  /// In en, this message translates to:
  /// **'Challenge updates'**
  String get notifChallengeUpdates;

  /// No description provided for @legacyClaimTitle.
  ///
  /// In en, this message translates to:
  /// **'Claim Local Records'**
  String get legacyClaimTitle;

  /// No description provided for @legacyClaimBody.
  ///
  /// In en, this message translates to:
  /// **'{trackers} trackers and {entries} entries will be attached to your account with zero automatic group sharing.'**
  String legacyClaimBody(int trackers, int entries);

  /// No description provided for @legacyClaimConfirm.
  ///
  /// In en, this message translates to:
  /// **'Claim records'**
  String get legacyClaimConfirm;

  /// No description provided for @legacyClaimLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get legacyClaimLater;

  /// No description provided for @advancedGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Period Goal & Rest-Day Joker'**
  String get advancedGoalTitle;

  /// No description provided for @configureAdvancedGoal.
  ///
  /// In en, this message translates to:
  /// **'Configure period goal'**
  String get configureAdvancedGoal;

  /// No description provided for @clearAdvancedGoal.
  ///
  /// In en, this message translates to:
  /// **'Clear period goal'**
  String get clearAdvancedGoal;

  /// No description provided for @goalPeriodDay.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get goalPeriodDay;

  /// No description provided for @goalPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get goalPeriodWeek;

  /// No description provided for @goalPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get goalPeriodMonth;

  /// No description provided for @goalCompGte.
  ///
  /// In en, this message translates to:
  /// **'At least (≥)'**
  String get goalCompGte;

  /// No description provided for @goalCompLte.
  ///
  /// In en, this message translates to:
  /// **'At most (≤)'**
  String get goalCompLte;

  /// No description provided for @goalCompBetween.
  ///
  /// In en, this message translates to:
  /// **'Range (a–b)'**
  String get goalCompBetween;

  /// No description provided for @goalCompEq.
  ///
  /// In en, this message translates to:
  /// **'Exact (=)'**
  String get goalCompEq;

  /// No description provided for @goalTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target value'**
  String get goalTargetLabel;

  /// No description provided for @goalUpperTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Upper target'**
  String get goalUpperTargetLabel;

  /// No description provided for @goalFrequencyDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Days per week target (1–7, optional)'**
  String get goalFrequencyDaysLabel;

  /// No description provided for @goalStatusNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get goalStatusNoData;

  /// No description provided for @goalStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get goalStatusInProgress;

  /// No description provided for @goalStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get goalStatusCompleted;

  /// No description provided for @goalStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed / exceeded'**
  String get goalStatusFailed;

  /// No description provided for @goalFrequencyProgress.
  ///
  /// In en, this message translates to:
  /// **'{active}/{target} days'**
  String goalFrequencyProgress(int active, int target);

  /// No description provided for @restDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest-Day Joker'**
  String get restDayTitle;

  /// No description provided for @markTodayRestDay.
  ///
  /// In en, this message translates to:
  /// **'Mark today as rest day'**
  String get markTodayRestDay;

  /// No description provided for @unmarkTodayRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day active today'**
  String get unmarkTodayRestDay;

  /// No description provided for @restDaysRemaining.
  ///
  /// In en, this message translates to:
  /// **'Rest days left this month: {remaining}/2'**
  String restDaysRemaining(int remaining);

  /// No description provided for @restDayLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum 2 rest days per month reached.'**
  String get restDayLimitReached;

  /// No description provided for @scheduleAndChecklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule, Reminder & Checklist'**
  String get scheduleAndChecklistTitle;

  /// No description provided for @scheduleOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get scheduleOff;

  /// No description provided for @scheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get scheduleDaily;

  /// No description provided for @scheduleWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get scheduleWeekdays;

  /// No description provided for @scheduleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get scheduleWeekly;

  /// No description provided for @nextDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due: {date}'**
  String nextDueLabel(String date);

  /// No description provided for @reminderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device notifications unavailable. Your reminder is visible in the app.'**
  String get reminderUnavailable;

  /// No description provided for @remoteEntry.
  ///
  /// In en, this message translates to:
  /// **'Shared an entry'**
  String get remoteEntry;

  /// No description provided for @remoteGoal.
  ///
  /// In en, this message translates to:
  /// **'Group goal reached'**
  String get remoteGoal;

  /// No description provided for @remoteStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak milestone'**
  String get remoteStreak;

  /// No description provided for @remoteSeason.
  ///
  /// In en, this message translates to:
  /// **'Season summary'**
  String get remoteSeason;

  /// No description provided for @localReminderToggle.
  ///
  /// In en, this message translates to:
  /// **'Local reminder'**
  String get localReminderToggle;

  /// No description provided for @reminderTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {time}'**
  String reminderTimeLabel(String time);

  /// No description provided for @checklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get checklistTitle;

  /// No description provided for @addChecklistItemHint.
  ///
  /// In en, this message translates to:
  /// **'Add step...'**
  String get addChecklistItemHint;

  /// No description provided for @addChecklistItemAction.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get addChecklistItemAction;

  /// No description provided for @checklistProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} completed'**
  String checklistProgressLabel(int done, int total);

  /// No description provided for @importCsvAction.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsvAction;

  /// No description provided for @importCsvTitle.
  ///
  /// In en, this message translates to:
  /// **'CSV Import (With Preview)'**
  String get importCsvTitle;

  /// No description provided for @importCsvHint.
  ///
  /// In en, this message translates to:
  /// **'tracker_name,recorded_at_utc,value,unit,note'**
  String get importCsvHint;

  /// No description provided for @importCsvPreviewAction.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get importCsvPreviewAction;

  /// No description provided for @importCsvConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm import'**
  String get importCsvConfirmAction;

  /// No description provided for @importCsvSummary.
  ///
  /// In en, this message translates to:
  /// **'{valid} valid rows · {skipped} skipped · 0 auto-shares'**
  String importCsvSummary(int valid, int skipped);

  /// No description provided for @importCsvCompleted.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} entries'**
  String importCsvCompleted(int count);

  /// No description provided for @legacyClaimCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach Local Records to Account'**
  String get legacyClaimCardTitle;

  /// No description provided for @legacyClaimAction.
  ///
  /// In en, this message translates to:
  /// **'Review local claim'**
  String get legacyClaimAction;

  /// No description provided for @legacyClaimDone.
  ///
  /// In en, this message translates to:
  /// **'Local records stayed private with zero auto-sharing.'**
  String get legacyClaimDone;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Track your hobbies and goals'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Record counters, focus timers, distance, and multi-metric logs daily or across custom periods—even offline.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Optional goals without pressure'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Use weekly day goals, Pomodoro focus mode, and monthly rest-day jokers to keep going cleanly.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Private shared hobby groups'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'Only entries you explicitly select leave your device. Sensitive trackers and notes always remain private.'**
  String get onboardingBody3;

  /// No description provided for @onboardingPageIndicator.
  ///
  /// In en, this message translates to:
  /// **'Page {current} / {total}'**
  String onboardingPageIndicator(int current, int total);

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingStart;

  /// No description provided for @replayOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Open welcome tour'**
  String get replayOnboarding;

  /// No description provided for @notificationsInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsInboxTitle;

  /// No description provided for @notificationsInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsInboxEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsUnreadBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String notificationsUnreadBadge(int count);

  /// No description provided for @notifUnreadLabel.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get notifUnreadLabel;

  /// No description provided for @notifCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notifCategoryAll;

  /// No description provided for @notifCategoryGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get notifCategoryGroup;

  /// No description provided for @notifCategoryChallenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get notifCategoryChallenge;

  /// No description provided for @notifCategorySystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get notifCategorySystem;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageTr.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTr;

  /// No description provided for @languageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @weekStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Week Starts On'**
  String get weekStartLabel;

  /// No description provided for @weekStartMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekStartMonday;

  /// No description provided for @weekStartSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekStartSunday;

  /// No description provided for @blockedUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked Members'**
  String get blockedUsersTitle;

  /// No description provided for @noBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'No blocked members.'**
  String get noBlockedUsers;

  /// No description provided for @reorderTrackersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reorder Trackers'**
  String get reorderTrackersTitle;

  /// No description provided for @reorderTrackersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reorder trackers'**
  String get reorderTrackersTooltip;

  /// No description provided for @moveUpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUpTooltip;

  /// No description provided for @moveDownTooltip.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDownTooltip;

  /// No description provided for @derivedSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Derived Summary'**
  String get derivedSummaryTitle;

  /// No description provided for @leaderboardTimerOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified timer only'**
  String get leaderboardTimerOnly;

  /// No description provided for @weeklyHighlightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Highlights'**
  String get weeklyHighlightsTitle;

  /// No description provided for @weeklyHighlightsTie.
  ///
  /// In en, this message translates to:
  /// **'{winners} (Tied · {total})'**
  String weeklyHighlightsTie(String winners, String total);

  /// No description provided for @weeklyHighlightsWinner.
  ///
  /// In en, this message translates to:
  /// **'{winner} · {total}'**
  String weeklyHighlightsWinner(String winner, String total);

  /// No description provided for @groupEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Group Events'**
  String get groupEventsTitle;

  /// No description provided for @createEventAction.
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get createEventAction;

  /// No description provided for @eventTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get eventTitleLabel;

  /// No description provided for @eventDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get eventDescriptionLabel;

  /// No description provided for @noGroupEvents.
  ///
  /// In en, this message translates to:
  /// **'No events scheduled yet.'**
  String get noGroupEvents;

  /// No description provided for @eventRsvpGoing.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get eventRsvpGoing;

  /// No description provided for @eventRsvpJoin.
  ///
  /// In en, this message translates to:
  /// **'RSVP'**
  String get eventRsvpJoin;

  /// No description provided for @eventAttendeesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} attending'**
  String eventAttendeesCount(int count);

  /// No description provided for @eventCancelledBadge.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get eventCancelledBadge;

  /// No description provided for @cancelEventAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel event'**
  String get cancelEventAction;

  /// No description provided for @leaveGroupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroupConfirmTitle;

  /// No description provided for @leaveGroupRemoveContributions.
  ///
  /// In en, this message translates to:
  /// **'Remove my contributions from group (recommended)'**
  String get leaveGroupRemoveContributions;

  /// No description provided for @leaveGroupKeepAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Keep my contributions in anonymous total'**
  String get leaveGroupKeepAnonymous;

  /// No description provided for @pendingSyncBanner.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device. Waiting to sync.'**
  String get pendingSyncBanner;

  /// No description provided for @maintenanceBanner.
  ///
  /// In en, this message translates to:
  /// **'Server is under maintenance. Local logging remains active.'**
  String get maintenanceBanner;

  /// No description provided for @updateRequiredBanner.
  ///
  /// In en, this message translates to:
  /// **'Update the app to resume cloud synchronization.'**
  String get updateRequiredBanner;

  /// No description provided for @savePngAction.
  ///
  /// In en, this message translates to:
  /// **'Save as PNG'**
  String get savePngAction;

  /// No description provided for @pngSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Card PNG saved to: {path}'**
  String pngSavedMessage(String path);

  /// No description provided for @exportSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Export file saved to: {path}'**
  String exportSavedMessage(String path);

  /// No description provided for @saveFileAction.
  ///
  /// In en, this message translates to:
  /// **'Save file'**
  String get saveFileAction;

  /// No description provided for @chartPeriod7d.
  ///
  /// In en, this message translates to:
  /// **'7d'**
  String get chartPeriod7d;

  /// No description provided for @chartPeriod30d.
  ///
  /// In en, this message translates to:
  /// **'30d'**
  String get chartPeriod30d;

  /// No description provided for @chartPeriod90d.
  ///
  /// In en, this message translates to:
  /// **'90d'**
  String get chartPeriod90d;

  /// No description provided for @viewModeChart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get viewModeChart;

  /// No description provided for @viewModeTable.
  ///
  /// In en, this message translates to:
  /// **'Data table'**
  String get viewModeTable;

  /// No description provided for @monthCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Month Calendar'**
  String get monthCalendarTitle;

  /// No description provided for @noDataLabel.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noDataLabel;

  /// No description provided for @entryDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Entry Details'**
  String get entryDetailTitle;

  /// No description provided for @entryValuesHeading.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get entryValuesHeading;

  /// No description provided for @entrySourceHeading.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get entrySourceHeading;

  /// No description provided for @quickEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Log'**
  String get quickEntryTitle;

  /// No description provided for @quickEntrySelectTracker.
  ///
  /// In en, this message translates to:
  /// **'Select tracker'**
  String get quickEntrySelectTracker;

  /// No description provided for @quickEntrySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get quickEntrySave;

  /// No description provided for @quickEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Quick entry saved'**
  String get quickEntrySaved;

  /// No description provided for @profileConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile, Consent & Support'**
  String get profileConsentTitle;

  /// No description provided for @profileConsentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display name, timezone, KVKK/GDPR consents and support'**
  String get profileConsentSubtitle;

  /// No description provided for @profileDisplayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileDisplayNameLabel;

  /// No description provided for @profileTimezoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Timezone (IANA)'**
  String get profileTimezoneLabel;

  /// No description provided for @consentKvkkCore.
  ///
  /// In en, this message translates to:
  /// **'Core service & privacy notice acknowledgement'**
  String get consentKvkkCore;

  /// No description provided for @consentAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Privacy-preserving product analytics (optional)'**
  String get consentAnalytics;

  /// No description provided for @consentGroupProjection.
  ///
  /// In en, this message translates to:
  /// **'Permitted summary projection in chosen groups'**
  String get consentGroupProjection;

  /// No description provided for @consentExternalShare.
  ///
  /// In en, this message translates to:
  /// **'External share card generation consent'**
  String get consentExternalShare;

  /// No description provided for @saveProfileAndConsent.
  ///
  /// In en, this message translates to:
  /// **'Save profile & consents'**
  String get saveProfileAndConsent;

  /// No description provided for @profileConsentSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile and consents saved'**
  String get profileConsentSaved;

  /// No description provided for @supportSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'In-App Support / Report Issue'**
  String get supportSectionTitle;

  /// No description provided for @supportMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Briefly describe the issue (do not include sensitive logs)'**
  String get supportMessageHint;

  /// No description provided for @supportSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get supportSendAction;

  /// No description provided for @supportSentMessage.
  ///
  /// In en, this message translates to:
  /// **'Support request recorded without personal measurement payloads.'**
  String get supportSentMessage;

  /// No description provided for @discardDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard draft?'**
  String get discardDraftTitle;

  /// No description provided for @discardDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Discard your unsaved entry changes?'**
  String get discardDraftMessage;

  /// No description provided for @discardDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardDraftAction;

  /// No description provided for @stayInEditorAction.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get stayInEditorAction;

  /// No description provided for @quickEntryTooltip.
  ///
  /// In en, this message translates to:
  /// **'New log'**
  String get quickEntryTooltip;

  /// No description provided for @addTrackerSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you want to count?'**
  String get addTrackerSheetTitle;

  /// No description provided for @customTemplateLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customTemplateLabel;

  /// No description provided for @changeTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeTemplateAction;

  /// No description provided for @trackerNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Morning run'**
  String get trackerNamePlaceholder;

  /// No description provided for @onlyVisibleToMe.
  ///
  /// In en, this message translates to:
  /// **'Only visible to me'**
  String get onlyVisibleToMe;

  /// No description provided for @customizeMetricsLabel.
  ///
  /// In en, this message translates to:
  /// **'Customize metrics'**
  String get customizeMetricsLabel;

  /// No description provided for @logAction.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get logAction;

  /// No description provided for @addOptionalNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addOptionalNote;

  /// No description provided for @editedTag.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get editedTag;

  /// No description provided for @noGroupContributions.
  ///
  /// In en, this message translates to:
  /// **'This entry has not been shared with any group yet.'**
  String get noGroupContributions;

  /// No description provided for @revokeShareAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke share'**
  String get revokeShareAction;

  /// No description provided for @homeSummaryCounts.
  ///
  /// In en, this message translates to:
  /// **'{trackers, plural, =1{1 tracker} other{{trackers} trackers}} · {entries} today'**
  String homeSummaryCounts(int trackers, int entries);

  /// No description provided for @membersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String membersCountLabel(int count);

  /// No description provided for @emptyHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your first count'**
  String get emptyHeroTitle;

  /// No description provided for @emptyHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a template, log in seconds.'**
  String get emptyHeroSubtitle;

  /// No description provided for @heatmapNoDataLegend.
  ///
  /// In en, this message translates to:
  /// **'–: no data'**
  String get heatmapNoDataLegend;

  /// No description provided for @heatmapZeroLegend.
  ///
  /// In en, this message translates to:
  /// **'0: zero logged'**
  String get heatmapZeroLegend;

  /// No description provided for @quickLogPrompt.
  ///
  /// In en, this message translates to:
  /// **'What did you count today?'**
  String get quickLogPrompt;

  /// No description provided for @inviteFriendsCta.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteFriendsCta;

  /// No description provided for @privateBadge.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get privateBadge;

  /// No description provided for @proBadge.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get proBadge;

  /// No description provided for @profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings & Data'**
  String get profileSettingsTitle;

  /// No description provided for @crewSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get crewSectionLabel;

  /// No description provided for @seeAllAction.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAllAction;

  /// No description provided for @rawEntriesStayPrivate.
  ///
  /// In en, this message translates to:
  /// **'Raw entries stay private'**
  String get rawEntriesStayPrivate;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @logItAction.
  ///
  /// In en, this message translates to:
  /// **'Log it'**
  String get logItAction;

  /// No description provided for @todayStripTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayStripTitle;

  /// No description provided for @cheerBackAction.
  ///
  /// In en, this message translates to:
  /// **'Cheer back'**
  String get cheerBackAction;

  /// No description provided for @personalFeedGroup.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personalFeedGroup;

  /// No description provided for @loggedActivity.
  ///
  /// In en, this message translates to:
  /// **'{actor} logged {activity}'**
  String loggedActivity(String actor, String activity);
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
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
