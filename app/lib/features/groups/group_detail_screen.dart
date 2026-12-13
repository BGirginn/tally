import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../tracking/domain/metric_catalog.dart';
import 'domain/group_models.dart';
import 'group_controller.dart';

class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  String? _selectedLeaderboardTrackerId;
  LeaderboardCriterion _criterion = LeaderboardCriterion.total;
  bool _timerOnly = false;
  bool _creatingInvite = false;

  Future<void> _copyInvite(GroupController commands) async {
    if (_creatingInvite) return;
    setState(() => _creatingInvite = true);
    final strings = AppLocalizations.of(context);
    var message = strings.inviteFailed;
    try {
      final link = await commands.createInviteLink(widget.groupId);
      if (!mounted) return;
      if (link != null) {
        await Clipboard.setData(ClipboardData(text: link.toString()));
        message = strings.copiedToClipboard;
      }
    } on PlatformException {
      message = strings.inviteFailed;
    } finally {
      if (mounted) {
        setState(() => _creatingInvite = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(groupsProvider);
    final group = groups.where((g) => g.id == widget.groupId).firstOrNull;
    final commands = ref.read(groupsProvider.notifier);
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;

    if (group == null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(title: Text(strings.groups)),
        body: Center(
          child: Text(
            strings.noGroups,
            style: TallyTypography.body(t, color: t.textSecondary),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(
          title: Text(
            group.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TallyTypography.sectionTitle(t),
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (value) async {
                switch (value) {
                  case 'add':
                    await _addGroupTracker(context, commands, group);
                  case 'share_tpl':
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                      ClipboardData(text: encodeGroupTemplateShareCode(group)),
                    );
                    if (context.mounted) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(strings.templateCodeCopied)),
                      );
                    }
                  case 'leave':
                    await _leaveGroup(context, commands, group);
                }
              },
              itemBuilder: (_) => [
                if (group.currentUserCanManage)
                  PopupMenuItem(
                    value: 'add',
                    child: Text(strings.addGroupTracker),
                  ),
                PopupMenuItem(
                  value: 'share_tpl',
                  child: Text(strings.shareGroupTemplate),
                ),
                PopupMenuItem(value: 'leave', child: Text(strings.leaveGroup)),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: t.accent,
            labelColor: t.accent,
            unselectedLabelColor: t.textSecondary,
            dividerColor: t.border,
            labelStyle: TallyTypography.label(t),
            tabs: [
              Tab(text: strings.sharedTrackersTab),
              Tab(text: strings.groupFeedTab),
              Tab(text: strings.leaderboardTab),
              Tab(text: strings.membersTab),
              Tab(text: strings.challengesTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTrackersTab(context, commands, group, strings),
            _buildFeedTab(context, commands, group, strings),
            _buildLeaderboardTab(context, commands, group, strings),
            _buildMembersTab(context, group, strings),
            _buildChallengesTab(context, commands, group, strings),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackersTab(
    BuildContext context,
    GroupController commands,
    Group group,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    final memberCount = group.remoteMemberCount ?? group.members.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: TallySpacing.xs,
                runSpacing: TallySpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (group.inviteCode.isEmpty && group.currentUserCanManage)
                    SecondaryButton(
                      label: strings.copyInviteLink,
                      icon: Icons.link_rounded,
                      onPressed: _creatingInvite
                          ? null
                          : () => _copyInvite(commands),
                    ),
                  if (group.inviteCode.isNotEmpty)
                    TallyChip(
                      icon: Icons.key_outlined,
                      compact: true,
                      selected: true,
                      label: strings.inviteCodeLabel(group.inviteCode),
                    ),
                  TallyChip(
                    icon: Icons.people_outline_rounded,
                    compact: true,
                    label: strings.membersCountLabel(memberCount),
                  ),
                ],
              ),
              if (group.description.isNotEmpty) ...[
                const SizedBox(height: TallySpacing.xs),
                Text(
                  group.description,
                  style: TallyTypography.body(t, color: t.textSecondary),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: TallySpacing.cardGap),
        if (group.currentUserCanManage) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PrimaryButton(
              label: strings.addGroupTracker,
              icon: Icons.add_rounded,
              onPressed: () => _addGroupTracker(context, commands, group),
            ),
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
        if (group.trackers.isEmpty && group.remoteTrackerNames.isEmpty)
          AppCard(
            child: Text(
              strings.noTrackers,
              style: TallyTypography.body(t, color: t.textSecondary),
            ),
          ),
        for (final title in group.remoteTrackerNames) ...[
          AppCard(
            child: Row(
              children: [
                Icon(Icons.track_changes_outlined, color: t.accent, size: 20),
                const SizedBox(width: TallySpacing.sm),
                Expanded(
                  child: Text(title, style: TallyTypography.cardTitle(t)),
                ),
              ],
            ),
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
        for (final tracker in group.trackers) ...[
          _GroupTrackerCard(
            group: group,
            tracker: tracker,
            onToggleJoin: () =>
                commands.toggleJoinGroupTracker(group.id, tracker.id),
            onAddContribution: () =>
                _addContribution(context, commands, group, tracker),
            onToggleCompetition: group.currentUserCanManage
                ? () => commands.toggleCompetition(group.id, tracker.id)
                : null,
            onToggleBreakdown: group.currentUserCanManage
                ? () => commands.toggleShowMemberBreakdown(group.id, tracker.id)
                : null,
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
      ],
    );
  }

  Widget _buildFeedTab(
    BuildContext context,
    GroupController commands,
    Group group,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    final trackerMap = {for (final tr in group.trackers) tr.id: tr};
    final events = buildGroupFeedEvents(group);
    final currentUserId = group.currentUser?.id;
    final season = computeGroupSeasonSummary(group, DateTime.now().toUtc());

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      children: [
        if (season.totalEntries > 0) ...[
          AppCard(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.seasonSummaryTitle,
                  style: TallyTypography.sectionTitle(t),
                ),
                const SizedBox(height: TallySpacing.xs / 2),
                Text(
                  strings.seasonSummaryBody(
                    season.totalEntries,
                    season.activeMemberCount,
                  ),
                  style: TallyTypography.body(t, color: t.textSecondary),
                ),
                if (season.mostConsistentMemberName != null ||
                    season.recordDayIso != null) ...[
                  const SizedBox(height: TallySpacing.xs),
                  Wrap(
                    spacing: TallySpacing.xs,
                    runSpacing: TallySpacing.xs,
                    children: [
                      if (season.mostConsistentMemberName != null)
                        TallyChip(
                          compact: true,
                          selected: true,
                          label: strings.seasonMostConsistent(
                            season.mostConsistentMemberName!,
                          ),
                        ),
                      if (season.recordDayIso != null)
                        TallyChip(
                          compact: true,
                          label: strings.seasonRecordDay(
                            season.recordDayIso!,
                            season.recordDayCount,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
        for (final item in group.feed) ...[
          AppCard(
            child: Row(
              children: [
                TallyAvatar(name: item.actor, size: 40, hasStreakRing: true),
                const SizedBox(width: TallySpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.actor, style: TallyTypography.cardTitle(t)),
                      Text(switch (item.type) {
                        'entry_shared' => strings.remoteEntry,
                        'group_goal_completed' => strings.remoteGoal,
                        'streak_milestone' => strings.remoteStreak,
                        'season_summary' => strings.remoteSeason,
                        _ => strings.groupFeedTab,
                      }, style: TallyTypography.caption(t)),
                    ],
                  ),
                ),
                Text(
                  MaterialLocalizations.of(context)
                      .formatShortDate(item.timestamp.toLocal()),
                  style: TallyTypography.caption(t),
                ),
              ],
            ),
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
        if (events.isEmpty && group.feed.isEmpty)
          AppCard(
            child: Text(
              strings.noFeedEvents,
              style: TallyTypography.body(t, color: t.textSecondary),
            ),
          )
        else
          for (final event in events) ...[
            if (event.type == GroupFeedEventType.groupGoalCompleted)
              AppCard(
                highlighted: true,
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_outlined, color: t.accent),
                    const SizedBox(width: TallySpacing.sm),
                    Expanded(
                      child: Text(
                        strings.groupGoalCompletedBanner(event.trackerName),
                        style: TallyTypography.cardTitle(t),
                      ),
                    ),
                  ],
                ),
              )
            else if (event.contribution != null)
              () {
                final item = event.contribution!;
                final tracker = trackerMap[item.groupTrackerId];
                final sourceLabel = item.source == EntrySource.timer
                    ? strings.sourceTimer
                    : strings.sourceManual;
                final formattedAmount = item.amount.format(
                  decimalSeparator: strings.decimalSeparator,
                );
                return FeedCard(
                  actorName: item.memberName,
                  headline:
                      '${item.memberName} · ${_formatContribution(tracker, item.amount, strings.decimalSeparator)}',
                  subtitle:
                      '${tracker?.name ?? ''} · ${_formatTime(context, item.occurredAtUtc)}',
                  metricValue: formattedAmount,
                  metricUnit: tracker == null || tracker.unit.isEmpty
                      ? null
                      : tracker.unit,
                  streakLabel: sourceLabel,
                  hasStreakRing: item.source == EntrySource.timer,
                  footerExtra: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: TallySpacing.xs,
                        runSpacing: TallySpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final emoji in allowedGroupReactions)
                            () {
                              final actors =
                                  item.reactions[emoji] ?? const <String>{};
                              final selected =
                                  currentUserId != null &&
                                  actors.contains(currentUserId);
                              return TallyChip(
                                compact: true,
                                selected: selected,
                                label: actors.isEmpty
                                    ? emoji
                                    : '$emoji ${actors.length}',
                                onTap: () {
                                  TallyHaptics.reaction();
                                  unawaited(
                                    commands.toggleReaction(
                                      group.id,
                                      item.id,
                                      emoji,
                                    ),
                                  );
                                },
                              );
                            }(),
                          PopupMenuButton<GroupQuickCheer>(
                            tooltip: strings.sendQuickCheer,
                            onSelected: (cheer) => commands.sendQuickCheer(
                              group.id,
                              item.id,
                              cheer,
                              DateTime.now().toUtc(),
                            ),
                            itemBuilder: (_) => [
                              for (final cheer in GroupQuickCheer.values)
                                PopupMenuItem(
                                  value: cheer,
                                  child: Text(_cheerLabel(strings, cheer)),
                                ),
                            ],
                            child: TallyChip(
                              compact: true,
                              icon: Icons.chat_bubble_outline_rounded,
                              label: strings.sendQuickCheer,
                            ),
                          ),
                          if (item.memberId == currentUserId)
                            SecondaryButton(
                              label: strings.revokeShare,
                              onPressed: () => commands.revokeContribution(
                                group.id,
                                item.id,
                              ),
                            ),
                        ],
                      ),
                      if (item.cheers.isNotEmpty) ...[
                        const SizedBox(height: TallySpacing.xs),
                        Wrap(
                          spacing: TallySpacing.xs,
                          runSpacing: TallySpacing.xs,
                          children: [
                            for (final cheerItem in item.cheers)
                              TallyChip(
                                compact: true,
                                label:
                                    '${cheerItem.senderName}: ${_cheerLabel(strings, cheerItem.cheer)}',
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }(),
            const SizedBox(height: TallySpacing.cardGap),
          ],
      ],
    );
  }

  Widget _buildLeaderboardTab(
    BuildContext context,
    GroupController commands,
    Group group,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    if (group.scores.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          TallySpacing.screenH,
          TallySpacing.sm,
          TallySpacing.screenH,
          TallySpacing.scrollBottomClearance,
        ),
        children: [
          for (final row in group.scores) ...[
            AppCard(
              child: Row(
                children: [
                  TallyChip(
                    label: '#${row.rank}',
                    selected: row.rank <= 3,
                    compact: true,
                  ),
                  const SizedBox(width: TallySpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.name, style: TallyTypography.cardTitle(t)),
                        Text(row.tracker, style: TallyTypography.caption(t)),
                      ],
                    ),
                  ),
                  MetricText(value: row.total, compact: true),
                ],
              ),
            ),
            const SizedBox(height: TallySpacing.cardGap),
          ],
        ],
      );
    }
    final trackers = group.trackers;
    if (trackers.isEmpty) {
      return Center(
        child: Text(
          strings.noTrackers,
          style: TallyTypography.body(t, color: t.textSecondary),
        ),
      );
    }
    final selected =
        trackers
            .where((tr) => tr.id == _selectedLeaderboardTrackerId)
            .firstOrNull ??
        trackers.first;
    final rows = computeLeaderboard(
      group,
      selected,
      _criterion,
      decimalSeparator: strings.decimalSeparator,
      timerOnly: _timerOnly,
    );
    final highlights = computeGroupHighlights(
      group,
      DateTime.now().toUtc(),
      decimalSeparator: strings.decimalSeparator,
      timerOnly: _timerOnly,
    );
    final optIn = group.currentUser?.leaderboardOptIn ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      children: [
        Wrap(
          spacing: TallySpacing.xs,
          runSpacing: TallySpacing.xs,
          children: [
            for (final tracker in trackers)
              TallyChip(
                selected: tracker.id == selected.id,
                label: tracker.name,
                icon: trackerIconFor(
                  keyOrName: tracker.name,
                  kind: tracker.metricKind,
                ),
                onTap: () =>
                    setState(() => _selectedLeaderboardTrackerId = tracker.id),
              ),
          ],
        ),
        const SizedBox(height: TallySpacing.sm),
        AppCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.leaderboardOptIn,
              style: TallyTypography.bodyMedium(t),
            ),
            value: optIn,
            onChanged: (_) => commands.toggleLeaderboardOptIn(group.id),
          ),
        ),
        const SizedBox(height: TallySpacing.cardGap),
        if (!selected.competitionEnabled)
          AppCard(
            child: Text(
              strings.competitionDisabled,
              style: TallyTypography.body(t, color: t.textSecondary),
            ),
          )
        else ...[
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            children: [
              TallyChip(
                selected: _criterion == LeaderboardCriterion.total,
                label: strings.criterionTotal,
                onTap: () =>
                    setState(() => _criterion = LeaderboardCriterion.total),
              ),
              TallyChip(
                selected: _criterion == LeaderboardCriterion.frequency,
                label: strings.criterionFrequency,
                onTap: () =>
                    setState(() => _criterion = LeaderboardCriterion.frequency),
              ),
              TallyChip(
                selected: _criterion == LeaderboardCriterion.consistency,
                label: strings.criterionConsistency,
                onTap: () => setState(
                  () => _criterion = LeaderboardCriterion.consistency,
                ),
              ),
              TallyChip(
                selected: _timerOnly,
                icon: Icons.timer_outlined,
                label: strings.leaderboardTimerOnly,
                onTap: () => setState(() => _timerOnly = !_timerOnly),
              ),
            ],
          ),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: TallySpacing.cardGap),
            AppCard(
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.weeklyHighlightsTitle,
                    style: TallyTypography.sectionTitle(t),
                  ),
                  const SizedBox(height: TallySpacing.xs),
                  for (final h in highlights)
                    Padding(
                      padding: const EdgeInsets.only(top: TallySpacing.xs / 2),
                      child: Text(
                        h.isTie
                            ? '${h.trackerName}: ${strings.weeklyHighlightsTie(h.winnerNames.join(', '), h.bestTotalText)}'
                            : '${h.trackerName}: ${strings.weeklyHighlightsWinner(h.winnerNames.first, h.bestTotalText)}',
                        style: TallyTypography.body(t),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: TallySpacing.cardGap),
          if (rows.isEmpty)
            AppCard(
              child: Text(
                strings.noEntries,
                style: TallyTypography.body(t, color: t.textSecondary),
              ),
            )
          else
            for (final row in rows) ...[
              AppCard(
                highlighted: row.rank == 1,
                child: Row(
                  children: [
                    TallyAvatar(
                      name: row.memberName,
                      size: 40,
                      hasStreakRing: row.rank <= 3,
                    ),
                    const SizedBox(width: TallySpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TallyChip(
                                label: '#${row.rank}',
                                selected: row.rank == 1,
                                compact: true,
                              ),
                              const SizedBox(width: TallySpacing.xs),
                              Expanded(
                                child: Text(
                                  row.memberName,
                                  style: TallyTypography.cardTitle(t),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: TallySpacing.xs / 2),
                          Text(
                            strings.activeDaysCount(row.activeDays),
                            style: TallyTypography.caption(t),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: TallySpacing.xs),
                    Text(
                      row.scoreText,
                      style: TallyTypography.cardTitle(t).copyWith(
                        color: t.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.cardGap),
            ],
        ],
      ],
    );
  }

  Widget _buildMembersTab(
    BuildContext context,
    Group group,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    final commands = ref.read(groupsProvider.notifier);
    final nowUtc = DateTime.now().toUtc();
    final muteNudges = group.currentUser?.nudgeOptOut ?? false;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      children: [
        AppCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              strings.muteNudges,
              style: TallyTypography.bodyMedium(t),
            ),
            value: muteNudges,
            onChanged: (_) => commands.toggleNudgeOptOut(group.id),
          ),
        ),
        const SizedBox(height: TallySpacing.cardGap),
        for (final member in group.members)
          () {
            final isBlocked = group.blockedMemberIds.contains(member.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: TallySpacing.cardGap),
              child: AppCard(
                child: Row(
                  children: [
                    TallyAvatar(
                      name: member.displayName,
                      size: 40,
                      hasStreakRing: !isBlocked && member.isCurrentUser,
                    ),
                    const SizedBox(width: TallySpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TallyTypography.cardTitle(t),
                          ),
                          const SizedBox(height: TallySpacing.xs / 2),
                          Wrap(
                            spacing: TallySpacing.xs,
                            runSpacing: TallySpacing.xs / 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _roleLabel(strings, member.role),
                                style: TallyTypography.caption(t),
                              ),
                              if (isBlocked)
                                TallyChip(
                                  compact: true,
                                  label: strings.blockedBadge,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!member.isCurrentUser) ...[
                      if (group.currentUserCanManage) ...[
                        const SizedBox(width: TallySpacing.xs),
                        SecondaryButton(
                          label:
                              member.lastNudgedAtUtc != null &&
                                  !member.canNudgeAt(nowUtc)
                              ? strings.nudgedToday
                              : strings.gentleNudge,
                          onPressed: member.canNudgeAt(nowUtc)
                              ? () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final sent = await commands.sendGentleNudge(
                                    group.id,
                                    member.id,
                                    nowUtc,
                                  );
                                  if (sent && context.mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          strings.nudgeSent(member.displayName),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              : null,
                        ),
                      ],
                      PopupMenuButton<String>(
                        tooltip: strings.memberActions,
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: t.textSecondary,
                        ),
                        onSelected: (action) async {
                          if (action == 'block') {
                            await commands.toggleBlockMember(
                              group.id,
                              member.id,
                            );
                          } else if (action == 'report') {
                            await _reportMember(
                              context,
                              commands,
                              group,
                              member,
                            );
                          } else if (action == 'promote') {
                            await commands.updateMemberRole(
                              group.id,
                              member.id,
                              GroupRole.admin,
                            );
                          } else if (action == 'demote') {
                            await commands.updateMemberRole(
                              group.id,
                              member.id,
                              GroupRole.member,
                            );
                          } else if (action == 'transfer') {
                            final messenger = ScaffoldMessenger.of(context);
                            await commands.transferOwnership(
                              group.id,
                              member.id,
                            );
                            if (context.mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    strings.ownershipTransferred(
                                      member.displayName,
                                    ),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          if (group.currentUser?.role == GroupRole.owner) ...[
                            if (member.role == GroupRole.member)
                              PopupMenuItem(
                                value: 'promote',
                                child: Text(strings.promoteToAdmin),
                              )
                            else if (member.role == GroupRole.admin)
                              PopupMenuItem(
                                value: 'demote',
                                child: Text(strings.demoteToMember),
                              ),
                            PopupMenuItem(
                              value: 'transfer',
                              child: Text(strings.transferOwnership),
                            ),
                          ],
                          PopupMenuItem(
                            value: 'block',
                            child: Text(
                              isBlocked
                                  ? strings.unblockMember
                                  : strings.blockMember,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'report',
                            child: Text(strings.reportMember),
                          ),
                        ],
                      ),
                    ] else
                      TallyChip(
                        compact: true,
                        selected: true,
                        label: _roleLabel(strings, member.role),
                      ),
                  ],
                ),
              ),
            );
          }(),
        const SizedBox(height: TallySpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SecondaryButton(
            label: strings.leaveGroup,
            icon: Icons.exit_to_app_rounded,
            destructive: true,
            onPressed: () => _confirmLeaveGroup(context, commands, group),
          ),
        ),
      ],
    );
  }

  Widget _buildChallengesTab(
    BuildContext context,
    GroupController commands,
    Group group,
    AppLocalizations strings,
  ) {
    final t = context.tallyTokens;
    final sep = strings.decimalSeparator;
    final trackerMap = {for (final tr in group.trackers) tr.id: tr};
    final currentUserId = group.currentUser?.id;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TallySpacing.screenH,
        TallySpacing.sm,
        TallySpacing.screenH,
        TallySpacing.scrollBottomClearance,
      ),
      children: [
        if (group.currentUserCanManage && group.trackers.isNotEmpty) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PrimaryButton(
              label: strings.createChallenge,
              icon: Icons.flag_outlined,
              onPressed: () => _createChallenge(context, commands, group),
            ),
          ),
          const SizedBox(height: TallySpacing.cardGap),
        ],
        if (group.challenges.isEmpty)
          AppCard(
            child: Text(
              strings.noChallenges,
              style: TallyTypography.body(t, color: t.textSecondary),
            ),
          )
        else
          for (final challenge in group.challenges)
            () {
              final tracker = trackerMap[challenge.groupTrackerId];
              final rows = evaluateGroupChallenge(group, challenge);
              final isJoined =
                  currentUserId != null &&
                  challenge.participantIds.contains(currentUserId);
              final unitSuffix = tracker == null || tracker.unit.isEmpty
                  ? ''
                  : ' ${tracker.unit}';
              final targetText =
                  '${challenge.targetTotal.format(decimalSeparator: sep)}$unitSuffix';

              return Padding(
                padding: const EdgeInsets.only(bottom: TallySpacing.cardGap),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              challenge.title,
                              style: TallyTypography.sectionTitle(t),
                            ),
                          ),
                          TallyChip(
                            selected: isJoined,
                            compact: true,
                            label: isJoined
                                ? strings.leaveChallenge
                                : strings.joinChallenge,
                            onTap: () => commands.toggleJoinChallenge(
                              group.id,
                              challenge.id,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: TallySpacing.xs),
                      Wrap(
                        spacing: TallySpacing.xs,
                        runSpacing: TallySpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${tracker?.name ?? ''} · $targetText',
                            style: TallyTypography.body(
                              t,
                              color: t.textSecondary,
                            ),
                          ),
                          if (challenge.timerOnly)
                            TallyChip(
                              compact: true,
                              label: strings.challengeTimerOnly,
                            ),
                          if (!challenge.showRanking)
                            TallyChip(
                              compact: true,
                              label: strings.challengeFinishersMode,
                            ),
                        ],
                      ),
                      const SizedBox(height: TallySpacing.sm),
                      for (final row in rows)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: TallySpacing.xs,
                          ),
                          child: Row(
                            children: [
                              TallyAvatar(
                                name: row.memberName,
                                size: 32,
                                hasStreakRing: row.completed,
                              ),
                              const SizedBox(width: TallySpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row.rank != null
                                          ? '#${row.rank} ${row.memberName}'
                                          : row.memberName,
                                      style: TallyTypography.cardTitle(t),
                                    ),
                                    Text(
                                      '${row.total.format(decimalSeparator: sep)}$unitSuffix',
                                      style: TallyTypography.caption(t),
                                    ),
                                  ],
                                ),
                              ),
                              Wrap(
                                spacing: TallySpacing.xs,
                                children: [
                                  if (row.hasUnderReview)
                                    TallyChip(
                                      compact: true,
                                      label: strings.challengeUnderReview,
                                    ),
                                  if (row.completed)
                                    TallyChip(
                                      compact: true,
                                      selected: true,
                                      icon: Icons.check_circle_outline_rounded,
                                      label: strings.challengeCompletedBadge,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }(),
        const SizedBox(height: TallySpacing.sm),
        SectionHeader(
          title: strings.groupEventsTitle,
          actionLabel: group.currentUserCanManage
              ? strings.createEventAction
              : null,
          onAction: group.currentUserCanManage
              ? () => _createEvent(context, commands, group)
              : null,
        ),
        const SizedBox(height: TallySpacing.xs),
        if (group.events.isEmpty)
          AppCard(
            child: Text(
              strings.noGroupEvents,
              style: TallyTypography.body(t, color: t.textSecondary),
            ),
          )
        else
          for (final ev in group.events)
            () {
              final attending =
                  currentUserId != null &&
                  ev.rsvpMemberIds.contains(currentUserId);
              return Padding(
                padding: const EdgeInsets.only(bottom: TallySpacing.cardGap),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ev.title,
                              style: TallyTypography.cardTitle(t),
                            ),
                          ),
                          if (ev.cancelled)
                            TallyChip(
                              compact: true,
                              label: strings.eventCancelledBadge,
                            )
                          else
                            TallyChip(
                              compact: true,
                              selected: attending,
                              label: attending
                                  ? strings.eventRsvpGoing
                                  : strings.eventRsvpJoin,
                              onTap: () =>
                                  commands.toggleEventRsvp(group.id, ev.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: TallySpacing.xs / 2),
                      Text(
                        '${_formatTime(context, ev.startsAtUtc)} · ${strings.eventAttendeesCount(ev.rsvpMemberIds.length)}',
                        style: TallyTypography.caption(t),
                      ),
                      if (ev.description.isNotEmpty) ...[
                        const SizedBox(height: TallySpacing.xs),
                        Text(ev.description, style: TallyTypography.body(t)),
                      ],
                      if (group.currentUserCanManage && !ev.cancelled) ...[
                        const SizedBox(height: TallySpacing.xs),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: SecondaryButton(
                            label: strings.cancelEventAction,
                            destructive: true,
                            onPressed: () =>
                                commands.cancelEvent(group.id, ev.id),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }(),
      ],
    );
  }

  String _cheerLabel(AppLocalizations strings, GroupQuickCheer cheer) =>
      switch (cheer) {
        GroupQuickCheer.greatGoing => strings.cheerGreatGoing,
        GroupQuickCheer.studyTogether => strings.cheerStudyTogether,
        GroupQuickCheer.keepItUp => strings.cheerKeepItUp,
      };

  String _roleLabel(AppLocalizations strings, GroupRole role) => switch (role) {
    GroupRole.owner => strings.roleOwner,
    GroupRole.admin => strings.roleAdmin,
    GroupRole.member => strings.roleMember,
  };

  String _formatContribution(
    GroupTracker? tracker,
    ExactDecimal amount,
    String sep,
  ) {
    final text = amount.format(decimalSeparator: sep);
    if (tracker == null || tracker.unit.isEmpty) return text;
    return '$text ${tracker.unit}';
  }

  String _formatTime(BuildContext context, DateTime dt) {
    final local = dt.toLocal();
    final loc = MaterialLocalizations.of(context);
    final day = loc.formatCompactDate(local);
    final hour = loc.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: true,
    );
    return '$day $hour';
  }

  Future<void> _addGroupTracker(
    BuildContext context,
    GroupController commands,
    Group group,
  ) => showDialog<void>(
    context: context,
    builder: (_) => _AddGroupTrackerDialog(commands: commands, group: group),
  );

  Future<void> _addContribution(
    BuildContext context,
    GroupController commands,
    Group group,
    GroupTracker tracker,
  ) => showDialog<void>(
    context: context,
    builder: (_) => _AddContributionDialog(
      commands: commands,
      group: group,
      tracker: tracker,
    ),
  );

  Future<void> _createChallenge(
    BuildContext context,
    GroupController commands,
    Group group,
  ) => showDialog<void>(
    context: context,
    builder: (_) => _CreateChallengeDialog(commands: commands, group: group),
  );

  Future<void> _createEvent(
    BuildContext context,
    GroupController commands,
    Group group,
  ) => showDialog<void>(
    context: context,
    builder: (_) => _CreateEventDialog(commands: commands, group: group),
  );

  Future<void> _confirmLeaveGroup(
    BuildContext context,
    GroupController commands,
    Group group,
  ) async {
    final strings = AppLocalizations.of(context);
    final me = group.currentUser;
    if (me?.role == GroupRole.owner && group.members.length > 1) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.ownerCannotLeave)));
      return;
    }
    var keepContributions = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final t = dialogContext.tallyTokens;
          return AlertDialog(
            scrollable: true,
            title: Text(
              strings.leaveGroupConfirmTitle,
              style: TallyTypography.sectionTitle(t),
            ),
            content: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                keepContributions
                    ? strings.leaveGroupKeepAnonymous
                    : strings.leaveGroupRemoveContributions,
                style: TallyTypography.body(t),
              ),
              value: keepContributions,
              onChanged: (v) => setDialogState(() => keepContributions = v),
            ),
            actions: [
              SecondaryButton(
                label: strings.cancel,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              SecondaryButton(
                label: strings.leaveGroup,
                destructive: true,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await commands.leaveGroup(group.id, keepContributions: keepContributions);
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _reportMember(
    BuildContext context,
    GroupController commands,
    Group group,
    GroupMember member,
  ) => showDialog<void>(
    context: context,
    builder: (_) =>
        _ReportMemberDialog(commands: commands, group: group, member: member),
  );

  Future<void> _leaveGroup(
    BuildContext context,
    GroupController commands,
    Group group,
  ) async {
    final strings = AppLocalizations.of(context);
    try {
      await commands.leaveGroup(group.id);
      if (context.mounted) Navigator.of(context).pop();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.ownerCannotLeave)));
      }
    }
  }
}

