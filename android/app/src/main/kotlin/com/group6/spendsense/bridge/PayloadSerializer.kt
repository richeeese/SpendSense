package com.group6.spendsense.bridge

import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.data.local.entity.WalletEntity
import com.group6.spendsense.domain.model.BackendDiagnostics
import com.group6.spendsense.domain.model.BackendEvent
import com.group6.spendsense.domain.model.BudgetStatus
import com.group6.spendsense.domain.model.CategoryTotal
import com.group6.spendsense.domain.model.DashboardSummary
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.InboxImportResult
import com.group6.spendsense.domain.model.SampleSmsTemplate
import com.group6.spendsense.domain.model.SmsIngestionResult

/**
 * Serializes Kotlin domain & Room entities into Flutter `StandardMethodCodec`-safe
 * `Map<String, Any?>` payloads (containing only primitives, Strings, Lists, Maps, and nulls).
 */
object PayloadSerializer {

    fun walletToMap(wallet: WalletEntity): Map<String, Any?> = mapOf(
        "id" to wallet.id,
        "name" to wallet.name,
        "type" to wallet.type.name,
        "providerTag" to wallet.providerTag,
        "balance" to wallet.balance,
        "currency" to wallet.currency,
        "isDefault" to wallet.isDefault,
        "createdAt" to wallet.createdAt,
        "updatedAt" to wallet.updatedAt
    )

    fun transactionToMap(tx: TransactionEntity): Map<String, Any?> = mapOf(
        "id" to tx.id,
        "walletId" to tx.walletId,
        "amount" to tx.amount,
        "currency" to tx.currency,
        "type" to tx.type.name,
        "category" to tx.category.name,
        "categoryDisplayName" to tx.category.displayName,
        "merchant" to tx.merchant,
        "note" to tx.note,
        "referenceId" to tx.referenceId,
        "source" to tx.source.name,
        "senderId" to tx.senderId,
        "rawSmsPreview" to tx.rawSmsPreview,
        "hasEncryptedRawSms" to (tx.rawSmsEncrypted != null),
        "remainingBalance" to tx.remainingBalance,
        "timestamp" to tx.timestamp,
        "needsReview" to tx.needsReview,
        "confidence" to tx.confidence,
        "processingLatencyMs" to tx.processingLatencyMs,
        "simSubscriptionId" to tx.simSubscriptionId,
        "createdAt" to tx.createdAt,
        "updatedAt" to tx.updatedAt
    )

    fun budgetToMap(budget: BudgetEntity): Map<String, Any?> = mapOf(
        "id" to budget.id,
        "name" to budget.name,
        "category" to budget.category?.name,
        "categoryDisplayName" to budget.category?.displayName,
        "limitAmount" to budget.limitAmount,
        "period" to budget.period.name,
        "warningThresholdPercent" to budget.warningThresholdPercent,
        "criticalThresholdPercent" to budget.criticalThresholdPercent,
        "isActive" to budget.isActive,
        "createdAt" to budget.createdAt,
        "updatedAt" to budget.updatedAt
    )

    fun budgetStatusToMap(status: BudgetStatus): Map<String, Any?> = mapOf(
        "budget" to budgetToMap(status.budget),
        "spentAmount" to status.spentAmount,
        "remainingAmount" to status.remainingAmount,
        "utilizationPercent" to status.utilizationPercent,
        "severity" to status.severity.name,
        "periodStartMillis" to status.periodStartMillis,
        "periodEndMillis" to status.periodEndMillis
    )

    fun categoryTotalToMap(total: CategoryTotal): Map<String, Any?> = mapOf(
        "category" to total.category.name,
        "categoryDisplayName" to total.category.displayName,
        "totalAmount" to total.totalAmount,
        "transactionCount" to total.transactionCount,
        "percentageOfOutflow" to total.percentageOfOutflow
    )

    fun dashboardSummaryToMap(summary: DashboardSummary): Map<String, Any?> = mapOf(
        "totalBalance" to summary.totalBalance,
        "periodInflow" to summary.periodInflow,
        "periodOutflow" to summary.periodOutflow,
        "netCashFlow" to summary.netCashFlow,
        "periodStartMillis" to summary.periodStartMillis,
        "periodEndMillis" to summary.periodEndMillis,
        "totalTransactionCount" to summary.totalTransactionCount,
        "pendingReviewCount" to summary.pendingReviewCount,
        "wallets" to summary.wallets.map { walletToMap(it) },
        "categoryBreakdown" to summary.categoryBreakdown.map { categoryTotalToMap(it) },
        "budgetStatuses" to summary.budgetStatuses.map { budgetStatusToMap(it) }
    )

