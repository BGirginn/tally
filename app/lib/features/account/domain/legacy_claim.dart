import '../../tracking/domain/tracking_models.dart';

class LegacyClaimSummary {
  const LegacyClaimSummary({
    required this.trackerCount,
    required this.entryCount,
    required this.sensitiveTrackerCount,
    this.autoShareCount = 0,
  });

  final int trackerCount;
  final int entryCount;
  final int sensitiveTrackerCount;
  // Claiming local/guest records must never auto-share to any group (PR-008).
  final int autoShareCount;

  bool get hasClaimableData => trackerCount > 0 || entryCount > 0;
}

LegacyClaimSummary buildLegacyClaimSummary(
  List<Tracker> trackers,
  List<TrackingEntry> entries,
) => LegacyClaimSummary(
  trackerCount: trackers.length,
  entryCount: entries.length,
  sensitiveTrackerCount: trackers.where((t) => t.isSensitive).length,
  autoShareCount: 0,
);

class LegacyClaimReceipt {
  const LegacyClaimReceipt({
    required this.claimId,
    required this.accountId,
    required this.claimedAtUtc,
    required this.trackerCount,
    required this.entryCount,
  });

  final String claimId;
  final String accountId;
  final DateTime claimedAtUtc;
  final int trackerCount;
  final int entryCount;
}
