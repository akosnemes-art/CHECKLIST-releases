package com.akosnemes.checklistapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Handler
import android.os.Looper
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener
import java.io.File
import java.time.LocalDate
import java.time.OffsetDateTime
import java.time.YearMonth
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.Executors

class CalendarWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        executor.execute {
            try {
                update(context.applicationContext, intent)
            } finally {
                pending?.finish()
            }
        }
    }

    companion object {
        private const val BACK = "com.akosnemes.checklistapp.PREVIOUS_MONTH"
        private const val NEXT = "com.akosnemes.checklistapp.NEXT_MONTH"
        private val executor = Executors.newSingleThreadExecutor()
        private val handler = Handler(Looper.getMainLooper())
        private var scheduled: Runnable? = null

        // Several records may be written together during a restore or a theme change.
        fun refresh(context: Context) {
            scheduled?.let { handler.removeCallbacks(it) }
            scheduled = Runnable {
                executor.execute { update(context, Intent()) }
            }.also { handler.postDelayed(it, 300) }
        }

        private fun update(context: Context, event: Intent) {
            val manager = AppWidgetManager.getInstance(context)
            val prefs = context.getSharedPreferences("widgetMonths", Context.MODE_PRIVATE)
            val id = runCatching { event.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, -1) }.getOrDefault(-1)
            if (event.action == AppWidgetManager.ACTION_APPWIDGET_DELETED) {
                if (id > 0) prefs.edit().remove(id.toString()).apply()
                return
            }
            val ids = manager.getAppWidgetIds(ComponentName(context, CalendarWidget::class.java))
            if (ids.isEmpty()) return
            val today = YearMonth.now()
            val direction = when (event.action) { BACK -> -1; NEXT -> 1; else -> 0 }
            val data = WidgetData(context)
            for (widget in ids) {
                if (direction != 0 && widget != id) continue
                val key = widget.toString()
                val saved = runCatching { prefs.getString(key, null)?.let { YearMonth.parse(it) } }.getOrNull()?.takeIf { it.year in 1..9999 } ?: today
                val month = WidgetMonth(saved).move(direction)
                if (direction != 0) {
                    // The current month follows the date automatically.
                    prefs.edit().putString(key, month.takeUnless { it == today }?.toString()).apply()
                }
                val grid = WidgetMonth(month)
                data.marks.forEach(grid::add)
                val options = manager.getAppWidgetOptions(widget)
                val landscape = context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
                val width = options.getInt(if (landscape) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
                    else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300).coerceIn(200, 650)
                val height = options.getInt(if (landscape) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
                    else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 240).coerceIn(170, 550)
                val views = RemoteViews(context.packageName, R.layout.calendar_widget)
                val label = month.format(DateTimeFormatter.ofPattern(
                    if (data.locale.language == "zh") "yyyy年M月" else "LLLL yyyy", data.locale))
                views.setImageViewBitmap(R.id.widget_month, data.style.draw(grid, width, height,
                    label, data.locale, data.weekNumbers))
                views.setContentDescription(R.id.widget_month, label)
                val localized = context.createConfigurationContext(Configuration(context.resources.configuration)
                    .apply { setLocale(data.locale) })
                fun arrow(view: Int, action: String, description: Int) {
                    val target = Intent(context, CalendarWidget::class.java).setAction(action)
                        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widget)
                    views.setContentDescription(view, localized.getString(description))
                    views.setOnClickPendingIntent(view, PendingIntent.getBroadcast(context, widget, target,
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
                }
                arrow(R.id.widget_previous, BACK, R.string.widget_previous)
                arrow(R.id.widget_next, NEXT, R.string.widget_next)
                val open = Intent(month.toString())
                    .setClassName(context, context.packageName + ".WidgetCalendarLaunch")
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP)
                views.setOnClickPendingIntent(R.id.widget_month,
                    PendingIntent.getActivity(context, widget, open, PendingIntent.FLAG_IMMUTABLE))
                manager.updateAppWidget(widget, views)
            }
        }
    }
}

// The launcher receives only a rasterised calendar. Never copy titles, notes,
// credentials or a plaintext calendar snapshot into widget preferences.
private class WidgetData(context: Context) {
    private val vault = LocalVault(context)
    private fun record(name: String): Any? {
        val key = "checklist.$name.v1"
        val file = File(vault.directory, "records/$key.sealed")
        if (!file.exists()) return null
        require(file.length() in 1..4194304L)
        return JSONTokener(vault.open("preference:$key", file.readBytes()).toString(Charsets.UTF_8)).nextValue()
    }

    private val theme = runCatching { record("theme") as? String }.getOrNull() ?: "boi"
    val locale: Locale = when (runCatching { record("language") }.getOrNull()) {
        "hungarian" -> Locale.forLanguageTag("hu")
        "french" -> Locale.FRENCH
        "czech" -> Locale.forLanguageTag("cs")
        "german" -> Locale.GERMAN
        "chinese" -> Locale.SIMPLIFIED_CHINESE
        else -> Locale.ENGLISH
    }
    val weekNumbers = runCatching { record("calendarWeekNumbers") != false }.getOrDefault(true)
    val style = WidgetStyle(context, theme, runCatching {
        JSONObject(record("themeColours") as String).optJSONObject(theme)
    }.getOrNull())

    val marks = runCatching { readMarks() }.getOrDefault(emptyList())

    private fun readMarks(): List<WidgetMark> {
        val policy = (record("privacy") as? String)?.split('|') ?: return emptyList()
        if (policy.size != 2 || policy.first() != "1.1") return emptyList()
        java.time.Instant.parse(policy.last())
        record("appProtection")?.let {
            val settings = JSONObject(it as String)
            if (settings.has("pin") || settings.optBoolean("biometrics")) return emptyList()
        }
        val marks = mutableListOf<WidgetMark>()
        fun items(name: String, add: (JSONObject) -> Unit) {
            val value = record(name) as? String ?: return
            val list = JSONArray(value)
            for (i in 0 until list.length()) add(list.getJSONObject(i))
        }
        items("calendarEntries") {
            val colour = it.optLong("colour").takeIf { argb -> argb in 0xff000000L..0xffffffffL }
            marks.add(WidgetMark(LocalDate.parse(it.getString("start")),
                LocalDate.parse(it.getString("end")), colour?.toInt()))
        }
        items("projects") { item ->
            if (!item.isNull("calendarDate")) {
                val date = LocalDate.parse(item.getString("calendarDate"))
                marks.add(WidgetMark(date, date, null))
            }
            if (!item.isNull("reminderAt")) {
                val raw = item.getString("reminderAt")
                val date = if (raw.endsWith("Z")) OffsetDateTime.parse(raw)
                    .atZoneSameInstant(ZoneId.systemDefault()).toLocalDate()
                else LocalDate.parse(raw.substringBefore('T'))
                marks.add(WidgetMark(date, date, null, true))
            }
        }
        return marks
    }
}
