import Flutter
import ImageIO
import UniformTypeIdentifiers
import UIKit
import Vision

final class ImportChannel: NSObject, UIDocumentPickerDelegate {
  private let maxPdfBytes = 10 * 1024 * 1024
  private let maxPhotoBytes = 12 * 1024 * 1024
  private let maxPhotoPixels = 24_000_000
  private let maxRecognitionEdge = 2600
  private let maxTextLength = 200_000
  private let queue = DispatchQueue(label: "meuRitmo.import", qos: .userInitiated)
  private var pdfResult: FlutterResult?

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.ruanvalente.meuRitmo/import",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch call.method {
      case "pickPdf":
        pickPdf(result)
      case "recognizePage":
        guard let input = call.arguments as? FlutterStandardTypedData else {
          result(channelError("photo_unreadable"))
          return
        }
        queue.async {
          let value = self.recognizePhoto(input.data)
          DispatchQueue.main.async { result(value) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func pickPdf(_ result: @escaping FlutterResult) {
    let root = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)?
      .rootViewController
    guard let root, root.presentedViewController == nil, pdfResult == nil else {
      result(channelError("pdf_unavailable"))
      return
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: false)
    picker.delegate = self
    pdfResult = result
    root.present(picker, animated: !UIAccessibility.isReduceMotionEnabled)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let result = pdfResult
    pdfResult = nil
    result?(nil)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    let result = pdfResult
    pdfResult = nil
    guard let url = urls.first else {
      result?(nil)
      return
    }
    queue.async {
      let value = self.readPdf(url)
      DispatchQueue.main.async { result?(value) }
    }
  }

  private func readPdf(_ url: URL) -> Any {
    let accessing = url.startAccessingSecurityScopedResource()
    defer { if accessing { url.stopAccessingSecurityScopedResource() } }

    var response: Any = channelError("pdf_unreadable")
    var coordinationError: NSError?
    NSFileCoordinator().coordinate(
      readingItemAt: url, options: [], error: &coordinationError
    ) { coordinatedUrl in
      response = readCoordinatedPdf(coordinatedUrl)
    }
    return coordinationError == nil ? response : channelError("pdf_unreadable")
  }

  private func readCoordinatedPdf(_ url: URL) -> Any {
    do {
      let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
      if let size, size > maxPdfBytes { return channelError("file_too_large") }

      let file = try FileHandle(forReadingFrom: url)
      defer { file.closeFile() }
      var data = Data()
      while let chunk = try file.read(upToCount: min(64 * 1024, maxPdfBytes - data.count + 1)),
        !chunk.isEmpty
      {
        if chunk.count > maxPdfBytes - data.count { return channelError("file_too_large") }
        data.append(chunk)
      }
      return FlutterStandardTypedData(bytes: data)
    } catch {
      return channelError("pdf_unreadable")
    }
  }

  private func recognizePhoto(_ data: Data) -> Any {
    guard data.count <= maxPhotoBytes else { return channelError("file_too_large") }
    guard let source = CGImageSourceCreateWithData(
      data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary
    ), let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = info[kCGImagePropertyPixelWidth] as? Int,
      let height = info[kCGImagePropertyPixelHeight] as? Int,
      width > 0, height > 0
    else { return channelError("photo_unreadable") }

    guard width <= maxPhotoPixels / height else { return channelError("file_too_large") }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: maxRecognitionEdge,
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return channelError("photo_unreadable") }

    do {
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      let languages = try request.supportedRecognitionLanguages()
      if let portuguese = languages.first(where: { $0.hasPrefix("pt") }) {
        request.recognitionLanguages = [portuguese]
      }
      try VNImageRequestHandler(cgImage: image).perform([request])
      let text = joinParagraphs(request.results ?? [])
      return text.utf16.count > maxTextLength ? channelError("text_too_long") : text
    } catch {
      return channelError("photo_unreadable")
    }
  }

  private func joinParagraphs(_ observations: [VNRecognizedTextObservation]) -> String {
    var paragraphs = ""
    var previous: CGRect?
    for observation in observations {
      guard let text = observation.topCandidates(1).first?.string, !text.isEmpty else {
        continue
      }
      let bounds = observation.boundingBox
      if let previous {
        let gap = previous.minY - bounds.maxY
        let lineHeight = max(previous.height, bounds.height)
        paragraphs += gap > lineHeight * 0.75 ? "\n" : " "
      }
      paragraphs += text
      previous = bounds
    }
    return paragraphs
  }

  private func channelError(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }
}
