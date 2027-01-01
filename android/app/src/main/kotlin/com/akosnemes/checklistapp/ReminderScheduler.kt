package com.akosnemes.checklistapp

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build

data class ChecklistReminder(
    val id: String,
    val timeMillis: Long,
)

internal fun validReminderId(id: String): Boolean =
    id.length <= 512 && id.substringBefore(':') in setOf("calendar", "checklist") &&
        id.substringAfter(':', "").isNotBlank() && id.none { it.isISOControl() }

object ReminderScheduler {
    private const val PREFS_NAME = "checklist.nativeReminders.v1"
    private const val TIME_PREFIX = "time:"
    private const val ORIGINAL = "original:"
    private const val TITLE_PREFIX = "title:"
    private const val LANGUAGE_KEY = "language"
    private val languageTags = mapOf(
        "english" to "en", "hungarian" to "hu", "french" to "fr",
        "czech" to "cs", "german" to "de", "chinese" to "zh-CN",
    )

    fun saveLanguage(context: Context, language: String?): Boolean {
        val tag = language?.let(languageTags::get) ?: return false
        // The alarm service only needs a locale before Flutter has opened the vault.
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit().putString(LANGUAGE_KEY, tag).apply()
        return true
    }

    fun languageTag(context: Context): String =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(LANGUAGE_KEY, "en") ?: "en"

    fun canSchedule(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            context.getSystemService(AlarmManager::class.java)?.canScheduleExactAlarms() == true

    fun sync(context: Context, reminders: List<ChecklistReminder>): Boolean {
        val preferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        val saved = preferences.all
        val upcoming = reminders.mapNotNull { reminder ->
            val original = saved["$ORIGINAL${reminder.id}"]
            val snooze = saved["$TIME_PREFIX${reminder.id}"] as? Long
            when {
                original == reminder.timeMillis && snooze != null && snooze > now ->
                    reminder.copy(timeMillis = snooze)
                reminder.timeMillis > now -> reminder
                else -> null
            }
        }
        val incoming = upcoming.associate { it.id to it.timeMillis }
        val editor = preferences.edit()
        for (key in saved.keys) {
            when {
                key.startsWith(TITLE_PREFIX) -> editor.remove(key)
                key.startsWith(TIME_PREFIX) -> {
                    val id = key.removePrefix(TIME_PREFIX)
                    if (id !in incoming) {
                        cancel(context, id)
                        editor.remove(key).remove("$ORIGINAL$id")
                    }
                }
            }
        }
        val allowed = canSchedule(context)
        for ((id, time) in incoming) {
            if (saved["$TIME_PREFIX$id"] != time) {
                editor.remove("$ORIGINAL$id").putLong("$TIME_PREFIX$id", time)
            }
        }
        editor.apply()
        if (allowed) scheduleUpcoming(context, upcoming)
        return allowed || upcoming.isEmpty()
    }

    // AlarmManager loses registrations after reboot or permission revocation.
    private val registered = mutableMapOf<String, Long>()

    private fun scheduleUpcoming(context: Context, upcoming: List<ChecklistReminder>) {
        for (item in upcoming) {
            if (registered[item.id] != item.timeMillis) schedule(context, item)
        }
    }

    fun restore(context: Context) {
        registered.clear()
        val saved = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).all
        val reminders = saved.entries.mapNotNull { (key, value) ->
            if (!key.startsWith(TIME_PREFIX) || value !is Long) return@mapNotNull null
            val id = key.removePrefix(TIME_PREFIX)
            ChecklistReminder(id, saved["$ORIGINAL$id"] as? Long ?: value)
        }
        sync(context, reminders)
    }

    fun consume(context: Context, id: String): Long {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val original = prefs.getLong("$ORIGINAL$id", prefs.getLong("$TIME_PREFIX$id", 0))
        prefs.edit().remove("$TIME_PREFIX$id").remove("$ORIGINAL$id").apply()
        registered.remove(id)
        return original
    }

    fun snooze(context: Context, alarms: Map<String, Long>, minutes: Int): Boolean {
        if (minutes !in 1..60 || alarms.isEmpty() || !canSchedule(context)) return false
        val time = System.currentTimeMillis() + minutes * 60_000L
        val editor = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
        val scheduled = mutableListOf<String>()
        try {
            for ((id, original) in alarms) {
                if (registered.containsKey(id)) continue
                schedule(context, ChecklistReminder(id, time))
                scheduled.add(id)
                editor.putLong("$ORIGINAL$id", original).putLong("$TIME_PREFIX$id", time)
            }
        } catch (_: RuntimeException) {
            scheduled.forEach { cancel(context, it) }
            return false
        }
        editor.apply()
        return scheduled.isNotEmpty()
    }

    fun isScheduledDelivery(context: Context, uri: Uri?): Boolean {
        val id = uri?.pathSegments?.singleOrNull()?.takeIf(::validReminderId) ?: return false
        if (uri != reminderUri(id)) return false
        val preferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return preferences.getLong("$TIME_PREFIX$id", 0L) in 1L..System.currentTimeMillis()
    }

    private fun schedule(context: Context, reminder: ChecklistReminder) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val alarmIntent = alarmPendingIntent(context, reminder)
        val showIntent = PendingIntent.getActivity(
            context,
            reminder.id.hashCode(),
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.setAlarmClock(
            AlarmManager.AlarmClockInfo(reminder.timeMillis, showIntent),
            alarmIntent,
        )
        registered[reminder.id] = reminder.timeMillis
    }

    private fun cancel(context: Context, id: String) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            data = reminderUri(id)
        }
        PendingIntent.getBroadcast(
            context,
            id.hashCode(),
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )?.let {
            alarmManager.cancel(it)
            it.cancel()
        }
        registered.remove(id)
    }

    private fun alarmPendingIntent(
        context: Context,
        reminder: ChecklistReminder,
    ): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            data = reminderUri(reminder.id)
        }
        return PendingIntent.getBroadcast(
            context,
            reminder.id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun reminderUri(id: String): Uri =
        Uri.parse("checklist://reminder/${Uri.encode(id)}")
}
