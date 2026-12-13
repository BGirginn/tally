enum AccountProvider { apple, google }

abstract interface class AccountAuth {
  String? get accountId;
  Stream<String?> get accountChanges;

  Future<void> sendEmailCode(String email);
  Future<void> verifyEmailCode(String email, String code);
  Future<void> openProvider(AccountProvider provider);
  Future<void> signOut();
}
