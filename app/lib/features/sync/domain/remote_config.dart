enum BuildCompatibilityStatus { supported, updateRequired, maintenance }

class AppRemoteConfig {
  AppRemoteConfig({
    required this.apiVersion,
    required this.protocolVersion,
    required this.minSupportedBuild,
    required this.maxBatchSize,
    required this.maxPullSize,
    required this.syncEnabled,
    required this.groupEnabled,
    this.maintenanceMode = false,
    DateTime? serverTimeUtc,
  }) : serverTimeUtc = serverTimeUtc?.toUtc();

  factory AppRemoteConfig.fromJson(Map<String, Object?> json) =>
      AppRemoteConfig(
        apiVersion: json['api_version'] as String? ?? 'v1',
        protocolVersion: (json['protocol_version'] as num?)?.toInt() ?? 1,
        minSupportedBuild: (json['min_supported_build'] as num?)?.toInt() ?? 1,
        maxBatchSize: (json['max_batch_size'] as num?)?.toInt() ?? 50,
        maxPullSize: (json['max_pull_size'] as num?)?.toInt() ?? 200,
        syncEnabled: json['sync_enabled'] as bool? ?? false,
        groupEnabled: json['group_enabled'] as bool? ?? false,
        maintenanceMode: json['maintenance_mode'] as bool? ?? false,
        serverTimeUtc: json['server_time'] is String
            ? DateTime.tryParse(json['server_time']! as String)
            : null,
      );

  final String apiVersion;
  final int protocolVersion;
  final int minSupportedBuild;
  final int maxBatchSize;
  final int maxPullSize;
  final bool syncEnabled;
  final bool groupEnabled;
  final bool maintenanceMode;
  final DateTime? serverTimeUtc;
}

BuildCompatibilityStatus evaluateBuildCompatibility(
  int currentBuild,
  AppRemoteConfig config,
) {
  if (config.maintenanceMode) {
    return BuildCompatibilityStatus.maintenance;
  }
  if (currentBuild < config.minSupportedBuild) {
    return BuildCompatibilityStatus.updateRequired;
  }
  return BuildCompatibilityStatus.supported;
}

/// Suspends background sync safely on maintenance or forced update while keeping local writes active.
bool shouldPauseSyncForConfig(int currentBuild, AppRemoteConfig config) {
  final compat = evaluateBuildCompatibility(currentBuild, config);
  if (compat != BuildCompatibilityStatus.supported) return true;
  return !config.syncEnabled;
}
