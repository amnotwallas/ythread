import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterMethodChannel(
      name: "dev.wallas.ythread/welcomed",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      do {
        switch call.method {
        case "read":
          result(FileManager.default.fileExists(atPath: try Self.welcomed().path))
        case "write":
          var seen = try Self.welcomed()
          try Data().write(to: seen)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try seen.setResourceValues(values)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: call.method, message: error.localizedDescription, details: nil))
      }
    }
  }

  /// An empty file that says the welcome was seen.
  private static func welcomed() throws -> URL {
    try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent("welcomed")
  }
}
