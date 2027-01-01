import 'dart:io';
import 'package:checklist_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_preferences.dart';

Finder byKey(String name) => find.byKey(ValueKey(name));

void main() {
  test('each policy includes its version, support contact and retention period',
      () {
    for (final language in ['en', 'hu', 'de', 'cs', 'fr', 'zh']) {
      final text =
          File('assets/privacy_policy/$language.md').readAsStringSync();
      for (final term in [
        '1.1',
        '13',
        '30',
        'akosnemes@proton.me',
        'Proton Mail'
      ]) {
        expect(text, contains(term), reason: language);
      }
    }
  });
  Future<void> open(WidgetTester tester) async {
    rootBundle.evict("assets/privacy_policy/en.md");
    rootBundle.evict("assets/privacy_policy/hu.md");
    tester.binding.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
      final key = String.fromCharCodes(message!.buffer
          .asUint8List(message.offsetInBytes, message.lengthInBytes));
      if (!key.startsWith('assets/privacy_policy/')) return null;
      return File(key).readAsBytesSync().buffer.asByteData();
    });
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.drag(byKey('policy-scroll'), const Offset(0, -16000));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'first launch blocks back, decline and early acceptance, then remembers the policy independently of the welcome build',
      (tester) async {
    TestPreferences.setMockInitialValues({}, policyAccepted: false);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    expect(find.byType(ChecklistHome), findsNothing);
    expect(tester.widget<CheckboxListTile>(byKey('policy-check')).onChanged,
        isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(byKey('policy-decline'));
    await tester.pumpAndSettle();
    final store = await TestPreferences.getInstance();
    expect(store.getString('checklist.privacy.v1'), isNull);
    expect(find.byType(ChecklistHome), findsNothing);
    await tester.tap(find.text('review policy'));
    await tester.pumpAndSettle();
    await end(tester);
    expect(
        tester.widget<FilledButton>(byKey('policy-accept')).onPressed, isNull);
    await tester.tap(byKey('policy-check'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('policy-accept'));
    await tester.pumpAndSettle();
    expect(byKey('welcome-dialog'), findsOneWidget);
    expect(store.getString('checklist.privacy.v1'), startsWith('1.1|'));
    await tester.pumpWidget(const SizedBox());
    await store.setString('checklist.lastSeenVersion.v1', '0.7.1+98');
    await open(tester);
    expect(byKey('privacy-gate'), findsNothing);
    expect(byKey('welcome-dialog'), findsOneWidget);
  });
  testWidgets(
      'an older policy requires review and changing language resets the controls',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.privacy.v1': '1.0|2026-12-01T00:00:00Z',
      'checklist.welcome.v1': true
    });
    await open(tester);
    await end(tester);
    await tester.tap(byKey('policy-check'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<CheckboxListTile>(byKey('policy-check')).value, isTrue);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Magyar').last);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(byKey('policy-check')).onChanged,
        isNull);
    expect(
        tester.widget<CheckboxListTile>(byKey('policy-check')).value, isFalse);
    expect(find.byType(ChecklistHome), findsNothing);
  });
}
