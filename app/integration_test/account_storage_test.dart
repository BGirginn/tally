import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tally/data/local/account_tracking_database.dart';
import 'package:tally/data/local/drift_tracking_repository.dart';
import 'package:tally/data/local/platform_account_storage.dart';
import 'package:uuid/uuid.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'stores independent encrypted databases using the platform key store',
    (_) async {
      final root = await prepareAccountStorageDirectory();
      final directory = await root.createTemp('device-test-');
      addTearDown(() => directory.delete(recursive: true));
      final namespace = 'tally_test_${const Uuid().v4()}';
      final keyStorage = FlutterSecureStorage(
        aOptions: AndroidOptions(
          storageNamespace: namespace,
          resetOnError: false,
        ),
        iOptions: IOSOptions(
          accountName: namespace,
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      );
      addTearDown(keyStorage.deleteAll);
      final keys = PlatformAccountDatabaseKeys(storage: keyStorage);
      final storage = AccountTrackingDatabases(directory, keys);
      final firstId = const Uuid().v4();
      final secondId = const Uuid().v4();

      final first = await DriftTrackingRepository.open(
        await storage.open(firstId),
      );
      addTearDown(first.close);
      await first.addTracker('Protected tracker', 'pages');
      await first.close();

      final second = await DriftTrackingRepository.open(
        await storage.open(secondId),
      );
      addTearDown(second.close);
      expect(second.trackers, isEmpty);
      expect(await keys.read(firstId), isNot(await keys.read(secondId)));
      await second.close();

      final reopened = await DriftTrackingRepository.open(
        await storage.open(firstId),
      );
      addTearDown(reopened.close);
      expect(reopened.trackers.single.name, 'Protected tracker');
    },
  );
}
