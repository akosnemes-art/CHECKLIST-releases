import 'package:checklist_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_preferences.dart';

Finder _key(String name) => find.byKey(ValueKey(name));

void _desktopSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openNotes(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('NOTES'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Settings offers independently optional PIN and biometrics',
      (tester) async {
    _desktopSize(tester);
    TestPreferences.setMockInitialValues({'checklist.welcome.v1': true});
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    await tester.tap(_key('settings-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(_key('settings-security'));
    await tester.pumpAndSettle();
    expect(_key('settings-security-page'), findsOneWidget);
    expect(find.text('set a PIN'), findsOneWidget);
    expect(find.text('enable biometrics'), findsOneWidget);
    await tester.tap(_key('security-pin'));
    await tester.pumpAndSettle();
    expect(_key('security-secret-dialog'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'cancel'));
    await tester.pumpAndSettle();
    expect(find.text('remove PIN'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final (theme, frame, surface) in [
    (
      'pencil',
      const BorderSide(color: Color(0xFF858C94), width: 2),
      const Color(0xFFE7E6E3)
    ),
    ('pastel', BorderSide.none, const Color(0xFFF0F4FC)),
  ]) {
    testWidgets(
        'create-note popup follows $theme and reveals content after the frame',
        (tester) async {
      _desktopSize(tester);
      TestPreferences.setMockInitialValues({
        'checklist.welcome.v1': true,
        'checklist.theme.v1': theme,
      });
      await tester.pumpWidget(const ChecklistApp());
      await tester.pumpAndSettle();
      await _openNotes(tester);
      await tester.tap(_key('sidebar-create-button'));
      await tester.pump();

      final finder = _key('note-details-dialog');
      final route = ModalRoute.of(tester.element(finder))!;
      expect(
          route.transitionDuration.inMilliseconds, inInclusiveRange(1, 1500));
      double titleOpacity() =>
          (tester.widget<AlertDialog>(finder).title as FadeTransition)
              .opacity
              .value;

      expect(titleOpacity(), 0);
      await tester.pump(const Duration(milliseconds: 100));
      final dialog = tester.widget<AlertDialog>(finder);
      expect((dialog.shape! as RoundedRectangleBorder).side, frame);
      expect(dialog.backgroundColor, surface);
      expect(titleOpacity(), 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(titleOpacity(), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(titleOpacity(), 1);
    });
  }

  testWidgets('German and Simplified Chinese localize and persist',
      (tester) async {
    _desktopSize(tester);
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.notes.v1':
          '[{"id":"note","name":"Original title","createdAt":"2026-11-13T12:00:00","content":"","categoryId":null}]',
    });
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    await _openNotes(tester);
    await tester.tap(_key('settings-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(_key('settings-language'));
    await tester.pumpAndSettle();

    await tester.tap(_key('language-german'));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('13.11.2026'), findsWidgets);
    expect(find.text('Original title'), findsWidgets);

    await tester.tap(_key('language-chinese'));
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('2026年11月13日'), findsWidgets);
    final prefs = await TestPreferences.getInstance();
    expect(prefs.getString('checklist.language.v1'), 'chinese');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
  });

  testWidgets('typing web links makes no network or browser request',
      (tester) async {
    _desktopSize(tester);
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.notes.v1':
          '[{"id":"note","name":"Websites","createdAt":"2026-11-13T12:00:00","content":"","categoryId":null}]',
    });
    const channels = [
      MethodChannel('checklist/website_previews'),
      MethodChannel('checklist/link_handlers'),
    ];
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
    }
    addTearDown(() {
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    await _openNotes(tester);
    await tester.enterText(
        _key('note-content-field'), 'http://example.org https://example.net');
    await tester.pump(const Duration(seconds: 2));
    expect(calls, isEmpty);
    expect(_key('note-website-gallery'), findsNothing);
    expect(_key('note-format-bold'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
