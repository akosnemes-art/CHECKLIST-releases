import 'dart:io';

import 'package:flutter/services.dart';

import '../models/checklist_project.dart';
import '../models/calendar_entry.dart';

class ReminderService {
  static const channelName = 'checklist/reminders';
  static const _channel = MethodChannel(channelName);

  Future<void> sync(
      List<ChecklistProject> projects, List<CalendarEntry> entries,
      {String title = 'Checklist reminder'}) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    await _channel.invokeMethod<void>('sync', [
      for (final item in schedule(projects, entries)) {...item, 'title': title},
    ]);
  }

  Future<void> requestExactAlarmAccess() =>
      _channel.invokeMethod<void>('requestExactAlarmAccess');

  Future<void> setAlarmLanguage(String language) async {
    if (Platform.isAndroid) {
      await _channel.invokeMethod<void>('setLanguage', language);
    }
  }

  static List<Map<String, Object>> schedule(
    List<ChecklistProject> projects,
    List<CalendarEntry> entries,
  ) =>
      [
        for (final project in projects)
          if (project.reminderAt case final time?)
            {
              'id': 'checklist:${project.id}',
              'timeMillis': time.millisecondsSinceEpoch
            },
        for (final entry in entries)
          if (entry.alarmAt case final time?)
            {
              'id': 'calendar:${entry.id}',
              'timeMillis': time.millisecondsSinceEpoch,
            },
      ];
}
