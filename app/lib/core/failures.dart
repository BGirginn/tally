sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() =>
      code == null ? '$runtimeType: $message' : '$runtimeType($code): $message';
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code});
}

final class AuthorizationFailure extends AppFailure {
  const AuthorizationFailure(super.message, {super.code});
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message, {super.code});
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.code});
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.message, {super.code});
}

final class PolicyGateFailure extends AppFailure {
  const PolicyGateFailure(super.message, {super.code});
}