class _AddGroupTrackerDialog extends StatefulWidget {
  const _AddGroupTrackerDialog({required this.commands, required this.group});

  final GroupController commands;
  final Group group;

  @override
  State<_AddGroupTrackerDialog> createState() => _AddGroupTrackerDialogState();
}

class _AddGroupTrackerDialogState extends State<_AddGroupTrackerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _goalController = TextEditingController();
  var _kind = MetricKind.number;
  var _competition = false;
  var _initialized = false;

  static const _shareableKinds = [
    MetricKind.number,
    MetricKind.counter,
    MetricKind.duration,
    MetricKind.distance,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _unitController.text = AppLocalizations.of(context).defaultUnit;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  String _kindLabel(AppLocalizations strings, MetricKind kind) =>
      switch (kind) {
        MetricKind.number => strings.kindNumber,
        MetricKind.counter => strings.kindCounter,
        MetricKind.duration => strings.kindDuration,
        MetricKind.distance => strings.kindDistance,
        MetricKind.mass => strings.kindMass,
        MetricKind.energy => strings.kindEnergy,
        MetricKind.boolean => strings.kindBoolean,
        MetricKind.category => strings.kindCategory,
        MetricKind.text => strings.kindText,
        MetricKind.datetime => strings.kindDatetime,
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.addGroupTracker,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(labelText: strings.trackerName),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? strings.missingName : null,
            ),
            const SizedBox(height: TallySpacing.sm),
            DropdownButtonFormField<MetricKind>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: strings.metricType),
              items: [
                for (final item in _shareableKinds)
                  DropdownMenuItem(
                    value: item,
                    child: Text(_kindLabel(strings, item)),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _kind = value;
                  final canonical = canonicalUnitForKind(value);
                  if (canonical != null) _unitController.text = canonical;
                });
              },
            ),
            const SizedBox(height: TallySpacing.sm),
            TextFormField(
              controller: _unitController,
              decoration: InputDecoration(labelText: strings.unit),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? strings.missingUnit : null,
            ),
            const SizedBox(height: TallySpacing.sm),
            TextFormField(
              controller: _goalController,
              decoration: InputDecoration(
                labelText: strings.pooledGoalOptional,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final raw = (value ?? '').trim();
                if (raw.isEmpty) return null;
                final parsed = ExactDecimal.tryParse(
                  raw,
                  maxScale: 2,
                  allowNegative: false,
                  allowZero: false,
                );
                return parsed == null ? strings.invalidAmount : null;
              },
            ),
            const SizedBox(height: TallySpacing.xs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                strings.competitionSwitch,
                style: TallyTypography.bodyMedium(t),
              ),
              value: _competition,
              onChanged: (v) => setState(() => _competition = v),
            ),
          ],
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.create,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            final goalRaw = _goalController.text.trim();
            final goal = goalRaw.isEmpty
                ? null
                : ExactDecimal.tryParse(
                    goalRaw,
                    maxScale: 2,
                    allowNegative: false,
                    allowZero: false,
                  );
            await widget.commands.addGroupTracker(
              widget.group.id,
              name: _nameController.text,
              metricKind: _kind,
              unit: _unitController.text,
              precision: _kind == MetricKind.counter ? 0 : 2,
              competitionEnabled: _competition,
              pooledGoalTarget: goal,
            );
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}

