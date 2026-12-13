/// Enforces short offline permission leases and instant local revocation
/// for cached group projections (V1/V2 §11).
class GroupProjectionCacheGuard {
  GroupProjectionCacheGuard({this.maxOfflineLease = const Duration(hours: 24)});

  final Duration maxOfflineLease;
  final Map<String, DateTime> _verifiedAtUtc = {};
  final Set<String> _revokedGroups = {};

  void markVerified(String groupId, DateTime nowUtc) {
    _revokedGroups.remove(groupId);
    _verifiedAtUtc[groupId] = nowUtc.toUtc();
  }

  void revokeImmediately(String groupId) {
    _revokedGroups.add(groupId);
    _verifiedAtUtc.remove(groupId);
  }

  bool isRevoked(String groupId) => _revokedGroups.contains(groupId);

  bool isProjectionFresh(String groupId, DateTime nowUtc) {
    if (_revokedGroups.contains(groupId)) return false;
    final verified = _verifiedAtUtc[groupId];
    if (verified == null) return false;
    final diff = nowUtc.toUtc().difference(verified);
    if (diff.isNegative) return false;
    return diff <= maxOfflineLease;
  }
}
