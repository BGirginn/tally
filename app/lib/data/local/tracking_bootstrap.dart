import 'package:shared_preferences/shared_preferences.dart';

import '../../features/account/account_runtime.dart';
import '../../features/tracking/tracking_repository.dart';
import '../../tracking.dart';

Future<TrackingRepository> openTrackingRepository() async =>
    TrackingStore(await SharedPreferences.getInstance());

Future<AccountRuntime?> openAccountRuntime() async => null;
