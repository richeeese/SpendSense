package com.group6.spendsense.domain.classifier

import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType

data class ClassificationResult(
    val category: ExpenseCategory,
    val confidence: Double,
    val durationMs: Double,
    val engineName: String
)

/**
 * Contract for on-device offline expense categorization (Requirement R3: < 500 ms on local CPU).
 */
interface ExpenseClassifier {
    val engineName: String

    fun classify(
        merchant: String,
        rawMessage: String,
        type: TransactionType
    ): ClassificationResult
}
