import 'dart:async';
import 'dart:convert';

import 'package:checklist_app/services/app_protection.dart';
import 'package:checklist_app/services/encrypted_backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'helpers/test_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Android biometric cancel and a stale success keep the app locked',
      () async {
    TestPreferences.setMockInitialValues({});
    const channel = MethodChannel('checklist/biometrics');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final protection = AppProtection();
    addTearDown(protection.dispose);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'authenticate');
      expect(call.arguments, isNull);
      return true;
    });
    expect(await protection.setBiometrics(true), isTrue);
    protection.lock();

    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await protection.unlockWithBiometrics(), isFalse);
    expect(protection.locked, isTrue);

    final prompt = Completer<bool>();
    messenger.setMockMethodCallHandler(channel, (_) => prompt.future);
    final unlocking = protection.unlockWithBiometrics();
    protection.lock();
    prompt.complete(true);
    expect(await unlocking, isFalse);
    expect(protection.locked, isTrue);

    messenger.setMockMethodCallHandler(channel, (_) async => true);
    expect(await protection.unlockWithBiometrics(), isTrue);
    expect(protection.locked, isFalse);
  });

  test('portable backups authenticate the header and payload', () async {
    const passphrase = 'portable test passphrase';
    final data = Uint8List.fromList(utf8.encode('{"note":"private text"}'));
    final encrypted = await EncryptedBackup.seal(data, passphrase);
    final second = await EncryptedBackup.seal(data, passphrase);
    expect(encrypted, isNot(orderedEquals(second)));
    expect(utf8.decode(encrypted, allowMalformed: true),
        isNot(contains('private text')));
    expect(await EncryptedBackup.open(encrypted, passphrase), data);
    await expectLater(
      EncryptedBackup.open(encrypted, 'a different passphrase'),
      throwsFormatException,
    );
    for (final offset in [0, 7, encrypted.length - 17, encrypted.length - 1]) {
      final modified = Uint8List.fromList(encrypted);
      modified[offset] ^= 1;
      await expectLater(
          EncryptedBackup.open(modified, passphrase), throwsFormatException);
    }
  });

  test('PIN changes require a valid numeric PIN and the correct PIN unlocks',
      () async {
    TestPreferences.setMockInitialValues({});
    final protection = AppProtection();
    addTearDown(protection.dispose);
    await expectLater(protection.setPin('1234'), throwsFormatException);
    expect(protection.enabled, isFalse);
    await protection.setPin('671438');
    expect(protection.pinEnabled, isTrue);
    protection.lock();
    expect(protection.locked, isTrue);
    expect(await protection.unlockWithPin('000000'), 'Incorrect PIN.');
    expect(protection.locked, isTrue);
    expect(await protection.unlockWithPin('671438'), isNull);
    expect(protection.locked, isFalse);
    await protection.removePin();
    expect(protection.enabled, isFalse);
  });
}