    fun smsIngestionResultToMap(result: SmsIngestionResult): Map<String, Any?> = mapOf(
        "accepted" to result.accepted,
        "ignoredReason" to result.ignoredReason,
        "isDuplicate" to result.isDuplicate,
        "transaction" to result.transaction?.let { transactionToMap(it) },
        "triggeredAlerts" to result.triggeredAlerts.map { budgetStatusToMap(it) },
        "totalLatencyMs" to result.totalLatencyMs,
        "parsingLatencyMs" to result.parsingLatencyMs,
        "classificationLatencyMs" to result.classificationLatencyMs
    )

    fun inboxImportResultToMap(result: InboxImportResult): Map<String, Any?> = mapOf(
        "scannedCount" to result.scannedCount,
        "importedCount" to result.importedCount,
        "duplicateCount" to result.duplicateCount,
        "ignoredCount" to result.ignoredCount,
        "durationMs" to result.durationMs,
        "lookbackDays" to result.lookbackDays
    )

    fun sampleSmsTemplateToMap(template: SampleSmsTemplate): Map<String, Any?> = mapOf(
        "id" to template.id,
        "label" to template.label,
        "provider" to template.provider,
        "sender" to template.sender,
        "body" to template.body,
        "expectedType" to template.expectedType.name,
        "expectedCategory" to template.expectedCategory.name
    )

    fun diagnosticsToMap(diag: BackendDiagnostics): Map<String, Any?> = mapOf(
        "encryptionActive" to diag.encryptionActive,
        "encryptionCipher" to diag.encryptionCipher,
        "keyStoreHardwareBacked" to diag.keyStoreHardwareBacked,
        "zeroNetworkPermissionEnforced" to diag.zeroNetworkPermissionEnforced,
        "classifierBackend" to diag.classifierBackend,
        "totalTransactions" to diag.totalTransactions,
        "totalWallets" to diag.totalWallets,
        "activeBudgets" to diag.activeBudgets,
        "lastIngestionLatencyMs" to diag.lastIngestionLatencyMs,
        "averageIngestionLatencyMs" to diag.averageIngestionLatencyMs,
        "ingestionSampleCount" to diag.ingestionSampleCount
    )

    fun categoryMetadataList(): List<Map<String, Any?>> = ExpenseCategory.entries.map { cat ->
        mapOf(
            "code" to cat.name,
            "displayName" to cat.displayName
        )
    }

    fun eventToMap(event: BackendEvent): Map<String, Any?> {
        val payload: Map<String, Any?> = when (event) {
            is BackendEvent.TransactionIngested -> mapOf(
                "transaction" to transactionToMap(event.transaction),
                "wallet" to event.wallet?.let { walletToMap(it) },
                "totalLatencyMs" to event.totalLatencyMs
            )
            is BackendEvent.TransactionUpdated -> mapOf(
                "transaction" to transactionToMap(event.transaction)
            )
            is BackendEvent.TransactionDeleted -> mapOf(
                "transactionId" to event.transactionId,
                "walletId" to event.walletId
            )
            is BackendEvent.WalletUpdated -> mapOf(
                "wallet" to walletToMap(event.wallet)
            )
            is BackendEvent.WalletDeleted -> mapOf(
                "walletId" to event.walletId
            )
            is BackendEvent.BudgetAlertTriggered -> mapOf(
                "budgetStatus" to budgetStatusToMap(event.budgetStatus),
                "triggeringTransactionId" to event.triggeringTransactionId
            )
            is BackendEvent.SmsIgnored -> mapOf(
                "senderId" to event.senderId,
                "reason" to event.reason,
                "isDuplicate" to event.isDuplicate
            )
            is BackendEvent.DataCleared -> mapOf(
                "reseededWallets" to event.reseededWallets
            )
            is BackendEvent.InboxImportCompleted -> inboxImportResultToMap(event.result)
        }

        return mapOf(
            "eventType" to event.eventType,
            "timestamp" to event.timestamp,
            "payload" to payload
        )
    }
}
