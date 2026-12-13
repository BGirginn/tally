import 'package:flutter_test/flutter_test.dart';
import 'package:tally/features/groups/domain/group_models.dart';
import 'package:tally/features/groups/group_repository.dart';
import 'package:tally/features/tracking/domain/metric_catalog.dart';

void main() {
  test('deduplicates pooled totals by entryId and rejects private kinds', () {
    final distanceTracker = GroupTracker(
      id: 'gt-1',
      groupId: 'g-1',
      name: 'Club Run',
      metricKey: 'distance',
      metricKind: MetricKind.distance,
      dimensionKey: 'distance',
      unit: 'm',
    );
    final weightTracker = GroupTracker(
      id: 'gt-2',
      groupId: 'g-1',
      name: 'Weight',
      metricKey: 'weight',
      metricKind: MetricKind.mass,
      dimensionKey: 'mass',
      unit: 'g',
    );
    expect(distanceTracker.allowsGroupSharing, isTrue);
    expect(weightTracker.allowsGroupSharing, isFalse);

    final now = DateTime.utc(2026, 12, 12, 10);
    final group = Group(
      id: 'g-1',
      name: 'Runners',
      inviteCode: 'RUN123',
      members: const [
        GroupMember(id: 'm1', displayName: 'Ali', role: GroupRole.owner),
        GroupMember(id: 'm2', displayName: 'Ece', role: GroupRole.member),
      ],
      trackers: [distanceTracker, weightTracker],
      contributions: [
        SharedContribution(
          id: 'c1',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm1',
          memberName: 'Ali',
          entryId: 'entry-shared-1',
          amount: ExactDecimal.tryParse('5000')!,
          occurredAtUtc: now,
        ),
        // Duplicate entryId for the same tracker must only be counted once.
        SharedContribution(
          id: 'c2',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm1',
          memberName: 'Ali',
          entryId: 'entry-shared-1',
          amount: ExactDecimal.tryParse('5000')!,
          occurredAtUtc: now,
        ),
        SharedContribution(
          id: 'c3',
          groupId: 'g-1',
          groupTrackerId: 'gt-1',
          memberId: 'm2',
          memberName: 'Ece',
          entryId: 'entry-shared-2',
          amount: ExactDecimal.tryParse('3250.5', maxScale: 2)!,
          occurredAtUtc: now,
        ),
      ],
    );

    expect(
      groupPooledTotal(group, distanceTracker).toCanonicalString(),
      '8250.5',
    );
    expect(groupPooledTotal(group, weightTracker), ExactDecimal.zero);
  });

  test('computes dense_rank leaderboard with ties, opt-out and criteria', () {
    final pagesTracker = GroupTracker(
      id: 'gt-pages',
      groupId: 'g-1',
      name: 'Pages',
      metricKey: 'pages',
      metricKind: MetricKind.number,
      dimensionKey: 'pages',
      unit: 'pages',
      competitionEnabled: true,
      consistencyTargetDaysPerWeek: 2,
    );
    const noCompTracker = GroupTracker(
      id: 'gt-nocomp',
      groupId: 'g-1',
      name: 'Pages',
      metricKey: 'pages',
      metricKind: MetricKind.number,
      dimensionKey: 'pages',
      unit: 'pages',
      competitionEnabled: false,
    );

    final day1 = DateTime.utc(2026, 12, 7, 10);
    final day2 = DateTime.utc(2026, 12, 8, 10);
    final group = Group(
      id: 'g-1',
      name: 'Book Club',
      inviteCode: 'BOOK01',
      members: const [
        GroupMember(id: 'a', displayName: 'Ada', role: GroupRole.owner),
        GroupMember(id: 'b', displayName: 'Bora', role: GroupRole.member),
        GroupMember(id: 'c', displayName: 'Can', role: GroupRole.member),
        GroupMember(
          id: 'd',
          displayName: 'Deniz',
          role: GroupRole.member,
          leaderboardOptIn: false,
        ),
      ],
      trackers: [pagesTracker, noCompTracker],
      contributions: [
        SharedContribution(
          id: 'c1',
          groupId: 'g-1',
          groupTrackerId: 'gt-pages',
          memberId: 'a',
          memberName: 'Ada',
          entryId: 'e1',
          amount: ExactDecimal.tryParse('10')!,
          occurredAtUtc: day1,
        ),
        SharedContribution(
          id: 'c2',
          groupId: 'g-1',
          groupTrackerId: 'gt-pages',
          memberId: 'b',
          memberName: 'Bora',
          entryId: 'e2',
          amount: ExactDecimal.tryParse('10')!,
          occurredAtUtc: day1,
        ),
        SharedContribution(
          id: 'c3',
          groupId: 'g-1',
          groupTrackerId: 'gt-pages',
          memberId: 'c',
          memberName: 'Can',
          entryId: 'e3',
          amount: ExactDecimal.tryParse('4')!,
          occurredAtUtc: day1,
        ),
        SharedContribution(
          id: 'c4',
          groupId: 'g-1',
          groupTrackerId: 'gt-pages',
          memberId: 'c',
          memberName: 'Can',
          entryId: 'e4',
          amount: ExactDecimal.tryParse('4')!,
          occurredAtUtc: day2,
        ),
        // Opted-out member must not appear in leaderboard rows.
        SharedContribution(
          id: 'c5',
          groupId: 'g-1',
          groupTrackerId: 'gt-pages',
          memberId: 'd',
          memberName: 'Deniz',
          entryId: 'e5',
          amount: ExactDecimal.tryParse('99')!,
          occurredAtUtc: day1,
        ),
      ],
    );

    expect(
      computeLeaderboard(group, noCompTracker, LeaderboardCriterion.total),
      isEmpty,
    );

    final totalRows = computeLeaderboard(
      group,
      pagesTracker,
      LeaderboardCriterion.total,
      decimalSeparator: '.',
    );
    expect(totalRows.map((r) => r.memberId).toList(), ['a', 'b', 'c']);
    // Ties share rank 1 and next rank is 2 (dense_rank).
    expect(totalRows.map((r) => r.rank).toList(), [1, 1, 2]);
    expect(totalRows.first.scoreText, '10 pages');

    final freqRows = computeLeaderboard(
      group,
      pagesTracker,
      LeaderboardCriterion.frequency,
    );
    expect(freqRows.first.memberId, 'c');
    expect(freqRows.first.activeDays, 2);
    expect(freqRows.first.rank, 1);

    final consistencyRows = computeLeaderboard(
      group,
      pagesTracker,
      LeaderboardCriterion.consistency,
    );
    expect(consistencyRows.first.memberId, 'c');
    expect(consistencyRows.first.scoreText, '100% (1/1)');
  });

  test('enforces breakdown default off, reactions, templates and gentle nudge limits', () async {
    final repo = LocalGroupRepository();
    addTearDown(repo.dispose);
    expect(v1GroupTemplates, hasLength(3));

    final studyGroup = await repo.createGroupFromTemplate(
      v1GroupTemplates.first,
      'tr',
    );
    expect(studyGroup.trackers, hasLength(2));
    expect(studyGroup.trackers.first.showMemberBreakdown, isFalse);

    final sample = await repo.seedSampleHobbyGroup('tr');
    expect(groupMemberBreakdown(sample, sample.trackers.first), isEmpty);
    await repo.toggleShowMemberBreakdown(sample.id, sample.trackers.first.id);
    final updatedSample = repo.groups.firstWhere((g) => g.id == sample.id);
    expect(
      groupMemberBreakdown(updatedSample, updatedSample.trackers.first),
      hasLength(2),
    );

    // Toggle reaction on and off.
    final cId = updatedSample.contributions.first.id;
    await repo.toggleReaction(sample.id, cId, '🔥');
    expect(
      repo.groups
          .firstWhere((g) => g.id == sample.id)
          .contributions
          .first
          .reactions['🔥'],
      {'me'},
    );
    await repo.toggleReaction(sample.id, cId, '🔥');
    expect(
      repo.groups
          .firstWhere((g) => g.id == sample.id)
          .contributions
          .first
          .reactions['🔥'],
      isNull,
    );

    // Gentle nudge allows max 1 per 24h and respects opt-out.
    final t0 = DateTime.utc(2026, 12, 12, 10);
    expect(await repo.sendGentleNudge(sample.id, 'member-kaan', t0), isTrue);
    expect(
      await repo.sendGentleNudge(
        sample.id,
        'member-kaan',
        t0.add(const Duration(hours: 2)),
      ),
      isFalse,
    );
    expect(
      await repo.sendGentleNudge(
        sample.id,
        'member-kaan',
        t0.add(const Duration(hours: 25)),
      ),
      isTrue,
    );
  });

  test('evaluates challenges, anomalous duration review, cheers, blocking and reporting', () async {
    final t0 = DateTime.utc(2026, 12, 10, 10);
    final durationTracker = GroupTracker(
      id: 'gt-dur',
      groupId: 'g-v2',
      name: 'Focus',
      metricKey: 'duration',
      metricKind: MetricKind.duration,
      dimensionKey: 'duration',
      unit: 's',
      competitionEnabled: true,
      showMemberBreakdown: true,
    );
    final challenge = GroupChallenge(
      id: 'ch-1',
      groupId: 'g-v2',
      groupTrackerId: 'gt-dur',
      title: 'Timer Only Challenge',
      targetTotal: ExactDecimal.fromBigInt(BigInt.from(3600)),
      startsAtUtc: t0.subtract(const Duration(days: 1)),
      endsAtUtc: t0.add(const Duration(days: 5)),
      timerOnly: true,
      showRanking: false,
      participantIds: const {'m1', 'm2', 'm3'},
    );
    final baseGroup = Group(
      id: 'g-v2',
      name: 'V2 Club',
      inviteCode: 'V2CLUB',
      members: const [
        GroupMember(id: 'm1', displayName: 'Ali', role: GroupRole.owner),
        GroupMember(id: 'm2', displayName: 'Ece', role: GroupRole.member),
        GroupMember(id: 'm3', displayName: 'Bora', role: GroupRole.member),
      ],
      trackers: [durationTracker],
      contributions: [
        // Ali: 4000s timer -> completes goal
        SharedContribution(
          id: 'c1',
          groupId: 'g-v2',
          groupTrackerId: 'gt-dur',
          memberId: 'm1',
          memberName: 'Ali',
          entryId: 'e1',
          amount: ExactDecimal.fromBigInt(BigInt.from(4000)),
          occurredAtUtc: t0,
          source: EntrySource.timer,
          reactions: {
            '🔥': {'m1', 'm2'},
          },
          cheers: [
            GroupCheerItem(
              id: 'ch-msg-1',
              senderId: 'm2',
              senderName: 'Ece',
              cheer: GroupQuickCheer.greatGoing,
              createdAtUtc: t0,
            ),
          ],
        ),
        // Ece: manual 5000s ignored by timerOnly + anomalous > 86400s timer flagged under review
        SharedContribution(
          id: 'c2',
          groupId: 'g-v2',
          groupTrackerId: 'gt-dur',
          memberId: 'm2',
          memberName: 'Ece',
          entryId: 'e2',
          amount: ExactDecimal.fromBigInt(BigInt.from(5000)),
          occurredAtUtc: t0,
          source: EntrySource.manual,
        ),
        SharedContribution(
          id: 'c3',
          groupId: 'g-v2',
          groupTrackerId: 'gt-dur',
          memberId: 'm2',
          memberName: 'Ece',
          entryId: 'e3',
          amount: ExactDecimal.fromBigInt(BigInt.from(90000)),
          occurredAtUtc: t0,
          source: EntrySource.timer,
        ),
      ],
      challenges: [challenge],
    );

    final finishers = evaluateGroupChallenge(baseGroup, challenge);
    expect(finishers.map((r) => r.rank).toSet(), {null});
    // Completed member Ali appears first in Finishers mode.
    expect(finishers.first.memberId, 'm1');
    expect(finishers.first.completed, isTrue);
    final eceRow = finishers.firstWhere((r) => r.memberId == 'm2');
    expect(eceRow.total, ExactDecimal.zero);
    expect(eceRow.completed, isFalse);
    expect(eceRow.hasUnderReview, isTrue);
    // Anomalous contribution is flagged under review, never auto-deleted.
    expect(baseGroup.contributions.any((c) => c.id == 'c3'), isTrue);

    // Blocking Ece hides her contributions, reactions, cheers, breakdown, leaderboard & challenge rows.
    final blockedGroup = baseGroup.copyWith(blockedMemberIds: const {'m2'});
    expect(
      evaluateGroupChallenge(blockedGroup, challenge).map((r) => r.memberId),
      ['m1', 'm3'],
    );
    final feedAfterBlock = buildGroupFeedEvents(blockedGroup);
    expect(feedAfterBlock, hasLength(1));
    expect(feedAfterBlock.single.contribution!.reactions['🔥'], {'m1'});
    expect(feedAfterBlock.single.contribution!.cheers, isEmpty);
    expect(
      groupMemberBreakdown(
        blockedGroup,
        durationTracker,
      ).map((e) => e.memberId),
      ['m1'],
    );
    expect(
      computeLeaderboard(
        blockedGroup,
        durationTracker,
        LeaderboardCriterion.total,
      ).map((r) => r.memberId),
      ['m1'],
    );

    // Repository toggleBlockMember and submitReport.
    final repo = LocalGroupRepository();
    addTearDown(repo.dispose);
    final sample = await repo.seedSampleHobbyGroup('tr');
    await repo.submitReport(
      sample.id,
      targetMemberId: 'member-kaan',
      reason: GroupReportReason.suspiciousEntry,
      nowUtc: t0,
    );
    await repo.toggleBlockMember(sample.id, 'member-kaan');
    final saved = repo.groups.firstWhere((g) => g.id == sample.id);
    expect(saved.reports, hasLength(1));
    expect(saved.reports.single.reason, GroupReportReason.suspiciousEntry);
    expect(saved.blockedMemberIds, {'member-kaan'});
  });
}
