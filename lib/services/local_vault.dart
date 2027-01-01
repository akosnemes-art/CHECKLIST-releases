import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'document_transfer.dart';

class LocalVault {
  static const _channel = MethodChannel('checklist/vault');
  static final _random = Random.secure();

  static bool get enabled => Platform.isAndroid || Platform.isIOS;

  static Future<Directory> directory() async {
    final path = await _channel.invokeMethod<String>('directory');
    if (path == null) throw StateError('Secure storage is unavailable.');
    final directory = Directory(path);
    await directory.create(recursive: true);
    return directory;
  }

  static Uint8List randomBytes(int count) =>
      Uint8List.fromList(List.generate(count, (_) => _random.nextInt(256)));

  static String randomId() => randomBytes(16)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();

  static Future<Uint8List> read(File file, String domain) async =>
      _crypt('open', domain, await file.readAsBytes());

  static Future<void> write(
      File file, String domain, Uint8List cleartext) async {
    final sealed = await _crypt('seal', domain, cleartext);
    await file.parent.create(recursive: true);
    if (await FileSystemEntity.type(file.parent.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const FileSystemException('Invalid vault directory.');
    }
    // Exclusive creation inside the private vault. Only ciphertext reaches disk.
    final part = File('${file.parent.path}/.pending-${randomId()}');
    await part.create(exclusive: true);
    try {
      await part.writeAsBytes(sealed, flush: true);
      await part.rename(file.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  static Future<Uint8List> _crypt(
      String method, String domain, Uint8List bytes) async {
    final output = await _channel.invokeMethod<Uint8List>(
      method,
      {'domain': domain, 'bytes': bytes},
    );
    if (output == null) throw StateError('Secure storage is unavailable.');
    return output;
  }
}

class VaultPreferences {
  VaultPreferences._(this._directory, [this._hostPreferences]);

  static Future<VaultPreferences>? _mobile;
  static Future<VaultPreferences>? _host;
  static SharedPreferencesStorePlatform? _hostStore;
  static const _legacyPrefix = 'flutter.';

  static Future<VaultPreferences> open() async {
    if (!LocalVault.enabled) {
      final store = SharedPreferencesStorePlatform.instance;
      if (!identical(store, _hostStore)) {
        _hostStore = store;
        _host = _openHostStore(store);
      }
      return _host!;
    }
    try {
      return await (_mobile ??= _migrate());
    } catch (_) {
      _mobile = null;
      rethrow;
    }
  }

  static Future<VaultPreferences> _openHostStore(
      SharedPreferencesStorePlatform platform) async {
    final result = VaultPreferences._(null, platform);
    final entries = await platform.getAll();
    result._values.addAll({
      for (final entry in entries.entries)
        if (entry.key.startsWith(_legacyPrefix))
          entry.key.substring(_legacyPrefix.length): entry.value,
    });
    return result;
  }

  static Future<VaultPreferences> _migrate() async {
    final root = await LocalVault.directory();
    final store = VaultPreferences._(Directory('${root.path}/records'));
    await store._directory!.create(recursive: true);

    await for (final entity in store._directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (!name.endsWith('.sealed')) continue;
      final key = name.substring(0, name.length - '.sealed'.length);
      store._values[key] = await store._read(entity, key);
    }

    if (Platform.isIOS) await store._migrateIosPreferences();
    await _migrateCovers(root);
    await DocumentTransfer.cleanTemporaryCopies();
    final cache = await getApplicationCacheDirectory();
    final previews = Directory('${cache.path}/website_previews');
    if (await FileSystemEntity.type(previews.path, followLinks: false) ==
        FileSystemEntityType.directory) {
      await previews.delete(recursive: true);
    }
    return store;
  }

  Future<void> _migrateIosPreferences() async {
    final legacy = SharedPreferencesStorePlatform.instance;
    final values = await legacy.getAll();
    for (final entry in values.entries) {
      if (!entry.key.startsWith('${_legacyPrefix}checklist.')) continue;
      final key = entry.key.substring(_legacyPrefix.length);
      if (!_values.containsKey(key)) {
        await _save(key, entry.value);
        await _read(_record(key), key);
      }
      if (!await legacy.remove(entry.key)) {
        throw StateError('Could not finish moving data to secure storage.');
      }
    }
  }

  static Future<void> _migrateCovers(Directory vault) async {
    final support = await getApplicationSupportDirectory();
    final legacy = Directory('${support.path}/covers');
    if (await FileSystemEntity.type(legacy.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return;
    }
    await for (final entity in legacy.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (!isCoverName(name)) continue;
      final sealed = File('${vault.path}/covers/$name.sealed');
      if (!await sealed.exists()) {
        await LocalVault.write(
            sealed, 'cover:$name', await entity.readAsBytes());
      }
      await LocalVault.read(sealed, 'cover:$name');
      await entity.delete();
    }
  }

  static bool isCoverName(String name) =>
      RegExp(r'^cover_(?:-?\d+|[0-9a-f]{32})\.(?:png|jpg)$').hasMatch(name);

  final Directory? _directory;
  final SharedPreferencesStorePlatform? _hostPreferences;
  final _values = <String, Object?>{};
  Future<void> _queue = Future.value();

  Object? get(String key) => _values[key];
  bool containsKey(String key) => _values[key] != null;
  String? getString(String key) => get(key) as String?;
  bool? getBool(String key) => get(key) as bool?;
  List<String>? getStringList(String key) =>
      (get(key) as List?)?.cast<String>();

  Future<bool> setString(String key, String value) => _change(key, value);

  Future<bool> setBool(String key, bool value) => _change(key, value);

  Future<bool> setStringList(String key, List<String> value) =>
      _change(key, List<String>.of(value));

  Future<bool> remove(String key) => _change(key, null);

  File _record(String key) => File('${_directory!.path}/$key.sealed');

  Future<Object?> _read(File file, String key) async =>
      jsonDecode(utf8.decode(await LocalVault.read(file, 'preference:$key')));

  Future<void> _save(String key, Object? value) async {
    await LocalVault.write(
      _record(key),
      'preference:$key',
      Uint8List.fromList(utf8.encode(jsonEncode(value))),
    );
    _values[key] = value;
    if (Platform.isAndroid &&
        const {
          'checklist.projects.v1',
          'checklist.calendarEntries.v1',
          'checklist.calendarWeekNumbers.v1',
          'checklist.theme.v1',
          'checklist.themeColours.v1',
          'checklist.language.v1',
          'checklist.appProtection.v1',
          'checklist.privacy.v1',
        }.contains(key)) {
      try {
        await const MethodChannel('checklist/calendarWidget')
            .invokeMethod<void>('refresh');
      } on PlatformException {
        // Widget availability is independent of a successful vault write.
      } on MissingPluginException {
        // Another engine may not host the Android widget bridge.
      }
    }
  }

  Future<bool> _change(String key, Object? value) {
    final next = _queue.then((_) async {
      if (_hostPreferences case final platform?) {
        final storageKey = '$_legacyPrefix$key';
        final saved = await switch (value) {
          null => platform.remove(storageKey),
          final bool item => platform.setValue('Bool', storageKey, item),
          final String item => platform.setValue('String', storageKey, item),
          final List<String> item =>
            platform.setValue('StringList', storageKey, item),
          _ => throw ArgumentError('Unsupported preference type.'),
        };
        if (saved) _values[key] = value;
        return saved;
      }
      await _save(key, value);
      return true;
    });
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }
}
