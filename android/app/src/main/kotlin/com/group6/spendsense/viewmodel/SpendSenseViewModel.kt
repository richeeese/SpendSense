package com.group6.spendsense.viewmodel

import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.data.local.entity.WalletEntity
import com.group6.spendsense.data.repository.SpendSenseRepository
import com.group6.spendsense.domain.model.BackendDiagnostics
import com.group6.spendsense.domain.model.BackendEvent
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.BudgetStatus
import com.group6.spendsense.domain.model.DashboardSummary
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.InboxImportResult
import com.group6.spendsense.domain.model.SampleSmsTemplate
import com.group6.spendsense.domain.model.SmsIngestionResult
import com.group6.spendsense.domain.model.TransactionSource
import com.group6.spendsense.domain.model.TransactionType
import com.group6.spendsense.domain.model.WalletType
import com.group6.spendsense.telephony.SampleSmsBank
import com.group6.spendsense.telephony.SmsInboxScanner
import com.group6.spendsense.telephony.SmsIngestionPipeline
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/**
 * Native Kotlin MVVM Core ViewModel / StateHolder.
 *
 * Exposes reactive [StateFlow] streams for wallets, transactions, and budgets alongside
 * the real-time [events] [SharedFlow] bridged to Flutter's `EventChannel`.
 */
class SpendSenseViewModel(
    private val repository: SpendSenseRepository,
    private val smsPipeline: SmsIngestionPipeline,
    private val smsInboxScanner: SmsInboxScanner
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    val wallets: StateFlow<List<WalletEntity>> = repository.walletsFlow.stateIn(
        scope = scope,
        started = SharingStarted.Eagerly,
        initialValue = emptyList()
    )

    val transactions: StateFlow<List<TransactionEntity>> = repository.transactionsFlow.stateIn(
        scope = scope,
        started = SharingStarted.Eagerly,
        initialValue = emptyList()
    )

    val budgets: StateFlow<List<BudgetEntity>> = repository.budgetsFlow.stateIn(
        scope = scope,
        started = SharingStarted.Eagerly,
        initialValue = emptyList()
    )

    val events: SharedFlow<BackendEvent> = repository.events

    init {
        scope.launch {
            repository.ensureDefaultWalletsSeeded()
        }
    }

    // -------------------------------------------------------------------------
    // Dashboard & Diagnostics
    // -------------------------------------------------------------------------

    suspend fun getDashboardSummary(period: BudgetPeriod = BudgetPeriod.WEEKLY): DashboardSummary =
        repository.getDashboardSummary(period)

    suspend fun getDiagnostics(): BackendDiagnostics = repository.getDiagnostics()

    // -------------------------------------------------------------------------
    // Wallets
    // -------------------------------------------------------------------------

    suspend fun getWallets(): List<WalletEntity> = repository.getWallets()

    suspend fun createWallet(
        name: String,
        type: WalletType,
        initialBalance: Double,
        providerTag: String?
    ): WalletEntity = repository.createWallet(name, type, initialBalance, providerTag)

    suspend fun updateWalletBalance(walletId: Long, newBalance: Double): WalletEntity =
        repository.updateWalletBalance(walletId, newBalance)

    suspend fun updateWallet(
        walletId: Long,
        name: String?,
        type: WalletType?,
        balance: Double?
    ): WalletEntity = repository.updateWallet(walletId, name, type, balance)

    suspend fun deleteWallet(walletId: Long): Boolean = repository.deleteWallet(walletId)

    // -------------------------------------------------------------------------
    // Transactions
    // -------------------------------------------------------------------------

    suspend fun getTransactions(
        walletId: Long? = null,
        type: TransactionType? = null,
        category: ExpenseCategory? = null,
        startMillis: Long? = null,
        endMillis: Long? = null,
        needsReview: Boolean? = null,
        searchQuery: String? = null,
        limit: Int = 100,
        offset: Int = 0
    ): List<TransactionEntity> = repository.getTransactions(
        walletId = walletId,
        type = type,
        category = category,
        startMillis = startMillis,
        endMillis = endMillis,
        needsReview = needsReview,
        searchQuery = searchQuery,
        limit = limit,
        offset = offset
    )

    suspend fun addManualTransaction(
        walletId: Long,
        amount: Double,
        type: TransactionType,
        category: ExpenseCategory,
        merchant: String,
        note: String?,
        timestamp: Long
    ): Pair<TransactionEntity, List<BudgetStatus>> = repository.addManualTransaction(
        walletId = walletId,
        amount = amount,
        type = type,
        category = category,
        merchant = merchant,
        note = note,
        timestamp = timestamp
    )

    suspend fun updateTransaction(
        transactionId: Long,
        walletId: Long? = null,
        amount: Double? = null,
        type: TransactionType? = null,
        category: ExpenseCategory? = null,
        merchant: String? = null,
        note: String? = null,
        timestamp: Long? = null,
        needsReview: Boolean? = null
    ): TransactionEntity = repository.updateTransaction(
        transactionId = transactionId,
        walletId = walletId,
        amount = amount,
        type = type,
        category = category,
        merchant = merchant,
        note = note,
        timestamp = timestamp,
        needsReview = needsReview
    )

    suspend fun deleteTransaction(transactionId: Long): Boolean =
        repository.deleteTransaction(transactionId)

    suspend fun decryptRawSms(transactionId: Long): String? =
        repository.decryptRawSmsForTransaction(transactionId)

    // -------------------------------------------------------------------------
    // Budgets
    // -------------------------------------------------------------------------

    suspend fun getBudgetStatuses(): List<BudgetStatus> = repository.getBudgetStatuses()

    suspend fun upsertBudget(
        id: Long?,
        name: String,
        category: ExpenseCategory?,
        limitAmount: Double,
        period: BudgetPeriod,
        warningThresholdPercent: Double,
        criticalThresholdPercent: Double,
        isActive: Boolean
    ): BudgetStatus = repository.upsertBudget(
        id = id,
        name = name,
        category = category,
        limitAmount = limitAmount,
        period = period,
        warningThresholdPercent = warningThresholdPercent,
        criticalThresholdPercent = criticalThresholdPercent,
        isActive = isActive
    )

    suspend fun deleteBudget(budgetId: Long): Boolean = repository.deleteBudget(budgetId)

    // -------------------------------------------------------------------------
    // SMS Testing Drawer / Simulation & Benchmark Tools
    // -------------------------------------------------------------------------

    fun getSampleSmsTemplates(): List<SampleSmsTemplate> = SampleSmsBank.getTemplates()

    suspend fun simulateSms(
        sender: String,
        body: String,
        timestamp: Long = System.currentTimeMillis()
    ): SmsIngestionResult = smsPipeline.processIncomingSms(
        senderId = sender,
        messageBody = body,
        timestamp = timestamp,
        source = TransactionSource.SMS_SIMULATED,
        receivedAtNanos = System.nanoTime()
    )

    suspend fun importInboxSms(
        lookbackDays: Int = SmsInboxScanner.DEFAULT_LOOKBACK_DAYS,
        maxMessages: Int = SmsInboxScanner.DEFAULT_MAX_MESSAGES
    ): InboxImportResult = smsInboxScanner.scanAndImport(
        lookbackDays = lookbackDays,
        maxMessages = maxMessages
    )

    suspend fun seedBenchmarkData(count: Int = 500): Int = repository.seedBenchmarkData(count)

    suspend fun clearFakeTransactions(): Int = repository.clearFakeTransactions()

    suspend fun clearAllData(reseedDefaults: Boolean = true) =
        repository.clearAllData(reseedDefaults)
}
