import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/domain/group_models.dart';
import '../groups/group_controller.dart';
import '../groups/groups_screen.dart';
import 'domain/metric_catalog.dart';
import 'domain/tracking_models.dart';
import 'tracking_controller.dart';
import 'tracking_repository.dart';

final nativeLinksProvider = Provider<Stream<Uri>?>((_) => null);

/// Only elapsed time is projected to the OS. The widget never owns a record.
int? runningTimerStart(TrackingView view) {
  for (final tracker in view.trackers) {
    if (tracker.isArchived || tracker.isSensitive) continue;
    final draft = view.timerDrafts[tracker.id];
    if (draft != null && draft.isRunning) {
      return draft.activeStartedAtUtc!.millisecondsSinceEpoch -
          draft.completedElapsedMs;
    }
  }
  return null;
}

typedef _RunningTimerTuple = ({int startMs, String name, String hex});

_RunningTimerTuple? _runningTimerTuple(TrackingView view) {
  for (final tracker in view.trackers) {
    if (tracker.isArchived || tracker.isSensitive) continue;
    final draft = view.timerDrafts[tracker.id];
    if (draft != null && draft.isRunning) {
      final startMs =
          draft.activeStartedAtUtc!.millisecondsSinceEpoch -
          draft.completedElapsedMs;
      final hex = TallyEffects.dynamicIslandAccentHex(TallyTokens.dark);
      return (startMs: startMs, name: tracker.name, hex: hex);
    }
  }
  return null;
}

/// Sanitized payload sent to iOS ActivityKit / Android timer channels.
Map<String, Object>? runningTimerPayload(TrackingView view) {
  final tuple = _runningTimerTuple(view);
  if (tuple == null) return null;
  return {
    'startMs': tuple.startMs,
    'trackerName': tuple.name,
    'accentHex': tuple.hex,
  };
}

class NativeActions extends ConsumerStatefulWidget {
  const NativeActions({super.key, required this.child, this.links});
  final Widget child;
  final Stream<Uri>? links;

  @override
  ConsumerState<NativeActions> createState() => _NativeActionsState();
}

class _NativeActionsState extends ConsumerState<NativeActions> {
  static const _timer = MethodChannel('dev.tallyapp.tally/timer');
  StreamSubscription<Uri>? _links;
  bool _presenting = false;

  @override
  void initState() {
    super.initState();
    final links = widget.links ?? ref.read(nativeLinksProvider);
    if (links == null) return;
    _links = links.listen(_handle, onError: (Object _) {});
    ref.listenManual(
      trackingProvider.select(_runningTimerTuple),
      (_, tuple) => _sync(tuple),
      fireImmediately: true,
    );
  }

  Future<void> _sync(_RunningTimerTuple? tuple) async {
    try {
      final payload = tuple == null
          ? null
          : <String, Object>{
              'startMs': tuple.startMs,
              'trackerName': tuple.name,
              'accentHex': tuple.hex,
            };
      await _timer.invokeMethod<void>('sync', payload);
    } on PlatformException {
      // The OS can disable lock-screen activities independently of the timer.
    } on MissingPluginException {
      // Unsupported hosts still use the persisted timer.
    }
  }

  @override
  void dispose() {
    _links?.cancel();
    if (_links != null) unawaited(_sync(null));
    super.dispose();
  }

  Future<void> _handle(Uri uri) async {
    if (!mounted || _presenting) return;
    _presenting = true;
    try {
      final token = inviteToken(uri.toString());
      if (token != null && uri.hasScheme) {
        await showInvitePreview(
          context,
          ref.read(groupsProvider.notifier),
          token,
        );
        return;
      }
      if (uri.scheme != 'tally' ||
          uri.host != 'widget' ||
          uri.pathSegments.length != 1) {
        return;
      }
      final action = uri.pathSegments.single;
      if (!const {'increment', 'start', 'finish'}.contains(action)) return;
      final strings = AppLocalizations.of(context);
      final view = ref.read(trackingProvider);
      final choices = view.trackers.where((t) {
        if (t.isArchived || t.isSensitive) return false;
        final draft = view.timerDrafts[t.id];
        return switch (action) {
          'increment' => t.primaryMetric.kind == MetricKind.counter,
          'start' =>
            draft == null &&
                t.metrics.any((m) => m.kind == MetricKind.duration),
          _ => draft != null,
        };
      });
      final selected = await showDialog<Tracker>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(switch (action) {
            'increment' => strings.quickIncrement,
            'start' => strings.timerStart,
            _ => strings.timerFinish,
          }),
          children: [
            if (choices.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(strings.noTrackers),
              ),
            for (final tracker in choices)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, tracker),
                child: Text(tracker.name),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.cancel),
            ),
          ],
        ),
      );
      if (!mounted || selected == null) return;
      final current = ref.read(trackingProvider);
      if (!current.trackers.any(
            (t) => t.id == selected.id && !t.isArchived && !t.isSensitive,
          ) ||
          current.timerDrafts[selected.id]?.id !=
              view.timerDrafts[selected.id]?.id) {
        return;
      }
      final commands = ref.read(trackingProvider.notifier);
      switch (action) {
        case 'increment':
          await commands.addTypedEntry(selected, {
            selected.primaryMetric.key: NumericMetricValue(
              ExactDecimal.fromBigInt(BigInt.one),
            ),
          });
        case 'start':
          await commands.startTimer(
            selected,
            selected.metrics
                .firstWhere((m) => m.kind == MetricKind.duration)
                .key,
          );
        case 'finish':
          await commands.completeTimer(selected);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
      }
    } finally {
      _presenting = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
