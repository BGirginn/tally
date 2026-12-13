import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/unit_preferences.dart';

export 'domain/unit_preferences.dart';

final unitSystemProvider = NotifierProvider<UnitSystemController, UnitSystem>(
  UnitSystemController.new,
);

class UnitSystemController extends Notifier<UnitSystem> {
  @override
  UnitSystem build() => UnitSystem.metric;

  void setUnitSystem(UnitSystem system) => state = system;
}
