import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const root = 'android/app/src/main';
  const native = '$root/kotlin/com/akosnemes/checklistapp';
  test('widget stays private and opens the app through a restricted alias', () {
    final manifest = File('$root/AndroidManifest.xml').readAsStringSync();
    for (final component in ['CalendarWidget', 'WidgetCalendarLaunch']) {
      expect(
          manifest,
          matches(RegExp(
              'android:name=".$component"[^>]+android:exported="false"')));
    }
    final source = File('$native/CalendarWidget.kt').readAsStringSync();
    expect(source, contains('PendingIntent.FLAG_IMMUTABLE'));
    expect(source, isNot(contains('PendingIntent.FLAG_MUTABLE')));
    expect(source, isNot(contains('getString("title")')));
    expect(source, isNot(contains('getString("name")')));
    expect(source.indexOf('record("appProtection")'),
        lessThan(source.indexOf('items("calendarEntries")')));
    expect(source,
        contains('settings.has("pin") || settings.optBoolean("biometrics")'));
    expect(source, contains('data.weekNumbers'));
    expect(source, contains('data.locale'));
    final xml =
        File('$root/res/xml/calendar_widget_info.xml').readAsStringSync();
    expect(xml, contains('android:resizeMode="horizontal|vertical"'));
    expect(xml, contains('android:widgetCategory="home_screen"'));
  });

  test('widget uses all saved theme palettes, overrides and localised controls',
      () {
    final style = File('$native/WidgetStyle.kt').readAsStringSync();
    expect(
        style, contains('android.R.dimen.system_app_widget_background_radius'));
    expect(style, contains('radius - rim'));
    expect(style, contains('lineTo(x - half + cut, y - half)'));
    for (final colour in [
      '922FD0',
      'F7F5F2',
      'CBB9F2',
      'D6B583',
      '751823',
      'A9FF42',
      '379BFF',
      '764330'
    ]) {
      expect(style, contains(colour));
    }
    for (final role in [
      'background',
      'panel',
      'text',
      'checklistAccent',
      'borders'
    ]) {
      expect(style, contains('"$role"'));
    }
    for (final locale in ['', '-cs', '-hu', '-fr', '-de', '-zh-rCN']) {
      final labels =
          File('$root/res/values$locale/widget_strings.xml').readAsStringSync();
      for (final key in ['widget_previous', 'widget_next', 'widget_label']) {
        expect(labels, contains(key));
      }
    }
  });
}