class _AddContributionDialog extends StatefulWidget {
  const _AddContributionDialog({
    required this.commands,
    required this.group,
    required this.tracker,
  });

  final GroupController commands;
  final Group group;
  final GroupTracker tracker;

  @override
  State<_AddContributionDialog> createState() => _AddContributionDialogState();
}

class _AddContributionDialogState extends State<_AddContributionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        '${widget.tracker.name} · ${strings.addContribution}',
        style: TallyTypography.sectionTitle(t),
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _amountController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: strings.amount,
            suffixText: widget.tracker.unit.isEmpty
                ? null
                : widget.tracker.unit,
          ),
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.tracker.precision > 0,
          ),
          validator: (raw) {
            final parsed = ExactDecimal.tryParse(
              raw ?? '',
              maxScale: widget.tracker.precision,
              allowNegative: false,
              allowZero: false,
            );
            return parsed == null ? strings.invalidTypedValue : null;
          },
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.save,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            final parsed = ExactDecimal.tryParse(
              _amountController.text,
              maxScale: widget.tracker.precision,
              allowNegative: false,
              allowZero: false,
            )!;
            await widget.commands.shareContribution(
              groupId: widget.group.id,
              groupTrackerId: widget.tracker.id,
              entryId: const Uuid().v4(),
              amount: parsed,
              occurredAtUtc: DateTime.now().toUtc(),
            );
            TallyHaptics.logEntry();
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}

