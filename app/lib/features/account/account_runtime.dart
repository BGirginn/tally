import 'account_auth.dart';
import 'tracking_session_scope.dart';

final class AccountRuntime {
  const AccountRuntime(this.auth, this.openTracking);

  final AccountAuth auth;
  final OpenTrackingScope openTracking;
}
