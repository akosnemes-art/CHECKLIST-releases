package com.akosnemes.checklistapp

import java.time.LocalDate
import java.time.YearMonth
import org.junit.Assert.*
import org.junit.Test

class WidgetMonthTest {
    @Test fun mondayFirstAndBoundedNavigation() {
        val grid = WidgetMonth(YearMonth.of(2026, 3))
        assertEquals(6, grid.offset)
        assertEquals(6, grid.rows)
        assertEquals(0, WidgetMonth(YearMonth.of(2026, 6)).offset)
        assertEquals(YearMonth.of(2027, 1), WidgetMonth(YearMonth.of(2026, 12)).move(1))
        assertEquals(YearMonth.of(1, 1), WidgetMonth(YearMonth.of(1, 1)).move(-1))
        assertEquals(YearMonth.of(9999, 12), WidgetMonth(YearMonth.of(9999, 12)).move(1))
    }

    @Test fun leapMonthClipsLongRangesAndKeepsAlarmSeparate() {
        val grid = WidgetMonth(YearMonth.of(2028, 2))
        val leap = LocalDate.of(2028, 2, 29)
        grid.add(WidgetMark(LocalDate.of(1, 1, 1), leap.minusDays(1), 42))
        assertEquals(42, grid.dots[1]?.colour)
        assertEquals(42, grid.dots[28]?.colour)
        assertNull(grid.dots[29])
        grid.add(WidgetMark(leap, leap, null, true))
        grid.add(WidgetMark(leap, LocalDate.MAX, 123))
        assertEquals(123, grid.dots[29]?.colour)
        assertTrue(grid.bells[29])
        assertFalse(grid.bells[28])
        assertNull(grid.dots[30])
    }
}
