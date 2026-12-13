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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HazriSystem") {
      HazriSystem.register(messenger: registrar.messenger())
    }
  }
}

/// The iPhone's side of `app.hazri/system` (lib/core/platform/system_settings.dart
/// and share_targets.dart). Only what an iPhone has: Settings, a browser and
/// the phone's model. Android's battery and "unused apps" settings, Play's
/// install referrer and sending straight to WhatsApp have no iOS meaning and
/// answer nil, which the Dart side already reads as "not on this phone" (the
/// Keep reminders coming card hides, the share sheet is used instead).
enum HazriSystem {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.hazri/system", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "openNotificationSettings":
        if #available(iOS 16.0, *) {
          open(UIApplication.openNotificationSettingsURLString, result)
        } else {
          open(UIApplication.openSettingsURLString, result)
        }
      case "openAppSettings":
        open(UIApplication.openSettingsURLString, result)
      case "openUrl":
        let args = call.arguments as? [String: Any]
        open(args?["url"] as? String ?? "", result)
      case "deviceModel":
        result(deviceModel())
      case "whatsAppPackage", "installReferrer", "ignoringBatteryOptimizations", "unusedAppExempt":
        result(nil)
      case "shareToPackage", "openUnusedAppSettings", "openBatterySettings":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func open(_ address: String, _ result: @escaping FlutterResult) {
    guard let url = URL(string: address), !address.isEmpty else {
      result(false)
      return
    }
    DispatchQueue.main.async {
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    }
  }

  /// "iPhone15,2, iOS 18.1" (20-feedback FB5): the model identifier, which
  /// names the exact iPhone, and the system version. Nothing about the person.
  private static func deviceModel() -> String {
    var info = utsname()
    uname(&info)
    let model = withUnsafePointer(to: &info.machine) {
      $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
    }
    return "\(model), iOS \(UIDevice.current.systemVersion)"
  }
}
