import ActivityKit
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let storageRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "TallyAccountStorage") else {
      return
    }
    let timerChannel = FlutterMethodChannel(
      name: "dev.tallyapp.tally/timer", binaryMessenger: storageRegistrar.messenger()
    )
    timerChannel.setMethodCallHandler { call, result in
      guard call.method == "sync" else { result(FlutterMethodNotImplemented); return }
      guard #available(iOS 16.2, *) else { result(nil); return }
      Task { @MainActor in
        let activities = Activity<TimerAttributes>.activities
        let startNum: NSNumber?
        let trackerName: String
        let accentHex: String
        if let dict = call.arguments as? [String: Any] {
          startNum = dict["startMs"] as? NSNumber
          trackerName = (dict["trackerName"] as? String) ?? "Tally"
          accentHex = (dict["accentHex"] as? String) ?? "F08A5D"
        } else {
          startNum = call.arguments as? NSNumber
          trackerName = "Tally"
          accentHex = "F08A5D"
        }
        guard let millis = startNum else {
          for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
          result(nil)
          return
        }
        let start = Date(timeIntervalSince1970: millis.doubleValue / 1000)
        let state = TimerAttributes.ContentState(
          start: start,
          trackerName: trackerName,
          accentHex: accentHex
        )
        let content = ActivityContent(state: state, staleDate: nil)
        if let current = activities.first {
          await current.update(content)
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
          do {
            _ = try Activity.request(attributes: TimerAttributes(), content: content)
          } catch {
            result(FlutterError(code: "activity_unavailable", message: nil, details: nil))
            return
          }
        }
        result(nil)
      }
    }
    let storageChannel = FlutterMethodChannel(
      name: "dev.tallyapp.tally/account_storage",
      binaryMessenger: storageRegistrar.messenger()
    )
    storageChannel.setMethodCallHandler { call, result in
      guard call.method == "prepareDirectory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      do {
        let files = FileManager.default
        let support = try files.url(
          for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        var directory = support.appendingPathComponent("tally-accounts", isDirectory: true)
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try directory.setResourceValues(attributes)
        result(directory.path)
      } catch {
        result(FlutterError(code: "account_directory_unavailable", message: nil, details: nil))
      }
    }

  }
}
