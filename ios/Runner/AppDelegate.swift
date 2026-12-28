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

  // A reminder shows even while the app is open.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    switch response.actionIdentifier {
    case UNNotificationDefaultActionIdentifier:
      Reminders.open(response.notification.request.identifier)
      completionHandler()
    case Reminders.later:
      Reminders.putOff(response.notification.request, then: completionHandler)
    default:
      completionHandler()
    }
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

    let reminders = FlutterMethodChannel(
      name: "dev.wallas.ythread/reminders",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    reminders.setMethodCallHandler { call, result in
      Reminders.handle(call, result)
    }
    Reminders.channel = reminders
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

  static func file(_ name: String) throws -> URL {
    try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent(name)
  }

  /// All of it or what was there before, and out of backups either way.
  static func keep(_ data: Data, at url: URL) throws {
    var url = url
    try data.write(to: url, options: .atomic)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try url.setResourceValues(values)
  }
}

/// One notification for each reminder to come. The system keeps and delivers
/// them, also after a restart.
enum Reminders {
  private struct Plan: Decodable {
    struct Reminder: Decodable {
      let id: String
      let year, month, day, hour, minute: Int
      let title: String
      let body: String?
      let awake: Bool
    }

    let button: String
    let coming: [Reminder]
    let arrived: [String]
  }

  static var channel: FlutterMethodChannel?

  static let later = "later"

  /// The task of a reminder that was tapped, until Dart takes it.
  private static var opened: String?

  static func open(_ id: String) {
    opened = id
    channel?.invokeMethod("opened", arguments: nil)
  }

  /// The same reminder once more in an hour. The app may be closed, so when it
  /// comes is also kept until Dart takes it.
  static func putOff(_ request: UNNotificationRequest, then done: @escaping () -> Void) {
    let at = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
    let parts = Calendar(identifier: .gregorian).dateComponents(
      [.year, .month, .day, .hour, .minute], from: at)
    let content = request.content.mutableCopy() as! UNMutableNotificationContent
    content.attachments = snail(awake: content.userInfo["awake"] as? Bool ?? true)
    let when = String(
      format: "%04d-%02d-%02dT%02d:%02d",
      parts.year!, parts.month!, parts.day!, parts.hour!, parts.minute!)
    var waiting = putOffs()
    waiting[request.identifier] = when
    try? AppDelegate.keep(JSONEncoder().encode(waiting), at: AppDelegate.file("later.json"))
    channel?.invokeMethod("later", arguments: nil)
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: request.identifier, content: content,
        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    ) { _ in DispatchQueue.main.async(execute: done) }
  }

  private static func putOffs() -> [String: String] {
    guard let data = try? Data(contentsOf: AppDelegate.file("later.json")) else { return [:] }
    return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
  }

  private static let snailAwake = UIImage(named: "SnailAwake")?.pngData()
  private static let snailAsleep = UIImage(named: "SnailAsleep")?.pngData()

  /// The system takes the file away with it, so each reminder needs its own.
  private static func snail(awake: Bool) -> [UNNotificationAttachment] {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString + ".png")
    guard let png = awake ? snailAwake : snailAsleep,
      (try? png.write(to: url)) != nil,
      let image = try? UNNotificationAttachment(
        identifier: "snail", url: url,
        // It is wide so that it stays low once opened. Beside the text there is
        // only room for the snail.
        options: [
          UNNotificationAttachmentOptionsThumbnailClippingRectKey:
            CGRect(x: 0.2917, y: 0, width: 0.4166, height: 1).dictionaryRepresentation
        ])
    else { return [] }
    return [image]
  }

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    switch call.method {
    case "takeOpened":
      result(opened)
      opened = nil
    case "takeLater":
      result(putOffs())
      try? FileManager.default.removeItem(at: AppDelegate.file("later.json"))
    case "allowed":
      center.getNotificationSettings { settings in
        let allowed = [.authorized, .provisional, .ephemeral].contains(settings.authorizationStatus)
        DispatchQueue.main.async { result(allowed) }
      }
    case "ask":
      center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
        DispatchQueue.main.async { result(allowed) }
      }
    case "openSettings":
      var address = UIApplication.openSettingsURLString
      if #available(iOS 16.0, *) {
        address = UIApplication.openNotificationSettingsURLString
      }
      UIApplication.shared.open(URL(string: address)!)
      result(nil)
    case "schedule":
      do {
        let plan = try JSONDecoder().decode(Plan.self, from: Data((call.arguments as! String).utf8))
        replace(with: plan)
        result(nil)
      } catch {
        result(FlutterError(code: call.method, message: error.localizedDescription, details: nil))
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func replace(with plan: Plan) {
    let center = UNUserNotificationCenter.current()
    center.setNotificationCategories([
      UNNotificationCategory(
        identifier: "reminder",
        actions: [UNNotificationAction(identifier: later, title: plan.button)],
        intentIdentifiers: [])
    ])
    // The ones that just came may still be on their way, or were put off, so they
    // are left alone.
    let kept = Set(plan.arrived + plan.coming.map(\.id))
    center.getPendingNotificationRequests { pending in
      center.removePendingNotificationRequests(
        withIdentifiers: pending.map(\.identifier).filter { !kept.contains($0) })
      // The system holds no more than 64, so the soonest ones.
      for reminder in plan.coming.prefix(64) {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body ?? ""
        content.sound = .default
        content.categoryIdentifier = "reminder"
        content.userInfo = ["awake": reminder.awake]
        content.attachments = snail(awake: reminder.awake)
        let when = DateComponents(
          year: reminder.year, month: reminder.month, day: reminder.day,
          hour: reminder.hour, minute: reminder.minute)
        center.add(
          UNNotificationRequest(
            identifier: reminder.id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
      }
    }
    center.getDeliveredNotifications { delivered in
      center.removeDeliveredNotifications(
        withIdentifiers: delivered.map(\.request.identifier).filter { !plan.arrived.contains($0) })
    }
  }
}
