import 'dart:convert';
import 'dart:io';
import 'package:checklist_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const alarms = MethodChannel('checklist/ringing');
  const records = MethodChannel('checklist/alarmRecords');
  final calls = <MethodCall>[];
  final data = <String, Object>{
    'privacy': '1.1|2026-01-01T00:00:00Z',
    'projects':
        '[{"id":"abc","name":"Packing"},{"id":"other","name":"Private"}]',
    'calendarEntries': '[{"id":"def","title":"Lunch"}]',
  };
  bool locked = false;
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    locked = false;
    calls.clear();
    data.remove('appProtection');
    data['theme'] = 'boi';
    data['language'] = 'english';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(records, (call) async {
      calls.add(call);
      return data.containsKey(call.method)
          ? utf8.encode(jsonEncode(data[call.method]))
          : null;
    });
    messenger.setMockMethodCallHandler(alarms, (call) async {
      calls.add(call);
      return switch (call.method) {
        'locked' => locked,
        'active' => ['checklist:abc', 'calendar:def'],
        'snooze' => false,
        _ => true,
      };
    });
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const ChecklistApp(alarm: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets(
      'only ringing items appear, wheel selects delay, failed snooze retains Stop',
      (tester) async {
    await open(tester);
    expect(find.text('Packing'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Private'), findsNothing);
    final wheel =
        tester.widget<ListWheelScrollView>(find.byType(ListWheelScrollView));
    final controller = wheel.controller! as FixedExtentScrollController;
    expect(controller.selectedItem, 9);
    controller.jumpToItem(24);
    await tester.pump();
    await tester.tap(find.text('snooze'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(calls.singleWhere((c) => c.method == 'snooze').arguments, 25);
    expect(find.textContaining('Could not snooze'), findsOneWidget);
    await tester.tap(find.text('stop'));
    expect(calls.last.method, 'stop');
  });
  testWidgets('lock screen hides titles and retains localized controls',
      (tester) async {
    locked = true;
    data['language'] = 'hungarian';
    await open(tester);
    expect(find.text('szundi'), findsOneWidget);
    expect(find.text('leállítás'), findsOneWidget);
    expect(find.text('feloldás'), findsOneWidget);
    expect(calls.any((c) => c.method == 'projects'), isFalse);
  });
  testWidgets('app protection blocks title access even on unlocked phone',
      (tester) async {
    data['appProtection'] = '{"biometrics":true}';
    await open(tester);
    expect(calls.any((c) => c.method == 'active'), isFalse);
    expect(find.text('stop'), findsOneWidget);
  });
  for (final theme in AppTheme.values) {
    testWidgets('alarm uses ${theme.name} theme on compact phones',
        (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      data['theme'] = theme == AppTheme.copper ? 'goth' : theme.name;
      await open(tester);
      final context = tester.element(find.byType(ListWheelScrollView));
      expect(
          Theme.of(context)
              .extensions
              .values
              .any((dynamic e) => e.appearance == theme),
          isTrue);
      expect(find.text('stop').hitTestable(), findsOneWidget);
      expect(find.text('snooze').hitTestable(), findsOneWidget);
    });
  }
  test(
      'alarm runs in a private lock-screen activity with notification fallback',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.USE_FULL_SCREEN_INTENT'));
    expect(
        manifest,
        matches(RegExp(
            r'android:name=".AlarmActivity"\s+android:exported="false"')));
    const root = 'android/app/src/main/kotlin/com/akosnemes/checklistapp';
    final service = File('$root/AlarmSoundService.kt').readAsStringSync();
    expect(service, contains('.setFullScreenIntent(openIntent, true)'));
    expect(service, contains('.setContentIntent(openIntent)'));
    final activity = File('$root/AlarmActivity.kt').readAsStringSync();
    expect(activity, contains('setShowWhenLocked(overLock)'));
    expect(activity, contains('setTurnScreenOn(true)'));
  });
}
