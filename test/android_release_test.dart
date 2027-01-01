import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android hands only the HTTPS URL to an explicit browser', () {
    final source = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/ExternalLinkHandler.kt',
    ).readAsStringSync();
    expect(source, contains('activity.startActivity(url, options)'));
    expect(source, contains('.setItems(candidates'));
    expect(source, contains('recipient !in browsers()'));
    expect(source, contains('setNegativeButton(android.R.string.cancel'));
    expect(source, contains('var outcome = "cancelled"'));
    expect(source, contains('setShareIdentityEnabled(false)'));
    expect(source, contains('url.component = ComponentName('));
    expect(source, contains('filter.countDataAuthorities() != 0'));
    expect(source, contains('parsed.rawUserInfo != null'));
    expect(source, isNot(contains('putExtra(')));
    expect(source, isNot(contains('startActivityForResult(')));
    final lock = File('pubspec.lock').readAsStringSync();
    expect(lock, isNot(contains('  url_launcher_')));
  });

  test('camera and file picker request no broad media or storage permissions',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.CAMERA'));
    for (final permission in [
      'RECORD_AUDIO',
      'READ_EXTERNAL_STORAGE',
      'WRITE_EXTERNAL_STORAGE',
    ]) {
      expect(
          manifest,
          matches('android:name="android.permission.$permission"'
              r'\s+tools:node="remove"'));
    }
  });

  test('mobile cameras have no OCR runtime or plaintext photo staging', () {
    const dir = 'android/app/src/main/kotlin/com/akosnemes/checklistapp';
    final camera = File('$dir/PhotoCapture.kt').readAsStringSync();
    expect(camera, contains('ImageReader.newInstance'));
    expect(camera, isNot(contains('java.io.File')));
    final build = File('android/app/build.gradle.kts').readAsStringSync();
    expect(build, contains('isMinifyEnabled = true'));
    for (final dependency in [
      'onnxruntime',
      'opencv',
      'ppocr',
      'zxing',
      'camera_android_camerax'
    ]) {
      expect(build.toLowerCase(), isNot(contains(dependency)));
      expect(
          File('pubspec.lock').readAsStringSync(), isNot(contains(dependency)));
    }
    expect(File('ios/Runner/PhotoRecognition.swift').existsSync(), isFalse);
    expect(
        Directory('android/app/src/main/assets/models').existsSync(), isFalse);
    final activity = File('$dir/MainActivity.kt').readAsStringSync();
    expect(activity, contains('ChecklistPlugins.register(flutterEngine)'));
    final plugins = File('$dir/ChecklistPlugins.kt').readAsStringSync();
    expect(plugins, contains('add(SensorsPlugin())'));
    expect(plugins, isNot(contains('FilePickerPlugin')));
    expect(build, contains('GeneratedPluginRegister'));
    expect(build, contains('com/akosnemes/checklistapp/ChecklistPlugins'));
    expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('<queries tools:node="replace">'));
    expect(activity, isNot(contains('super.configureFlutterEngine')));
    expect(activity, contains('intent.setClassName('));
    expect(activity, isNot(contains('getDeclaredMethod')));
    expect(activity, isNot(contains('Log.')));
    expect(File('$dir/AlarmSoundService.kt').readAsStringSync(),
        contains('!validReminderId(id)'));
  });

  test('Play keeps camera hardware optional and omits the profiling receiver',
      () {
    final main =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final feature in ['camera', 'camera.any', 'camera.autofocus']) {
      expect(
        main,
        matches(
          '<uses-feature\\s+android:name="android.hardware.$feature"'
          r'\s+android:required="false"',
        ),
      );
    }
    expect(
      main,
      matches(
        r'android:name="android.hardware.camera.any"\s+android:required="false"\s+tools:node="replace"',
      ),
    );
    final play =
        File('android/app/src/play/AndroidManifest.xml').readAsStringSync();
    expect(
      play,
      matches(
        r'android:name="androidx.profileinstaller.ProfileInstallReceiver"\s+tools:node="remove"',
      ),
    );
  });

  test('Android document I/O requires a grant for the selected URI', () {
    final source = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/DocumentTransfer.kt',
    ).readAsStringSync();
    final grantCheck = source.indexOf('!activity.hasDocumentGrant(uri, mode)');
    expect(grantCheck, isNonNegative);
    expect(source.indexOf('contentResolver.openInputStream(uri)'),
        greaterThan(grantCheck));
    expect(source.indexOf('contentResolver.openOutputStream(uri, "wt")'),
        greaterThan(grantCheck));
    expect(source, contains('uri.scheme == "content"'));
    expect(source, contains('checkUriPermission('));
    expect(source, contains('copyBoundedInput(it, bytes, request.byteLimit)'));
  });

  test('Android strips internet permission and packages no online previews',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
        manifest,
        matches(
          r'android:name="android.permission.INTERNET"\s+tools:node="remove"',
        ));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    expect(
        File(
          'android/app/src/main/kotlin/com/akosnemes/checklistapp/WebsitePreviewCapture.kt',
        ).existsSync(),
        isFalse);
    expect(File('ios/Runner/WebsitePreview.swift').existsSync(), isFalse);
  });

  test('Android ships without the legacy preference deserializer', () {
    final lock = File('pubspec.lock').readAsStringSync();
    expect(lock, isNot(contains('  shared_preferences_android:')));
    expect(lock, contains('  shared_preferences_foundation:'));
  });

  test('Android reminders use exact alarm-clock scheduling and alarm audio',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifest, contains('android.permission.FOREGROUND_SERVICE'));
    expect(manifest, contains('android.permission.WAKE_LOCK'));
    expect(manifest, contains('.AlarmReceiver'));
    expect(manifest, contains('.ReminderBootReceiver'));
    expect(manifest, contains('.AlarmSoundService'));

    final scheduler = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/ReminderScheduler.kt',
    ).readAsStringSync();
    expect(scheduler, contains('setAlarmClock('));
    expect(scheduler, contains('fun restore(context: Context)'));
    expect(scheduler, contains('if (uri != reminderUri(id)) return false'));
    final receiver = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/AlarmReceiver.kt',
    ).readAsStringSync();
    expect(
        receiver,
        contains(
            'ReminderScheduler.isScheduledDelivery(context, intent.data)'));
    expect(receiver, isNot(contains('getStringExtra(')));

    final alarmService = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/AlarmSoundService.kt',
    ).readAsStringSync();
    expect(alarmService, contains('AudioAttributes.USAGE_ALARM'));
    expect(alarmService, contains('isLooping = true'));
    expect(alarmService, contains('setWakeMode('));
    expect(
        alarmService,
        contains(
            'addAction(0, strings.getString(R.string.stop_alarm), stopIntent)'));

    final activity = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/MainActivity.kt',
    ).readAsStringSync();
    expect(activity, contains('"checklist/reminders"'));
    expect(activity, contains('ReminderScheduler.sync('));
  });

  test('Android release launcher starts Flutter with app-owned intent data',
      () {
    final activity = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/MainActivity.kt',
    ).readAsStringSync();
    expect(activity,
        contains('setIntent(checklistLaunchIntent())\n        super.onCreate'));
    expect(activity, contains('super.onNewIntent(checklistLaunchIntent())'));
    final sanitizer = activity.substring(
      activity.indexOf('private fun checklistLaunchIntent('),
      activity.indexOf('override fun configureFlutterEngine('),
    );
    expect(sanitizer, isNot(contains('return incoming')));
    expect(sanitizer, contains('return Intent(Intent.ACTION_MAIN)'));
    expect(sanitizer, isNot(contains('incoming.extras')));
    expect(sanitizer, isNot(contains('incoming.data')));
    expect(sanitizer, isNot(contains('incoming.flags')));
  });

  test('Android biometric auth uses platform prompts without the CBC shim', () {
    final handler = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/AndroidBiometricUnlock.kt',
    ).readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    expect(handler, contains('android.hardware.biometrics.BiometricPrompt'));
    expect(
        handler, contains('android.hardware.fingerprint.FingerprintManager'));
    expect(handler, contains('builder.build().authenticate(signal, executor,'));
    expect(handler, isNot(contains('CryptoObject')));
    expect(handler, isNot(contains('DEVICE_CREDENTIAL')));
    expect(lock, isNot(contains('  local_auth_android:')));
    expect(lock, contains('  local_auth_darwin:'));
    final vault = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/LocalVault.kt',
    ).readAsStringSync();
    expect(vault, contains('AES/GCM/NoPadding'));
  });

  test('Android clipboard covers the Flutter toolbar and keyboard adapter', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('io.flutter.plugin.platform.PlatformPlugin'));
    expect(
        gradle, contains('io.flutter.plugin.editing.InputConnectionAdaptor'));
    expect(gradle, contains('InstrumentationScope.ALL'));
    expect(gradle, contains('com/akosnemes/checklistapp/PrivateClipboard'));
    final clipboard = File(
      'android/app/src/main/kotlin/com/akosnemes/checklistapp/PrivateClipboard.kt',
    ).readAsStringSync();
    expect(clipboard, contains('private var clip: ClipData? = null'));
    expect(clipboard, isNot(contains('receiver.setPrimaryClip')));
    expect(clipboard, isNot(contains('receiver.getPrimaryClip')));
  });
}
