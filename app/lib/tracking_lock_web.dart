import 'dart:js_interop';

@JS('navigator.locks')
external _LockManager? get _locks;

extension type _LockManager(JSObject _) implements JSObject {
  external JSPromise<JSAny?> request(JSString name, JSFunction callback);
}

Future<void> withTrackingLock(Future<void> Function() write) async {
  final locks = _locks;
  if (locks == null) {
    await write();
    return;
  }
  // Keep the origin-wide lock until the read and write have both completed.
  final callback = ((JSAny? _) => write().then<JSAny?>((_) => null).toJS).toJS;
  await locks.request('tally_tracking_v1'.toJS, callback).toDart;
}
