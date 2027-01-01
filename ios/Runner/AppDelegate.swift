import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let photoCapture = PhotoCapture()
  private let checklistReminders = ChecklistReminders()
  private let localVault = LocalVault()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    checklistReminders.enableForegroundDelivery()
    let photos = FileManager.default.temporaryDirectory
      .appendingPathComponent("camera/pictures", isDirectory: true)
    if let files = try? FileManager.default.contentsOfDirectory(
      at: photos, includingPropertiesForKeys: [.isRegularFileKey]) {
      for file in files where file.lastPathComponent.hasPrefix("CAP_") {
        if (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
          try? FileManager.default.removeItem(at: file)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    photoCapture.register(with: messenger)
    checklistReminders.register(with: messenger)
    localVault.register(with: messenger)
  }
}
