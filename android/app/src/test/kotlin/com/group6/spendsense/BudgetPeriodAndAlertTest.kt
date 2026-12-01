package com.group6.spendsense

import com.group6.spendsense.budget.BudgetAlertEngine
import com.group6.spendsense.budget.BudgetPeriodCalculator
import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.domain.model.BudgetAlertSeverity
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.ExpenseCategory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.time.ZoneId

class BudgetPeriodAndAlertTest {

    private val utc = ZoneId.of("UTC")

    @Test
    fun evaluatesBudgetThresholdsCorrectly() {
        val foodBudget = BudgetEntity(
            id = 1L,
            name = "Weekly Food",
            category = ExpenseCategory.FOOD,
            limitAmount = 1000.0,
            period = BudgetPeriod.WEEKLY,
            warningThresholdPercent = 80.0,
            criticalThresholdPercent = 100.0
        )

        val okStatus = BudgetAlertEngine.evaluate(foodBudget, spentAmount = 500.0, zoneId = utc)
        assertEquals(BudgetAlertSeverity.OK, okStatus.severity)
        assertEquals(50.0, okStatus.utilizationPercent, 0.01)
        assertEquals(500.0, okStatus.remainingAmount, 0.01)

        val warningStatus = BudgetAlertEngine.evaluate(foodBudget, spentAmount = 850.0, zoneId = utc)
        assertEquals(BudgetAlertSeverity.WARNING, warningStatus.severity)
        assertEquals(85.0, warningStatus.utilizationPercent, 0.01)
        assertEquals(150.0, warningStatus.remainingAmount, 0.01)

        val exceededStatus = BudgetAlertEngine.evaluate(foodBudget, spentAmount = 1125.0, zoneId = utc)
        assertEquals(BudgetAlertSeverity.EXCEEDED, exceededStatus.severity)
        assertEquals(112.5, exceededStatus.utilizationPercent, 0.01)
        assertEquals(0.0, exceededStatus.remainingAmount, 0.01)
    }

    @Test
    fun overallBudgetAppliesToAllCategoriesWhileCategoryBudgetIsScoped() {
        val overallBudget = BudgetEntity(
            id = 1L,
            name = "Weekly Allowance",
            category = null,
            limitAmount = 2500.0
        )
        val foodBudget = BudgetEntity(
            id = 2L,
            name = "Food Only",
            category = ExpenseCategory.FOOD,
            limitAmount = 1000.0
        )

        assertTrue(BudgetAlertEngine.appliesToCategory(overallBudget, ExpenseCategory.FOOD))
        assertTrue(BudgetAlertEngine.appliesToCategory(overallBudget, ExpenseCategory.TRANSPORT))
        assertTrue(BudgetAlertEngine.appliesToCategory(foodBudget, ExpenseCategory.FOOD))
        assertFalse(BudgetAlertEngine.appliesToCategory(foodBudget, ExpenseCategory.TRANSPORT))
    }

    @Test
    fun calculatesDailyWeeklyAndMonthlyWindowsAccurately() {
        // 2026-11-30 is a Monday
        val mondayNoon = LocalDate.of(2026, 11, 30).atTime(12, 0).atZone(utc).toInstant().toEpochMilli()

        val daily = BudgetPeriodCalculator.getWindowFor(BudgetPeriod.DAILY, mondayNoon, utc)
        val expectedDayStart = LocalDate.of(2026, 11, 30).atStartOfDay(utc).toInstant().toEpochMilli()
        val expectedDayEnd = LocalDate.of(2026, 12, 1).atStartOfDay(utc).toInstant().toEpochMilli() - 1L
        assertEquals(expectedDayStart, daily.startMillis)
        assertEquals(expectedDayEnd, daily.endMillis)

        val weekly = BudgetPeriodCalculator.getWindowFor(BudgetPeriod.WEEKLY, mondayNoon, utc)
        val expectedWeekEnd = LocalDate.of(2026, 12, 7).atStartOfDay(utc).toInstant().toEpochMilli() - 1L
        assertEquals(expectedDayStart, weekly.startMillis)
        assertEquals(expectedWeekEnd, weekly.endMillis)

        val monthly = BudgetPeriodCalculator.getWindowFor(BudgetPeriod.MONTHLY, mondayNoon, utc)
        val expectedMonthStart = LocalDate.of(2026, 11, 1).atStartOfDay(utc).toInstant().toEpochMilli()
        val expectedMonthEnd = LocalDate.of(2026, 12, 1).atStartOfDay(utc).toInstant().toEpochMilli() - 1L
        assertEquals(expectedMonthStart, monthly.startMillis)
        assertEquals(expectedMonthEnd, monthly.endMillis)
    }
}
