import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tally/features/account/account_auth.dart';
import 'package:tally/features/account/account_runtime.dart';
import 'package:tally/features/account/tracking_session_scope.dart';
import 'package:tally/main.dart';
import 'package:tally/tracking.dart';

void main() {
  testWidgets(
    'uses OTP and unmounts the previous account on a session switch',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.localesTestValue = const [Locale('en')];
      addTearDown(platform.clearLocalesTestValue);
      final auth = _FixtureAuth();
      addTearDown(auth.events.close);
      final history = <String>[];
      final runtime = AccountRuntime(auth, (id) async {
        history.add('open:$id');
        SharedPreferences.setMockInitialValues({
          'tally_tracking_v1': jsonEncode({
            'trackers': [
              if (id != null) {'id': 1, 'name': 'Tracker $id', 'unit': 'pages'},
            ],
            'entries': [],
          }),
        });
        final store = TrackingStore(await SharedPreferences.getInstance());
        return TrackingLease(store, () async {
          history.add('close:$id');
          store.dispose();
        });
      });

      await tester.pumpWidget(TallySessionApp(runtime: runtime));
      await tester.pumpAndSettle();
      expect(find.text('Open local records'), findsNothing);
      await tester.enterText(find.byType(TextField), 'fixture@example.test');
      await tester.tap(find.text('Send sign-in code'));
      await tester.pumpAndSettle();
      expect(auth.requestedEmail, 'fixture@example.test');
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Verify code'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tracker a'), findsOneWidget);

      auth.select('b');
      await tester.pumpAndSettle();
      expect(find.textContaining('Tracker a'), findsNothing);
      expect(find.textContaining('Tracker b'), findsOneWidget);
      expect(history, [
        'open:null',
        'close:null',
        'open:a',
        'close:a',
        'open:b',
      ]);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tracker b'), findsNothing);
      expect(find.text('Send sign-in code'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

final class _FixtureAuth implements AccountAuth {
  final events = StreamController<String?>.broadcast(sync: true);
  String? selected;
  String? requestedEmail;

  @override
  String? get accountId => selected;

  @override
  Stream<String?> get accountChanges => events.stream;

  void select(String? id) {
    selected = id;
    events.add(id);
  }

  @override
  Future<void> sendEmailCode(String email) async => requestedEmail = email;

  @override
  Future<void> verifyEmailCode(String email, String code) async {
    if (email != requestedEmail || code != '123456') {
      throw StateError('fixture');
    }
    select('a');
  }

  @override
  Future<void> openProvider(AccountProvider provider) async {}

  @override
  Future<void> signOut() async => select(null);
}
