import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/account/tracking_session_scope.dart';
import 'package:tally/tracking.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<TrackingLease> lease(Future<void> Function() close) async =>
      TrackingLease(
        TrackingStore(await SharedPreferences.getInstance()),
        close,
      );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'hides the previous account and closes it before the next open',
    () async {
      final events = <String>[];
      final closing = Completer<void>();
      final scope = TrackingSessionScope((id) async {
        events.add('open:$id');
        return lease(() async {
          events.add('close:$id');
          if (id == 'a') await closing.future;
        });
      });
      addTearDown(scope.shutdown);
      await scope.select('a');
      expect(scope.current, isNotNull);
      final switching = scope.select('b');
      expect(scope.current, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(events, ['open:a', 'close:a']);
      closing.complete();
      await switching;
      expect(events, ['open:a', 'close:a', 'open:b']);
      expect(scope.accountId, 'b');
      expect(scope.current, isNotNull);
    },
  );

  test('never publishes a stale account open after sign-out', () async {
    final delayed = Completer<TrackingLease>();
    final events = <String>[];
    final scope = TrackingSessionScope((id) {
      events.add('open:$id');
      if (id == 'a') return delayed.future;
      return lease(() async => events.add('close:$id'));
    });
    addTearDown(scope.shutdown);
    final opening = scope.select('a');
    await Future<void>.delayed(Duration.zero);
    final signingOut = scope.select(null);
    expect(scope.current, isNull);
    delayed.complete(await lease(() async => events.add('close:a')));
    await opening;
    await signingOut;
    expect(events, ['open:a', 'close:a', 'open:null']);
    expect(scope.accountId, isNull);
    expect(scope.current, isNotNull);
  });

  test('retry stays in the requested account after an open failure', () async {
    final events = <String>[];
    final scope = TrackingSessionScope((id) async {
      events.add('open:$id');
      if (events.length == 1) throw StateError('fixture');
      return lease(() async {});
    });
    addTearDown(scope.shutdown);
    await scope.select('a');
    expect(scope.current, isNull);
    expect(scope.failed, isTrue);
    await scope.retry();
    expect(scope.current, isNotNull);
    expect(events, ['open:a', 'open:a']);
  });
}
