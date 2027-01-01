import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import 'local_vault.dart';

class EncryptedBackup {
  // The format version fixes the KDF parameters before any untrusted input is
  // handled. Headers are authenticated as associated data.
  static const _magic = [0x43, 0x48, 0x4b, 0x4c, 0x53, 0x54, 0x01];
  static const _saltLength = 16;
  static const _nonceLength = 12;
  static const _tagLength = 16;
  static final _headerLength = _magic.length + _saltLength + _nonceLength;
  static const maxBytes = 32 * 1024 * 1024;

  static bool hasHeader(Uint8List bytes) =>
      bytes.length >= _magic.length &&
      listEquals(Uint8List.sublistView(bytes, 0, _magic.length), _magic);

  static Future<Uint8List> seal(Uint8List bytes, String passphrase) =>
      compute(_seal, (bytes, passphrase));

  static Future<Uint8List> open(Uint8List bytes, String passphrase) =>
      compute(_open, (bytes, passphrase));

  static Future<SecretKey> _key(String passphrase, List<int> salt) => Argon2id(
        parallelism: 1,
        memory: 32768,
        iterations: 3,
        hashLength: 32,
      ).deriveKeyFromPassword(password: passphrase, nonce: salt);

  static Future<Uint8List> _seal((Uint8List, String) request) async {
    final (cleartext, passphrase) = request;
    if (cleartext.length + _headerLength + _tagLength > maxBytes) {
      throw const FormatException('The backup file is too large.');
    }
    final salt = LocalVault.randomBytes(_saltLength);
    final nonce = LocalVault.randomBytes(_nonceLength);
    final header = Uint8List.fromList([..._magic, ...salt, ...nonce]);
    final key = await _key(passphrase, salt);
    try {
      final box = await AesGcm.with256bits().encrypt(
        cleartext,
        secretKey: key,
        nonce: nonce,
        aad: header,
      );
      return (BytesBuilder(copy: false)
            ..add(header)
            ..add(box.cipherText)
            ..add(box.mac.bytes))
          .takeBytes();
    } finally {
      key.destroy();
    }
  }

  static Future<Uint8List> _open((Uint8List, String) request) async {
    final (bytes, passphrase) = request;
    if (bytes.length <= _headerLength + _tagLength ||
        bytes.length > maxBytes ||
        !hasHeader(bytes)) {
      throw const FormatException('This is not a supported encrypted backup.');
    }
    final header = Uint8List.sublistView(bytes, 0, _headerLength);
    final salt = Uint8List.sublistView(
        header, _magic.length, _magic.length + _saltLength);
    final nonce = Uint8List.sublistView(header, _magic.length + _saltLength);
    final box = SecretBox(
      Uint8List.sublistView(bytes, _headerLength, bytes.length - _tagLength),
      nonce: nonce,
      mac: Mac(Uint8List.sublistView(bytes, bytes.length - _tagLength)),
    );
    final key = await _key(passphrase, salt);
    try {
      final cleartext =
          await AesGcm.with256bits().decrypt(box, secretKey: key, aad: header);
      return Uint8List.fromList(cleartext);
    } on SecretBoxAuthenticationError {
      throw const FormatException(
          'The passphrase is incorrect or the backup was changed.');
    } finally {
      key.destroy();
    }
  }
}