class _GroupTrackerCard extends StatelessWidget {
  const _GroupTrackerCard({
    required this.group,
    required this.tracker,
    required this.onToggleJoin,
    required this.onAddContribution,
    this.onToggleCompetition,
    this.onToggleBreakdown,
  });

  final Group group;
  final GroupTracker tracker;
  final VoidCallback onToggleJoin;
  final VoidCallback onAddContribution;
  final VoidCallback? onToggleCompetition;
  final VoidCallback? onToggleBreakdown;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final sep = strings.decimalSeparator;
    final pooled = groupPooledTotal(group, tracker);
    final pooledNumber = pooled.format(decimalSeparator: sep);
    final pooledText = tracker.unit.isEmpty
        ? pooledNumber
        : '$pooledNumber ${tracker.unit}';
    final goalTarget = tracker.pooledGoalTarget;
    final goalTargetText = goalTarget == null
        ? null
        : (tracker.unit.isEmpty
              ? goalTarget.format(decimalSeparator: sep)
              : '${goalTarget.format(decimalSeparator: sep)} ${tracker.unit}');
    final progress = goalTarget == null || goalTarget.isZero
        ? null
        : (pooled.scaled.toDouble() / goalTarget.scaled.toDouble()).clamp(
            0.0,
            1.0,
          );
    final breakdown = groupMemberBreakdown(group, tracker);
    final iconData = trackerIconFor(
      keyOrName: tracker.name,
      kind: tracker.metricKind,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: TallySpacing.touchMin,
                height: TallySpacing.touchMin,
                decoration: BoxDecoration(
                  color: t.accentPillBg,
                  borderRadius: TallyRadii.innerRadius,
                  border: Border.all(color: t.borderGlass),
                ),
                child: Icon(iconData, size: 20, color: t.accent),
              ),
              const SizedBox(width: TallySpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tracker.name, style: TallyTypography.cardTitle(t)),
                    Text(
                      strings.pooledTotal(pooledText),
                      style: TallyTypography.caption(t),
                    ),
                  ],
                ),
              ),
              TallyChip(
                compact: true,
                selected: tracker.joinedByCurrentUser,
                label: tracker.joinedByCurrentUser
                    ? strings.joinedTracker
                    : strings.joinTracker,
                onTap: onToggleJoin,
              ),
            ],
          ),
          const SizedBox(height: TallySpacing.sm),
          MetricText(
            value: pooledNumber,
            unit: tracker.unit.isEmpty ? null : tracker.unit,
            compact: true,
          ),
          if (goalTargetText != null && progress != null) ...[
            const SizedBox(height: TallySpacing.xs),
            Text(
              strings.pooledGoal(pooledText, goalTargetText),
              style: TallyTypography.caption(t),
            ),
            const SizedBox(height: TallySpacing.xs / 2),
            ClipRRect(
              borderRadius: TallyRadii.pillRadius,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                color: t.accent,
                backgroundColor: t.surface2,
              ),
            ),
          ],
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: TallySpacing.xs),
            for (final item in breakdown)
              Text(
                '${item.memberName}: ${item.total.format(decimalSeparator: sep)}${tracker.unit.isEmpty ? '' : ' ${tracker.unit}'}',
                style: TallyTypography.caption(t, color: t.textPrimary),
              ),
          ],
          const SizedBox(height: TallySpacing.sm),
          Wrap(
            spacing: TallySpacing.xs,
            runSpacing: TallySpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (tracker.joinedByCurrentUser)
                PrimaryButton(
                  label: strings.addContribution,
                  icon: Icons.add_rounded,
                  onPressed: onAddContribution,
                ),
              if (onToggleCompetition != null)
                TallyChip(
                  compact: true,
                  selected: tracker.competitionEnabled,
                  label: strings.competitionSwitch,
                  onTap: onToggleCompetition,
                ),
              if (onToggleBreakdown != null)
                TallyChip(
                  compact: true,
                  selected: tracker.showMemberBreakdown,
                  label: strings.showMemberBreakdown,
                  onTap: onToggleBreakdown,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateChallengeDialog extends StatefulWidget {
  const _CreateChallengeDialog({required this.commands, required this.group});

  final GroupController commands;
  final Group group;

  @override
  State<_CreateChallengeDialog> createState() => _CreateChallengeDialogState();
}

class _CreateChallengeDialogState extends State<_CreateChallengeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  late String _trackerId;
  var _timerOnly = false;
  var _showRanking = false;

  @override
  void initState() {
    super.initState();
    _trackerId = widget.group.trackers.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final selectedTracker = widget.group.trackers
        .where((tr) => tr.id == _trackerId)
        .first;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.createChallenge,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _trackerId,
              decoration: InputDecoration(labelText: strings.sharedTrackersTab),
              items: [
                for (final tr in widget.group.trackers)
                  DropdownMenuItem(value: tr.id, child: Text(tr.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _trackerId = value);
              },
            ),
            const SizedBox(height: TallySpacing.sm),
            TextFormField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: strings.challengeTitleLabel,
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? strings.missingName : null,
            ),
            const SizedBox(height: TallySpacing.sm),
            TextFormField(
              controller: _targetController,
              decoration: InputDecoration(
                labelText: strings.challengeTargetLabel,
                suffixText: selectedTracker.unit.isEmpty
                    ? null
                    : selectedTracker.unit,
              ),
              keyboardType: TextInputType.numberWithOptions(
                decimal: selectedTracker.precision > 0,
              ),
              validator: (raw) {
                final parsed = ExactDecimal.tryParse(
                  raw ?? '',
                  maxScale: selectedTracker.precision,
                  allowNegative: false,
                  allowZero: false,
                );
                return parsed == null ? strings.invalidAmount : null;
              },
            ),
            const SizedBox(height: TallySpacing.xs),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                strings.challengeTimerOnly,
                style: TallyTypography.bodyMedium(t),
              ),
              value: _timerOnly,
              onChanged: (v) => setState(() => _timerOnly = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                strings.challengeShowRanking,
                style: TallyTypography.bodyMedium(t),
              ),
              value: _showRanking,
              onChanged: (v) => setState(() => _showRanking = v),
            ),
          ],
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.create,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            final target = ExactDecimal.tryParse(
              _targetController.text,
              maxScale: selectedTracker.precision,
              allowNegative: false,
              allowZero: false,
            )!;
            final now = DateTime.now().toUtc();
            await widget.commands.createChallenge(
              widget.group.id,
              groupTrackerId: _trackerId,
              title: _titleController.text,
              targetTotal: target,
              startsAtUtc: now.subtract(const Duration(minutes: 1)),
              endsAtUtc: now.add(const Duration(days: 7)),
              timerOnly: _timerOnly,
              showRanking: _showRanking,
            );
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}

