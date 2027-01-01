import CryptoKit
import Flutter
import Foundation
import Security

final class LocalVault {
  private let queue = DispatchQueue(label: "com.gather.checklist.localVault")
  private let service = "com.gather.checklist.localVault.v1"

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "checklist/vault", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      self.queue.async {
        let response: Any
        do {
          let directory = try self.directory()
          switch call.method {
          case "directory":
            response = directory.path
          case "seal", "open":
            guard let arguments = call.arguments as? [String: Any],
                  let domain = arguments["domain"] as? String, !domain.isEmpty,
                  domain.utf8.count <= 200,
                  let bytes = arguments["bytes"] as? FlutterStandardTypedData else {
              throw StorageError.invalidData
            }
            let associatedData = Data(domain.utf8)
            let key = try self.key(in: directory, allowCreate: call.method == "seal")
            if call.method == "seal" {
              let sealed = try AES.GCM.seal(bytes.data, using: key, authenticating: associatedData)
              guard let combined = sealed.combined else { throw StorageError.invalidData }
              response = FlutterStandardTypedData(bytes: combined)
            } else {
              let sealed = try AES.GCM.SealedBox(combined: bytes.data)
              response = FlutterStandardTypedData(
                bytes: try AES.GCM.open(sealed, using: key, authenticating: associatedData))
            }
          default:
            response = FlutterMethodNotImplemented
          }
        } catch {
          response = FlutterError(code: "vault_access", message: "Secure storage is unavailable.", details: nil)
        }
        DispatchQueue.main.async { result(response) }
      }
    }
  }

  private func directory() throws -> URL {
    var url = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    ).appendingPathComponent("checklist-vault", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try url.setResourceValues(values)
    return url
  }

  private func key(in directory: URL, allowCreate: Bool) throws -> SymmetricKey {
    let identifierFile = directory.appendingPathComponent("installation")
    let hasVaultData = (FileManager.default.enumerator(atPath: directory.path)?.allObjects
      .compactMap { $0 as? String }.contains { $0.hasSuffix(".sealed") }) ?? false
    let identifier: String
    if FileManager.default.fileExists(atPath: identifierFile.path) {
      identifier = try String(contentsOf: identifierFile, encoding: .utf8)
      guard UUID(uuidString: identifier) != nil else { throw StorageError.invalidData }
    } else {
      guard allowCreate, !hasVaultData else { throw StorageError.keyUnavailable }
      identifier = UUID().uuidString
      try Data(identifier.utf8).write(to: identifierFile, options: [.atomic, .completeFileProtection])
    }

    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: identifier,
      kSecAttrSynchronizable as String: false,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(
      query.merging([kSecReturnData as String: true]) { _, new in new } as CFDictionary, &item)
    if status == errSecSuccess {
      guard let data = item as? Data, data.count == 32 else { throw StorageError.keyUnavailable }
      return SymmetricKey(data: data)
    }
    guard status == errSecItemNotFound, allowCreate, !hasVaultData else {
      throw StorageError.keyUnavailable
    }

    let key = SymmetricKey(size: .bits256)
    query[kSecValueData as String] = key.withUnsafeBytes { Data($0) }
    query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else {
      throw StorageError.keyUnavailable
    }
    return key
  }

  private enum StorageError: Error {
    case keyUnavailable
    case invalidData
  }
}
