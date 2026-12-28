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
          // An empty file says the welcome was seen.
          result(FileManager.default.fileExists(atPath: try Self.file("welcomed").path))
        case "write":
          try Self.keep(Data(), at: Self.file("welcomed"))
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: call.method, message: error.localizedDescription, details: nil))
      }
    }

    // What was written down.
    FlutterMethodChannel(
      name: "dev.wallas.ythread/saved",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      do {
        let tasks = try Self.file("tasks.json")
        switch call.method {
        case "read":
          result(
            FileManager.default.fileExists(atPath: tasks.path)
              ? try String(contentsOf: tasks, encoding: .utf8) : nil)
        case "write":
          try Self.keep(Data((call.arguments as! String).utf8), at: tasks)
          result(nil)
        case "setAside":
          let aside = try Self.file("tasks.unreadable.json")
          try? FileManager.default.removeItem(at: aside)
          try FileManager.default.moveItem(at: tasks, to: aside)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: call.method, message: error.localizedDescription, details: nil))
      }
    }
  }

  private static func file(_ name: String) throws -> URL {
    try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent(name)
  }

  /// All of it or what was there before, and out of backups either way.
  private static func keep(_ data: Data, at url: URL) throws {
    var url = url
    try data.write(to: url, options: .atomic)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try url.setResourceValues(values)
  }
}