class _ReportMemberDialog extends StatefulWidget {
  const _ReportMemberDialog({
    required this.commands,
    required this.group,
    required this.member,
  });

  final GroupController commands;
  final Group group;
  final GroupMember member;

  @override
  State<_ReportMemberDialog> createState() => _ReportMemberDialogState();
}

class _ReportMemberDialogState extends State<_ReportMemberDialog> {
  var _reason = GroupReportReason.spam;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        '${strings.reportMember} · ${widget.member.displayName}',
        style: TallyTypography.sectionTitle(t),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<GroupReportReason>(
            initialValue: _reason,
            items: [
              DropdownMenuItem(
                value: GroupReportReason.spam,
                child: Text(strings.reportReasonSpam),
              ),
              DropdownMenuItem(
                value: GroupReportReason.suspiciousEntry,
                child: Text(strings.reportReasonSuspicious),
              ),
              DropdownMenuItem(
                value: GroupReportReason.harassment,
                child: Text(strings.reportReasonHarassment),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _reason = value);
            },
          ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.reportMember,
          onPressed: () async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            await widget.commands.submitReport(
              widget.group.id,
              targetMemberId: widget.member.id,
              reason: _reason,
              nowUtc: DateTime.now().toUtc(),
            );
            if (!mounted) return;
            navigator.pop();
            messenger.showSnackBar(
              SnackBar(content: Text(strings.reportSubmitted)),
            );
          },
        ),
      ],
    );
  }
}

class _CreateEventDialog extends StatefulWidget {
  const _CreateEventDialog({required this.commands, required this.group});

  final GroupController commands;
  final Group group;

  @override
  State<_CreateEventDialog> createState() => _CreateEventDialogState();
}

class _CreateEventDialogState extends State<_CreateEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.createEventAction,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _titleController,
              autofocus: true,
              decoration: InputDecoration(labelText: strings.eventTitleLabel),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? strings.missingName : null,
            ),
            const SizedBox(height: TallySpacing.sm),
            TextField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: strings.eventDescriptionLabel,
              ),
            ),
          ],
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.create,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            final now = DateTime.now().toUtc();
            await widget.commands.createEvent(
              widget.group.id,
              title: _titleController.text,
              description: _descController.text,
              startsAtUtc: now.add(const Duration(days: 1)),
              endsAtUtc: now.add(const Duration(days: 1, hours: 1)),
            );
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}
