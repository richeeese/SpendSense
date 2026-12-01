package com.group6.spendsense.data.local.entity

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.ExpenseCategory

/**
 * Budget envelope entity.
 * When [category] is null, the budget tracks overall student outflow across all categories.
 */
@Entity(
    tableName = "budgets",
    indices = [
        Index(value = ["category"]),
        Index(value = ["isActive"])
    ]
)
data class BudgetEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,
    val name: String,
    val category: ExpenseCategory? = null,
    val limitAmount: Double,
    val period: BudgetPeriod = BudgetPeriod.WEEKLY,
    val warningThresholdPercent: Double = 80.0,
    val criticalThresholdPercent: Double = 100.0,
    val isActive: Boolean = true,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)
