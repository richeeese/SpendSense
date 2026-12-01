package com.group6.spendsense.budget

import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.domain.model.BudgetAlertSeverity
import com.group6.spendsense.domain.model.BudgetStatus
import com.group6.spendsense.domain.model.ExpenseCategory
import java.time.ZoneId

/**
 * Pure Kotlin budget threshold evaluator.
 * Computes utilization percentages, remaining allowance, and WARNING / EXCEEDED alert states.
 */
object BudgetAlertEngine {

    fun evaluate(
        budget: BudgetEntity,
        spentAmount: Double,
        referenceMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): BudgetStatus {
        val window = BudgetPeriodCalculator.getWindowFor(budget.period, referenceMillis, zoneId)
        val safeSpent = spentAmount.coerceAtLeast(0.0)
        val utilizationPercent = if (budget.limitAmount > 0.0) {
            (safeSpent / budget.limitAmount) * 100.0
        } else {
            0.0
        }
        val remaining = (budget.limitAmount - safeSpent).coerceAtLeast(0.0)

        val severity = when {
            budget.limitAmount <= 0.0 -> BudgetAlertSeverity.OK
            utilizationPercent >= budget.criticalThresholdPercent -> BudgetAlertSeverity.EXCEEDED
            utilizationPercent >= budget.warningThresholdPercent -> BudgetAlertSeverity.WARNING
            else -> BudgetAlertSeverity.OK
        }

        return BudgetStatus(
            budget = budget,
            spentAmount = safeSpent,
            remainingAmount = remaining,
            utilizationPercent = utilizationPercent,
            severity = severity,
            periodStartMillis = window.startMillis,
            periodEndMillis = window.endMillis
        )
    }

    /**
     * Returns true if a budget envelope applies to an outflow of [category].
     */
    fun appliesToCategory(budget: BudgetEntity, category: ExpenseCategory): Boolean {
        return budget.isActive && (budget.category == null || budget.category == category)
    }
}
