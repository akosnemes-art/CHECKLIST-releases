import 'dart:io';
import 'package:checklist_app/app_version.dart';
import 'package:checklist_app/main.dart';
import 'package:checklist_app/services/local_vault.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('one biometric session gates restored notes and open dialogs',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
      'checklist.appProtection.v1': '{"biometrics":true}',
      'checklist.notes.v1':
          '[{"id":"n","name":"Secret title","createdAt":"2026-01-01","content":"Private body"}]',
      'checklist.selectedNote.v1': 'n',
    });
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const channel = MethodChannel('checklist/biometrics');
    final messenger = tester.binding.defaultBinaryMessenger;
    var permit = false;
    messenger.setMockMethodCallHandler(channel, (_) async => permit);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistHome, skipOffstage: false), findsNothing);
    Future<void> unlock() async {
      await tester.tap(find.byIcon(Icons.fingerprint));
      await tester.pumpAndSettle();
    }

    await unlock();
    expect(find.byType(ChecklistHome, skipOffstage: false), findsNothing);
    permit = true;
    await unlock();
    await tester.tap(find.bySemanticsLabel('NOTES'));
    await tester.pumpAndSettle();
    expect(find.text('Private body'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('note-header-settings')));
    await tester.pumpAndSettle();
    expect(find.text('rename'), findsWidgets);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pumpAndSettle();
      expect(find.text('Private body'), findsNothing);
      expect(find.text('Secret title'), findsNothing);
      expect(find.text('rename'), findsNothing);
    }
    await unlock();
    expect(find.text('Private body'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('invalid stored protection fails closed', (tester) async {
    TestPreferences.setMockInitialValues(
        {'checklist.appProtection.v1': '{"biometrics":"yes"}'});
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    expect(find.text('Secure storage is unavailable.'), findsOneWidget);
    expect(find.byType(ChecklistHome, skipOffstage: false), findsNothing);
  });
  test('vault stages only sealed bytes and rejects redirected cover folders',
      () async {
    const channel = MethodChannel('checklist/vault');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final root = await Directory.systemTemp.createTemp('vault-test-');
    addTearDown(() => root.delete(recursive: true));
    final dest = File('${root.path}/covers/example.sealed');
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'seal');
      if (call.arguments['domain'] == 'cover:example') {
        expect(await dest.exists(), isFalse);
      }
      return Uint8List.fromList([8, 7, 6]);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await LocalVault.write(
        dest, 'cover:example', Uint8List.fromList([1, 2, 3]));
    expect(await dest.readAsBytes(), [8, 7, 6]);
    expect(await dest.parent.list().length, 1);
    await Link('${root.path}/redirect').create(dest.parent.path);
    await expectLater(
        LocalVault.write(
            File('${root.path}/redirect/test'), 'cover:test', Uint8List(1)),
        throwsA(isA<FileSystemException>()));
  });
  testWidgets('a linked-note preview cannot outlive an authenticated session',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
      'checklist.appProtection.v1': '{"biometrics":true}',
      'checklist.projects.v1':
          '[{"id":"project","name":"Read","createdAt":"2026-11-13","tasks":[{"id":"task","text":"Review","linkedNoteId":"note"}]}]',
      'checklist.notes.v1':
          '[{"id":"note","name":"Private title","createdAt":"2026-11-13","content":"Private body"}]',
    });
    const channel = MethodChannel('checklist/biometrics');
    final messenger = tester.binding.defaultBinaryMessenger;
    var permit = true;
    messenger.setMockMethodCallHandler(channel, (_) async => permit);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    final unlock = find.byIcon(Icons.fingerprint);
    await tester.tap(unlock);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-note-button-task')));
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('task-linked-note-dialog'));
    expect(preview, findsOneWidget);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pumpAndSettle();
      expect(preview, findsNothing);
    }
    permit = false;
    await tester.tap(unlock);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    permit = true;
    await tester.tap(unlock);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('camera preview can switch lenses and cancel without a file',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease
    });
    const channel = MethodChannel('checklist/photo');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add('${call.method}:${call.arguments}');
      if (call.method == 'open') {
        return {
          'texture': 2,
          'width': 1280,
          'height': 720,
          'turns': 1,
          'switch': true
        };
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a cover image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('camera'));
    await tester.pumpAndSettle();
    expect(find.byType(Texture), findsOneWidget);
    expect(tester.getSize(find.byType(Texture)), const Size(720, 1280));
    expect(
        find.ancestor(
            of: find.byType(Texture), matching: find.byType(RotatedBox)),
        findsNothing);
    await tester.tap(find.byKey(const ValueKey('switch-camera')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();
    expect(calls, ['open:false', 'open:true', 'close:null']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
