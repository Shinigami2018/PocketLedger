import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // The local ledger must not be picked up by automatic iCloud backup.
    do {
      var directory = try FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask,
        appropriateFor: nil, create: true
      ).appendingPathComponent("ledger", isDirectory: true)
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      var flags = URLResourceValues()
      flags.isExcludedFromBackup = true
      try directory.setResourceValues(flags)
    } catch {
      return false
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PocketLedgerOCR") else { return }
    let channel = FlutterMethodChannel(name: "pocketledger/ocr", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, reply in
      guard call.method == "read", let path = call.arguments as? String else {
        reply(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          let request = VNRecognizeTextRequest()
          request.recognitionLevel = .accurate
          request.usesLanguageCorrection = false
          try VNImageRequestHandler(url: URL(fileURLWithPath: path), options: [:]).perform([request])
          let lines = (request.results ?? []).compactMap { item -> [String: Any]? in
            guard let line = item.topCandidates(1).first else { return nil }
            let box = item.boundingBox
            return ["text": line.string, "confidence": Double(line.confidence),
                    "x": Double(box.minX), "y": Double(1 - box.midY), "height": Double(box.height)]
          }
          DispatchQueue.main.async { reply(lines) }
        } catch {
          DispatchQueue.main.async { reply(FlutterError(code: "ocr", message: "Unable to read slip", details: nil)) }
        }
      }
    }
  }
}
