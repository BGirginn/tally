Future<void> withTrackingLock(Future<void> Function() write) => write();
