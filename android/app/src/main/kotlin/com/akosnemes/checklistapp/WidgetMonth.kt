package com.akosnemes.checklistapp

import java.time.LocalDate
import java.time.YearMonth

internal data class WidgetMark(val start: LocalDate, val end: LocalDate, val colour: Int?, val reminder: Boolean = false)

internal class WidgetMonth(val month: YearMonth) {
    val first = month.atDay(1)
    val offset = first.dayOfWeek.value - 1
    val rows = (offset + month.lengthOfMonth() + 6) / 7
    val dots = arrayOfNulls<WidgetMark>(32)
    val bells = BooleanArray(32)

    fun add(mark: WidgetMark) {
        val start = maxOf(first, mark.start)
        val end = minOf(month.atEndOfMonth(), mark.end)
        if (start > end) return
        for (day in start.dayOfMonth..end.dayOfMonth) {
            if (mark.reminder) bells[day] = true
            else if (dots[day] == null) dots[day] = mark
        }
    }

    fun move(amount: Int): YearMonth = month.plusMonths(amount.toLong())
        .takeIf { it.year in 1..9999 } ?: month
}
