package com.group6.spendsense

import com.group6.spendsense.domain.classifier.HeuristicExpenseClassifier
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Verifies Requirement R3: On-device real-time expense categorization accuracy and < 500 ms latency SLA.
 */
class ExpenseClassifierTest {

    private val classifier = HeuristicExpenseClassifier()

    @Test
    fun classifiesStudentCategoriesAccurately() {
        val cases = listOf(
            Triple("JOLLIBEE ALANGILAN", "Paid PHP 185 to JOLLIBEE", TransactionType.OUTFLOW) to ExpenseCategory.FOOD,
            Triple("ANGKAS", "Spent PHP 88 at ANGKAS", TransactionType.OUTFLOW) to ExpenseCategory.TRANSPORT,
            Triple("NATIONAL BOOK STORE", "Charged PHP 345 at NATIONAL BOOK STORE", TransactionType.OUTFLOW) to ExpenseCategory.EDUCATION,
            Triple("PLDT HOME", "Bills payment of PHP 899 to PLDT HOME", TransactionType.OUTFLOW) to ExpenseCategory.BILLS_UTILITIES,
            Triple("Prepaid Load (09171234567)", "Bought Load worth PHP 99", TransactionType.OUTFLOW) to ExpenseCategory.BILLS_UTILITIES,
            Triple("UNIQLO SM CITY", "Purchase of PHP 620 at UNIQLO", TransactionType.OUTFLOW) to ExpenseCategory.SHOPPING,
            Triple("SM CINEMA BATANGAS", "Charged PHP 380 at SM CINEMA", TransactionType.OUTFLOW) to ExpenseCategory.ENTERTAINMENT,
            Triple("MERCURY DRUG", "Transfer to MERCURY DRUG", TransactionType.OUTFLOW) to ExpenseCategory.HEALTH,
            Triple("MOM ALLOWANCE", "Received PHP 2000 from MOM ALLOWANCE", TransactionType.INFLOW) to ExpenseCategory.ALLOWANCE_INCOME,
            Triple("7-Eleven", "Cashed in PHP 1500 via 7-Eleven", TransactionType.INFLOW) to ExpenseCategory.TRANSFER,
            Triple("ATM BATSTATEU ALANGILAN", "Withdrawal of PHP 1000 at ATM", TransactionType.OUTFLOW) to ExpenseCategory.TRANSFER
        )

        for ((input, expectedCategory) in cases) {
            val result = classifier.classify(input.first, input.second, input.third)
            assertEquals("Failed for merchant=${input.first}", expectedCategory, result.category)
            assertTrue(
                "Classification exceeded 500 ms SLA (${result.durationMs} ms)",
                result.durationMs < 500.0
            )
        }
    }
}
