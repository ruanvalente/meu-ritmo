import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let importChannel = ImportChannel()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    importChannel.register(with: engineBridge.applicationRegistrar.messenger())
    let storageChannel = FlutterMethodChannel(
      name: "com.ruanvalente.meuRitmo/local_storage",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    storageChannel.setMethodCallHandler { call, result in
      guard call.method == "excludeDatabaseDirectoryFromBackup" else {
        result(FlutterMethodNotImplemented)
        return
      }

      do {
        var directory = try FileManager.default.url(
          for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try directory.setResourceValues(resourceValues)
        result(nil)
      } catch {
        result(FlutterError(code: "storage_backup_exclusion_failed", message: nil, details: nil))
      }
    }
  }
}
