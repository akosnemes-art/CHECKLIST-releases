import Flutter
import UIKit
import UniformTypeIdentifiers

final class PhotoCapture: NSObject, UIDocumentPickerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
  private var reply: FlutterResult?
  func register(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "checklist/photo", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard call.method == "capture" || call.method == "pickImage" else { result(FlutterMethodNotImplemented); return }
        guard let self = self, self.reply == nil,
          let root = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })?.windows
            .first(where: { $0.isKeyWindow })?.rootViewController else {
          result(FlutterError(code: "camera", message: "Camera unavailable.", details: nil))
          return
        }
        if call.method == "pickImage" { self.browse(from: root, result: result); return }
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
          result(FlutterError(code: "camera", message: "Camera unavailable.", details: nil))
          return
        }
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.modalPresentationStyle = .fullScreen
        self.reply = result
        root.present(picker, animated: true)
      }
  }
  private func browse(from root: UIViewController, result: @escaping FlutterResult) {
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.image], asCopy: false)
    picker.delegate = self
    picker.allowsMultipleSelection = false
    reply = result
    root.present(picker, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let result = reply
    reply = nil
    result?(nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let completion = reply
    reply = nil
    guard urls.count == 1, let url = urls.first, url.isFileURL else { completion?(nil); return }
    DispatchQueue.global(qos: .userInitiated).async {
      let access = url.startAccessingSecurityScopedResource()
      defer { if access { url.stopAccessingSecurityScopedResource() } }
      var payload: Data?
      var error: NSError?
      NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { selected in
        let limit = 40 * 1024 * 1024
        guard let values = try? selected.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true, let size = values.fileSize, size > 0, size <= limit,
              let file = try? FileHandle(forReadingFrom: selected) else { return }
        defer { try? file.close() }
        if let bytes = try? file.read(upToCount: limit + 1), bytes.count == size { payload = bytes }
      }
      let data = payload
      DispatchQueue.main.async {
        guard let data = data else {
          completion?(FlutterError(code: "image", message: "Image unavailable.", details: nil))
          return
        }
        completion?(FlutterStandardTypedData(bytes: data))
      }
    }
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(picker, nil) }
  func imagePickerController(_ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
    guard let image = info[.originalImage] as? UIImage else { finish(picker, nil); return }
    let factor = min(1, 2000 / max(image.size.width, image.size.height))
    let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let bytes = UIGraphicsImageRenderer(size: size, format: format)
      .jpegData(withCompressionQuality: 0.9) { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    finish(picker, FlutterStandardTypedData(bytes: bytes))
  }
  private func finish(_ picker: UIImagePickerController, _ data: FlutterStandardTypedData?) {
    let result = reply
    reply = nil
    picker.dismiss(animated: true) { result?(data) }
  }
}
