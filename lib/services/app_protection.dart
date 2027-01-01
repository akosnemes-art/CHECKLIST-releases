import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth_darwin/types/auth_messages_ios.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

import 'local_vault.dart';

class AppProtection extends ChangeNotifier {
  static const _key = 'checklist.appProtection.v1';
  static const _androidBiometrics = MethodChannel('checklist/biometrics');
  Map<String, dynamic> _settings = {};
  bool ready = false;
  bool storageUnavailable = false;
  bool locked = false;
  bool busy = false;
  int _lockGeneration = 0;

  bool get pinEnabled => _settings['pin'] != null;
  bool get biometricsEnabled => _settings['biometrics'] == true;
  bool get enabled => pinEnabled || biometricsEnabled;

  static bool validPin(String pin) => RegExp(r'^\d{6,12}$').hasMatch(pin);

  Future<void> load() async {
    if (ready) return;
    try {
      final store = await VaultPreferences.open();
      final raw = store.getString(_key);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        if (decoded.containsKey('biometrics') &&
                decoded['biometrics'] is! bool ||
            decoded.containsKey('salt') != decoded.containsKey('pin') ||
            !const {'pin', 'salt', 'biometrics', 'attempts', 'retryAt'}
                .containsAll(decoded.keys)) {
          throw const FormatException('Invalid protection settings.');
        }
        if (decoded.containsKey('pin')) {
          if (base64Decode(decoded['pin'] as String).length != 32 ||
              base64Decode(decoded['salt'] as String).length != 16) {
            throw const FormatException('Invalid protection settings.');
          }
        }
        _settings = decoded;
      }
      locked = enabled;
    } catch (_) {
      storageUnavailable = true;
      locked = true;
    } finally {
      ready = true;
      notifyListeners();
    }
  }

  void lock() {
    if (!enabled) return;
    _lockGeneration++;
    if (locked) return;
    locked = true;
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    if (!validPin(pin)) throw const FormatException('Invalid PIN.');
    final salt = LocalVault.randomBytes(16);
    final verifier = await compute(_pinDigest, (pin, salt));
    await _save({
      ..._settings,
      'salt': base64Encode(salt),
      'pin': base64Encode(verifier),
      'attempts': 0,
      'retryAt': 0,
    });
  }

  Future<void> removePin() => _save({..._settings}
    ..remove('salt')
    ..remove('pin')
    ..remove('attempts')
    ..remove('retryAt'));

  Future<bool> setBiometrics(bool enabled) async {
    if (enabled && !await _authenticate()) return false;
    await _save({..._settings, 'biometrics': enabled});
    return true;
  }

  Future<String?> unlockWithPin(String pin) async {
    if (!pinEnabled || busy || !validPin(pin)) return 'Enter your PIN.';
    final now = DateTime.now().millisecondsSinceEpoch;
    final retryAt = _settings['retryAt'] as int? ?? 0;
    if (retryAt > now) return 'Too many attempts. Try again shortly.';
    final generation = _lockGeneration;
    busy = true;
    notifyListeners();
    try {
      final attempts = (_settings['attempts'] as int? ?? 0) + 1;
      final delaySeconds =
          attempts < 5 ? 0 : 30 * (1 << (attempts - 5).clamp(0, 5));
      await _save({
        ..._settings,
        'attempts': attempts,
        'retryAt': now + delaySeconds * 1000,
      });
      final expected = base64Decode(_settings['pin'] as String);
      final actual = await compute(
          _pinDigest, (pin, base64Decode(_settings['salt'] as String)));
      var difference = 0;
      for (var index = 0; index < expected.length; index++) {
        difference |= expected[index] ^ actual[index];
      }
      actual.fillRange(0, actual.length, 0);
      if (difference != 0) return 'Incorrect PIN.';
      return await _unlock(generation) ? null : 'Unlock again to continue.';
    } catch (_) {
      return 'Secure storage is unavailable.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> unlockWithBiometrics() async {
    if (!biometricsEnabled || busy) return false;
    final generation = _lockGeneration;
    busy = true;
    notifyListeners();
    try {
      if (!await _authenticate()) return false;
      return await _unlock(generation);
    } catch (_) {
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> _unlock(int generation) async {
    if (generation != _lockGeneration) return false;
    if (pinEnabled) {
      await _save({..._settings, 'attempts': 0, 'retryAt': 0});
    }
    if (generation != _lockGeneration) return false;
    locked = false;
    notifyListeners();
    return true;
  }

  Future<bool> _authenticate() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _androidBiometrics.invokeMethod<bool>('authenticate') ??
            false;
      }
      if (defaultTargetPlatform != TargetPlatform.iOS) return false;
      return await LocalAuthPlatform.instance.authenticate(
        localizedReason: 'Unlock CHECKLIST',
        authMessages: const [IOSAuthMessages()],
        options: const AuthenticationOptions(
          biometricOnly: true,
          useErrorDialogs: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _save(Map<String, dynamic> settings) async {
    final store = await VaultPreferences.open();
    if (!await store.setString(_key, jsonEncode(settings))) {
      throw StateError('Could not save protection settings.');
    }
    _settings = settings;
    notifyListeners();
  }
}

Future<Uint8List> _pinDigest((String, Uint8List) request) async {
  final (pin, salt) = request;
  final key = await Argon2id(
    parallelism: 1,
    memory: 32768,
    iterations: 3,
    hashLength: 32,
  ).deriveKeyFromPassword(password: pin, nonce: salt);
  try {
    return Uint8List.fromList(await key.extractBytes());
  } finally {
    key.destroy();
  }
}
