import AlarmKit
import Flutter
import SwiftUI
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets reminder notifications show while the app is open, and their
    // taps reach the app.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SahaayAlarms")
    else { return }
    let channel = FlutterMethodChannel(
      name: "sahaay/alarms", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      if #available(iOS 26.0, *) {
        Alarms.handle(call, result)
      } else if call.method == "available" {
        result(false)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Reminders that ring as alarms, through AlarmKit: they sound over silent
/// mode and Focus, with the system's own alarm screen and stop button.
@available(iOS 26.0, *)
enum Alarms {
  struct Reminder: AlarmMetadata {}

  static func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    Task {
      do {
        switch call.method {
        case "available":
          result(true)
        case "authorize":
          if AlarmManager.shared.authorizationState == .notDetermined {
            _ = try await AlarmManager.shared.requestAuthorization()
          }
          result(nil)
        case "replaceAll":
          try await replaceAll(call.arguments as? [[String: Any]] ?? [])
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: "alarms", message: "\(error)", details: nil))
      }
    }
  }

  /// Cancels every alarm scheduled before, then schedules [alarms]. One
  /// ringing now is left to ring.
  static func replaceAll(_ alarms: [[String: Any]]) async throws {
    let manager = AlarmManager.shared
    guard manager.authorizationState == .authorized else { return }
    for alarm in try manager.alarms where alarm.state != .alerting {
      try? manager.cancel(id: alarm.id)
    }
    for a in alarms {
      guard let title = a["title"] as? String,
        let hour = a["hour"] as? Int,
        let minute = a["minute"] as? Int
      else { continue }
      let schedule: Alarm.Schedule
      if let weekdays = a["weekdays"] as? [Int] {
        // ISO weekdays, 1 = Monday.
        let days: [Locale.Weekday] = [
          .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday,
        ]
        schedule = .relative(
          .init(
            time: .init(hour: hour, minute: minute),
            repeats: .weekly(weekdays.map { days[$0 - 1] })))
      } else {
        guard let year = a["year"] as? Int, let month = a["month"] as? Int,
          let day = a["day"] as? Int,
          let date = Calendar.current.date(
            from: DateComponents(
              year: year, month: month, day: day, hour: hour, minute: minute))
        else { continue }
        schedule = .fixed(date)
      }
      let text = LocalizedStringResource(stringLiteral: title)
      let alert: AlarmPresentation.Alert
      if #available(iOS 26.1, *) {
        alert = AlarmPresentation.Alert(title: text)
      } else {
        alert = AlarmPresentation.Alert(
          title: text,
          stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill"))
      }
      let attributes = AlarmAttributes<Reminder>(
        presentation: AlarmPresentation(alert: alert), tintColor: .primary)
      _ = try await manager.schedule(
        id: UUID(),
        configuration: .alarm(schedule: schedule, attributes: attributes))
    }
  }
}
