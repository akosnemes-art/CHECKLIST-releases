import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

enum DocumentInput {
  json(32 * 1024 * 1024, ['json']),
  backup(32 * 1024 * 1024, ['checklist', 'json']),
  cover(40 * 1024 * 1024, ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp']),
  receipt(12000000, null);

  const DocumentInput(this.maxBytes, this.extensions);

  final int maxBytes;
  final List<String>? extensions;
}

class DocumentTransfer {
  static const _channel = MethodChannel('checklist/documents');

  static Future<Uint8List?> pick(
    DocumentInput input, {
    String? dialogTitle,
  }) async {
    if (Platform.isAndroid) {
      return _channel.invokeMethod<Uint8List>('pick', input.name);
    }

    if (Platform.isIOS &&
        (input == DocumentInput.cover || input == DocumentInput.receipt)) {
      final bytes = await const MethodChannel('checklist/photo')
          .invokeMethod<Uint8List>('pickImage');
      if (bytes != null && bytes.length > input.maxBytes) {
        throw const FormatException('The selected file is too large.');
      }
      return bytes;
    }

    final selected = await FilePicker.pickFile(
      type: input == DocumentInput.backup && Platform.isIOS
          ? FileType.any
          : input.extensions == null
              ? FileType.image
              : FileType.custom,
      allowedExtensions: input == DocumentInput.backup && Platform.isIOS
          ? null
          : input.extensions,
      dialogTitle: dialogTitle,
    );
    if (selected == null) return null;
    try {
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in selected.readAsByteStream()) {
        if (chunk.length > input.maxBytes - bytes.length) {
          throw const FormatException('The selected file is too large.');
        }
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    } finally {
      await cleanTemporaryCopies();
    }
  }

  static Future<bool> saveBackup(
    String fileName,
    Uint8List bytes, {
    required String dialogTitle,
  }) async {
    if (Platform.isAndroid) {
      return await _channel.invokeMethod<bool>('saveBackup', {
            'fileName': fileName,
            'bytes': bytes,
          }) ??
          false;
    }

    try {
      return await FilePicker.saveFile(
            fileName: fileName,
            bytes: bytes,
            mimeType: 'application/octet-stream',
            dialogTitle: dialogTitle,
          ) !=
          null;
    } finally {
      await cleanTemporaryCopies();
    }
  }

  static Future<void> cleanTemporaryCopies() async {
    if (!Platform.isIOS) return;
    await FilePicker.clearTemporaryFiles();
  }
}
