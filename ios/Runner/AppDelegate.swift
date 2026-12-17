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
      let directory: FileManager.SearchPathDirectory
      let subdirectory: String?
      switch call.method {
      case "excludeDatabaseDirectoryFromBackup":
        directory = .documentDirectory
        subdirectory = nil
      case "excludePreferencesDirectoryFromBackup":
        directory = .libraryDirectory
        subdirectory = "Preferences"
      default:
        result(FlutterMethodNotImplemented)
        return
      }

      do {
        var url = try FileManager.default.url(
          for: directory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        if let subdirectory {
          url.appendPathComponent(subdirectory, isDirectory: true)
          try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: true
          )
        }
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try url.setResourceValues(resourceValues)
        result(nil)
      } catch {
        result(FlutterError(code: "storage_backup_exclusion_failed", message: nil, details: nil))
      }
    }
  }
}
