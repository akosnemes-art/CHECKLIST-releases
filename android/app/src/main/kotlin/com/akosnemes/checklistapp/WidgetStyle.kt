package com.akosnemes.checklistapp

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.os.Build
import android.graphics.Shader
import android.graphics.Typeface
import org.json.JSONObject
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.format.TextStyle
import java.time.temporal.IsoFields
import java.util.Locale
import kotlin.math.min

internal class WidgetStyle(context: Context, private val theme: String, private val overrides: JSONObject?) {
    // Background, panel, ink, accent and frame, in app palette order.
    private val palette = when (theme) {
        "pencil" -> "F7F5F2 E7E6E3 101010 666B70 858C94"
        "pastel" -> "E7EEF8 F0F4FC 354461 CBB9F2 B5C5DB"
        "goth" -> "100D10 1B161B F3E8DC D6B583 785A69"
        "blackMetal" -> "09090C 131216 ECE9E8 DA7781 751823"
        "pixel" -> "060C09 0E1912 D9FFDF A9FF42 46865A"
        "cyberpunk" -> "0A090D 120F17 FFECE7 FF7881 379BFF"
        "sv" -> "FFECC8 FFE8BB 422A22 426438 764330"
        else -> "0D0912 17101F F8F7FF 922FD0 5A9BFF"
    }.split(' ')
    private fun colour(index: Int, role: String) =
        overrides?.optLong(role)?.takeIf { it in 0xff000000L..0xffffffffL }?.toInt()
            ?: Color.parseColor("#" + palette[index])
    // Canvas coordinates are dp. Android returns the launcher radius in pixels.
    private val launcherRadius = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        context.resources.getDimension(android.R.dimen.system_app_widget_background_radius) /
            context.resources.displayMetrics.density
    } else 16f
    private val background = colour(0, "background")
    private val panel = colour(1, "panel")
    private val ink = colour(2, "text")
    private val accent = colour(3, "checklistAccent")
    private val border = colour(4, "borders")
    private val face = when (theme) {
        "pastel" -> "Manrope"
        "sv" -> "VT323-Regular"
        "pixel" -> "PixelifySans"
        "cyberpunk" -> "Rajdhani-Bold"
        else -> null
    }?.let {
        runCatching { Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$it.ttf") }.getOrNull()
    } ?: if (theme == "goth") Typeface.SERIF else Typeface.DEFAULT

    fun draw(grid: WidgetMonth, width: Int, height: Int, label: String,
             locale: Locale, weeks: Boolean): Bitmap {
        // Keep a single RemoteViews bitmap below 900 KiB even on tablets.
        val scale = min(2.5f, 480f / maxOf(width, height))
        val bitmap = Bitmap.createBitmap((width * scale).toInt(), (height * scale).toInt(),
            Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.scale(scale, scale)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = face; textAlign = Paint.Align.CENTER }
        val w = width.toFloat()
        val h = height.toFloat()
        val milk = theme == "pastel"
        val radius = launcherRadius.coerceIn(0f, min(w, h) / 2)
        val inset = 1f
        val rim = if (theme == "sv") 4f else 1.5f
        fun box(left: Float, top: Float, right: Float, bottom: Float, color: Int, r: Float = 0f) {
            paint.color = color
            canvas.drawRoundRect(left, top, right, bottom, r, r, paint)
        }
        fun text(value: String, x: Float, y: Float, size: Float, color: Int, maxWidth: Float, bold: Boolean = false) {
            paint.color = color
            paint.isFakeBoldText = bold
            paint.textSize = if (theme == "sv") size * 1.22f else size
            val length = paint.measureText(value)
            if (length > maxWidth) paint.textSize *= maxWidth / length
            canvas.drawText(value, x, y - (paint.ascent() + paint.descent()) / 2, paint)
        }
        if (theme == "goth" || milk) {
            paint.shader = LinearGradient(0f, 0f, w, h, if (milk) Color.WHITE else accent,
                border, Shader.TileMode.CLAMP)
        }
        box(inset, inset, w - inset, h - inset, border, radius)
        paint.shader = null
        val inner = inset + rim
        box(inner, inner, w - inner, h - inner, background, (radius - rim).coerceAtLeast(0f))
        val headerRadius = (radius - 5f).coerceAtLeast(0f)
        val header = Path().apply {
            addRoundRect(6f, 6f, w - 6f, 42f, floatArrayOf(
                headerRadius, headerRadius, headerRadius, headerRadius, 0f, 0f, 0f, 0f
            ), Path.Direction.CW)
        }
        paint.color = panel
        canvas.drawPath(header, paint)
        if (theme == "cyberpunk" || theme == "pixel") paint.setShadowLayer(3f, 0f, 0f, accent)
        text(label, w / 2, 24f, 19f, ink, w - 94f, true)
        for (direction in listOf(-1, 1)) {
            val x = if (direction < 0) 24f else w - 24f
            paint.strokeWidth = 2.5f
            paint.color = if (milk) ink else accent
            for (dy in listOf(-6f, 6f)) {
                canvas.drawLine(x - direction * 3, 24f + dy, x + direction * 3, 24f, paint)
            }
        }
        paint.clearShadowLayer()
        val margin = if (weeks) 27f else 7f
        val cell = (w - margin - 7) / 7
        val row = (h - 69f) / grid.rows
        for (column in 0..6) {
            val weekday = DayOfWeek.of(column + 1)
            val name = weekday.getDisplayName(if (locale.language == "zh") TextStyle.NARROW else TextStyle.SHORT, locale)
            text(name, margin + cell * (column + .5f), 53f, 11.5f, ink, cell - 3, true)
        }
        box(9f, 62f, w - 9, 63f, border)
        if (weeks) {
            for (i in 0 until grid.rows) {
                val monday = grid.first.plusDays((i * 7 - grid.offset).toLong())
                text(monday.get(IsoFields.WEEK_OF_WEEK_BASED_YEAR).toString(), 16f,
                    64 + row * (i + .5f), min(10f, row * .55f), if (milk) ink else accent, 17f)
            }
        }
        val today = LocalDate.now()
        for (day in 1..grid.month.lengthOfMonth()) {
            val index = day - 1 + grid.offset
            val x = margin + (index % 7 + .5f) * cell
            val y = 64f + (index / 7 + .5f) * row
            val current = grid.month.atDay(day) == today
            val half = min(cell, row) * .48f
            if (current) {
                if (milk) paint.setShadowLayer(3f, 1.5f, 2f, border)
                if (theme == "cyberpunk") {
                    val cut = min(5f, half * .45f)
                    val badge = Path().apply {
                        moveTo(x - half, y - half + cut)
                        lineTo(x - half + cut, y - half)
                        lineTo(x + half, y - half)
                        lineTo(x + half, y + half)
                        lineTo(x - half, y + half)
                        close()
                    }
                    paint.color = accent
                    canvas.drawPath(badge, paint)
                } else {
                    box(x - half, y - half, x + half, y + half, accent, if (milk) 18f else 0f)
                }
                paint.clearShadowLayer()
            }
            val foreground = if (!current) ink else if (Color.luminance(accent) > .179f) Color.BLACK else Color.WHITE
            text(day.toString(), x, y - 1.5f, min(17f, half * 1.22f), foreground, cell - 5f, current)
            val dot = grid.dots[day]
            val markY = y + min(11f, row * .35f)
            if (dot != null) {
                paint.color = if (current) foreground else dot.colour ?: accent
                canvas.drawCircle(if (grid.bells[day]) x - 3 else x, markY, 1.8f, paint)
            }
            if (grid.bells[day]) {
                val bx = if (dot == null) x else x + 3
                box(bx - 1.7f, markY - 1.7f, bx + 1.7f, markY + 1.7f, if (current) foreground else accent)
            }
        }
        return bitmap
    }
}
