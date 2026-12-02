package com.group6.spendsense.budget

import com.group6.spendsense.domain.model.BudgetPeriod
import java.time.DayOfWeek
import java.time.Instant
import java.time.ZoneId
import java.time.temporal.TemporalAdjusters

/**
 * Computes deterministic [startMillis, endMillis] epoch boundaries for Daily, Weekly (Mon–Sun),
 * and Monthly budget envelopes and dashboard summaries. Uses `java.time` (natively supported on API 26+).
 */
object BudgetPeriodCalculator {

    data class TimeWindow(
        val startMillis: Long,
        val endMillis: Long
    )

    fun getWindowFor(
        period: BudgetPeriod,
        referenceMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): TimeWindow {
        val localDate = Instant.ofEpochMilli(referenceMillis).atZone(zoneId).toLocalDate()
        if (period == BudgetPeriod.ALL_TIME) {
            val endMillis = localDate.plusYears(10)
                .atStartOfDay(zoneId)
                .toInstant()
                .toEpochMilli() - 1L
            return TimeWindow(startMillis = 0L, endMillis = endMillis)
        }
        val (startDate, nextPeriodStartDate) = when (period) {
            BudgetPeriod.DAILY -> localDate to localDate.plusDays(1)
            BudgetPeriod.WEEKLY -> {
                val monday = localDate.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
                monday to monday.plusWeeks(1)
            }
            BudgetPeriod.MONTHLY -> {
                val firstOfMonth = localDate.withDayOfMonth(1)
                firstOfMonth to firstOfMonth.plusMonths(1)
            }
            BudgetPeriod.ALL_TIME -> localDate to localDate.plusYears(10)
        }

        val startMillis = startDate.atStartOfDay(zoneId).toInstant().toEpochMilli()
        val endMillis = nextPeriodStartDate.atStartOfDay(zoneId).toInstant().toEpochMilli() - 1L
        return TimeWindow(startMillis = startMillis, endMillis = endMillis)
    }
}
