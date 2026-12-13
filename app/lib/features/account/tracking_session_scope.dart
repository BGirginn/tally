import 'package:flutter/foundation.dart';

import '../groups/group_repository.dart';
import '../sync/sync_coordinator.dart';
import '../tracking/tracking_repository.dart';

final class TrackingLease {
  const TrackingLease(
    this.repository,
    this.close, {
    this.syncCoordinator,
    this.groupRepository,
  });

  final TrackingRepository repository;
  final Future<void> Function() close;
  final TrackingSyncCoordinator? syncCoordinator;
  final GroupRepository? groupRepository;
}

typedef OpenTrackingScope = Future<TrackingLease> Function(String? accountId);

/// Keeps one visible scope. Late work can never publish a previous account.
final class TrackingSessionScope extends ChangeNotifier {
  TrackingSessionScope(this._open);

  final OpenTrackingScope _open;
  Future<void> _work = Future.value();
  Future<void>? _shutdown;
  TrackingLease? _lease;
  TrackingRepository? _current;
  String? _accountId;
  int _generation = 0;
  bool _failed = false;

  TrackingRepository? get current => _current;
  TrackingSyncCoordinator? get currentSyncCoordinator =>
      _lease?.syncCoordinator;
  GroupRepository? get currentGroupRepository => _lease?.groupRepository;
  String? get accountId => _accountId;
  bool get failed => _failed;

  Future<void> select(String? accountId) {
    if (_shutdown != null || (_generation != 0 && _accountId == accountId)) {
      return _work;
    }
    return _switchTo(accountId);
  }

  Future<void> retry() =>
      _shutdown == null && _failed ? _switchTo(_accountId) : _work;

  Future<void> _switchTo(String? id) {
    final epoch = ++_generation;
    _accountId = id;
    _current = null;
    _failed = false;

    final work = _work.then((_) async {
      try {
        await _closeLease();
        if (_generation != epoch) return;

        _lease = await _open(id);
        if (_generation != epoch) {
          await _closeLease();
          return;
        }
        _current = _lease!.repository;
      } catch (_) {
        if (_generation != epoch) return;
        _failed = true;
      }
      notifyListeners();
    });
    _work = work;
    notifyListeners();
    return work;
  }

  Future<void> _closeLease() async {
    await _lease?.close();
    _lease = null;
  }

  Future<void> shutdown() {
    final pending = _shutdown;
    if (pending != null) return pending;
    ++_generation;
    _current = null;
    final work = _work.then((_) => _closeLease()).whenComplete(dispose);
    return _shutdown = work;
  }
}
