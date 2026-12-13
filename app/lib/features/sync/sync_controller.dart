import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/drift_sync_outbox_store.dart';
import 'domain/sync_models.dart';
import 'sync_coordinator.dart';

enum SyncRunState { idle, syncing, error }

class SyncUiState {
  SyncUiState({
    this.runState = SyncRunState.idle,
    this.lastSummary,
    List<SyncConflictRecord> conflicts = const [],
    this.lastError,
    this.lastSyncedAtUtc,
  }) : conflicts = List<SyncConflictRecord>.unmodifiable(conflicts);

  final SyncRunState runState;
  final SyncCycleSummary? lastSummary;
  final List<SyncConflictRecord> conflicts;
  final String? lastError;
  final DateTime? lastSyncedAtUtc;

  SyncUiState copyWith({
    SyncRunState? runState,
    SyncCycleSummary? lastSummary,
    List<SyncConflictRecord>? conflicts,
    String? lastError,
    bool clearError = false,
    DateTime? lastSyncedAtUtc,
  }) => SyncUiState(
    runState: runState ?? this.runState,
    lastSummary: lastSummary ?? this.lastSummary,
    conflicts: conflicts ?? this.conflicts,
    lastError: clearError ? null : (lastError ?? this.lastError),
    lastSyncedAtUtc: lastSyncedAtUtc ?? this.lastSyncedAtUtc,
  );
}

final syncCoordinatorProvider = Provider<TrackingSyncCoordinator?>((_) => null);

final syncControllerProvider = NotifierProvider<SyncController, SyncUiState>(
  SyncController.new,
  dependencies: [syncCoordinatorProvider],
);

class SyncController extends Notifier<SyncUiState> {
  @override
  SyncUiState build() => SyncUiState();

  Future<void> syncNow({DateTime Function()? clock}) async {
    final coordinator = ref.read(syncCoordinatorProvider);
    if (coordinator == null) return;
    if (state.runState == SyncRunState.syncing) return;

    state = state.copyWith(runState: SyncRunState.syncing, clearError: true);
    try {
      final summary = await coordinator.runSyncCycle();
      final outbox = coordinator.outbox;
      if (outbox is SyncConflictSource) {
        for (final conflict in (outbox as SyncConflictSource).conflicts) {
          recordConflict(conflict);
        }
      }
      state = state.copyWith(
        runState: SyncRunState.idle,
        lastSummary: summary,
        lastSyncedAtUtc: (clock ?? DateTime.now)().toUtc(),
      );
    } on SyncFailure catch (failure) {
      state = state.copyWith(
        runState: SyncRunState.error,
        lastError: failure.message,
      );
    } catch (error) {
      state = state.copyWith(
        runState: SyncRunState.error,
        lastError: error.toString(),
      );
    }
  }

  void recordConflict(SyncConflictRecord conflict) {
    if (state.conflicts.any((c) => c.mutationId == conflict.mutationId)) return;
    state = state.copyWith(conflicts: [...state.conflicts, conflict]);
  }

  void resolveConflict(
    String mutationId, {
    required bool keepLocal,
    int newBaseRevision = 1,
  }) {
    final outbox = ref.read(syncCoordinatorProvider)?.outbox;
    if (outbox is DriftSyncOutboxStore) {
      if (keepLocal) {
        unawaited(
          outbox.resolveConflictKeepLocal(
            mutationId,
            newBaseRevision: newBaseRevision,
          ),
        );
      } else {
        outbox.dismissConflict(mutationId);
      }
    }
    state = state.copyWith(
      conflicts: [
        for (final item in state.conflicts)
          if (item.mutationId != mutationId) item,
      ],
    );
  }
}
