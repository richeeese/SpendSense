package com.group6.spendsense.domain.model

import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.data.local.entity.WalletEntity

/**
 * Structured output from the on-device Extraction & Intelligence Engine.
 */
data class ParsedSmsTransaction(
    val senderId: String,
    val normalizedProvider: String,
    val amount: Double,
    val currency: String = "PHP",
    val type: TransactionType,
    val merchant: String,
    val referenceId: String?,
    val remainingBalance: Double?,
    val category: ExpenseCategory,
    val confidence: Double,
    val needsReview: Boolean,
    val missingFields: List<String> = emptyList(),
    val parsingDurationMs: Double = 0.0,
    val classificationDurationMs: Double = 0.0,
    val rawMessage: String,
    val timestamp: Long,
    val simSubscriptionId: Int = -1
)

/**
 * Result of running an SMS (live or simulated) through the ingestion pipeline.
 */
data class SmsIngestionResult(
    val accepted: Boolean,
    val ignoredReason: String? = null,
    val isDuplicate: Boolean = false,
    val transaction: TransactionEntity? = null,
    val triggeredAlerts: List<BudgetStatus> = emptyList(),
    val totalLatencyMs: Double = 0.0,
    val parsingLatencyMs: Double = 0.0,
    val classificationLatencyMs: Double = 0.0
)

/**
 * Summary of a user-initiated local historical SMS inbox scan.
 */
data class InboxImportResult(
    val scannedCount: Int,
    val importedCount: Int,
    val duplicateCount: Int,
    val ignoredCount: Int,
    val durationMs: Double,
    val lookbackDays: Int
)

/**
 * Live evaluated state of a budget envelope for its current Daily/Weekly/Monthly period.
 */
data class BudgetStatus(
    val budget: BudgetEntity,
    val spentAmount: Double,
    val remainingAmount: Double,
    val utilizationPercent: Double,
    val severity: BudgetAlertSeverity,
    val periodStartMillis: Long,
    val periodEndMillis: Long
)

data class CategoryTotal(
    val category: ExpenseCategory,
    val totalAmount: Double,
    val transactionCount: Int,
    val percentageOfOutflow: Double
)

data class DashboardSummary(
    val totalBalance: Double,
    val periodInflow: Double,
    val periodOutflow: Double,
    val netCashFlow: Double,
    val periodStartMillis: Long,
    val periodEndMillis: Long,
    val totalTransactionCount: Int,
    val pendingReviewCount: Int,
    val wallets: List<WalletEntity>,
    val categoryBreakdown: List<CategoryTotal>,
    val budgetStatuses: List<BudgetStatus>
)

data class SampleSmsTemplate(
    val id: String,
    val label: String,
    val provider: String,
    val sender: String,
    val body: String,
    val expectedType: TransactionType,
    val expectedCategory: ExpenseCategory
)

data class BackendDiagnostics(
    val encryptionActive: Boolean,
    val encryptionCipher: String,
    val keyStoreHardwareBacked: Boolean,
    val zeroNetworkPermissionEnforced: Boolean,
    val classifierBackend: String,
    val totalTransactions: Int,
    val totalWallets: Int,
    val activeBudgets: Int,
    val lastIngestionLatencyMs: Double,
    val averageIngestionLatencyMs: Double,
    val ingestionSampleCount: Int
)

/**
 * Typed reactive events streamed from Kotlin core to Flutter over EventChannel.
 */
sealed class BackendEvent(val eventType: String, val timestamp: Long = System.currentTimeMillis()) {
    data class TransactionIngested(
        val transaction: TransactionEntity,
        val wallet: WalletEntity?,
        val totalLatencyMs: Double
    ) : BackendEvent("TRANSACTION_INGESTED")

    data class TransactionUpdated(
        val transaction: TransactionEntity
    ) : BackendEvent("TRANSACTION_UPDATED")

    data class TransactionDeleted(
        val transactionId: Long,
        val walletId: Long
    ) : BackendEvent("TRANSACTION_DELETED")

    data class WalletUpdated(
        val wallet: WalletEntity
    ) : BackendEvent("WALLET_UPDATED")

    data class WalletDeleted(
        val walletId: Long
    ) : BackendEvent("WALLET_DELETED")

    data class BudgetAlertTriggered(
        val budgetStatus: BudgetStatus,
        val triggeringTransactionId: Long?
    ) : BackendEvent("BUDGET_ALERT")

    data class SmsIgnored(
        val senderId: String,
        val reason: String,
        val isDuplicate: Boolean = false
    ) : BackendEvent("SMS_IGNORED")

    data class DataCleared(
        val reseededWallets: Boolean
    ) : BackendEvent("DATA_CLEARED")

    data class InboxImportCompleted(
        val result: InboxImportResult
    ) : BackendEvent("INBOX_IMPORT_COMPLETED")
}
