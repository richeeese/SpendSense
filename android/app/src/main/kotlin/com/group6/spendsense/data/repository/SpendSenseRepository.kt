package com.group6.spendsense.data.repository

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import androidx.room.withTransaction
import com.group6.spendsense.budget.BudgetAlertEngine
import com.group6.spendsense.budget.BudgetNotificationHelper
import com.group6.spendsense.budget.BudgetPeriodCalculator
import com.group6.spendsense.data.local.SpendSenseDatabase
import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.data.local.entity.WalletEntity
import com.group6.spendsense.domain.model.BackendDiagnostics
import com.group6.spendsense.domain.model.BackendEvent
import com.group6.spendsense.domain.model.BudgetAlertSeverity
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.BudgetStatus
import com.group6.spendsense.domain.model.CategoryTotal
import com.group6.spendsense.domain.model.DashboardSummary
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.InboxImportResult
import com.group6.spendsense.domain.model.ParsedSmsTransaction
import com.group6.spendsense.domain.model.SmsIngestionResult
import com.group6.spendsense.domain.model.TransactionSource
import com.group6.spendsense.domain.model.TransactionType
import com.group6.spendsense.domain.model.WalletType
import com.group6.spendsense.security.KeyStoreManager
import com.group6.spendsense.telephony.SmsSenderRegistry
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.random.Random

/**
 * Repository Layer (Encryption Bridge) coordinating:
 * - Atomic Room + SQLCipher persistence
 * - Hardware-backed AES-256-GCM encryption of raw SMS payloads
 * - Multi-wallet balance synchronization
 * - Real-time budget envelope evaluation & local OS notification dispatch
 * - Reactive [SharedFlow] event broadcasting for MVVM ViewModel & Flutter EventChannel
 */
class SpendSenseRepository(
    private val appContext: Context,
    private val database: SpendSenseDatabase,
    private val keyStoreManager: KeyStoreManager,
    private val notificationHelper: BudgetNotificationHelper,
    private val classifierBackendNameProvider: () -> String
) {
    private val walletDao = database.walletDao()
    private val transactionDao = database.transactionDao()
    private val budgetDao = database.budgetDao()

    private val seedMutex = Mutex()
    private val smsIngestionMutex = Mutex()
    private val latencySamplesMs = CopyOnWriteArrayList<Double>()

    private val _events = MutableSharedFlow<BackendEvent>(
        replay = 0,
        extraBufferCapacity = 64
    )
    val events: SharedFlow<BackendEvent> = _events.asSharedFlow()

    val walletsFlow: Flow<List<WalletEntity>> = walletDao.observeAllWallets()
    val transactionsFlow: Flow<List<TransactionEntity>> = transactionDao.observeAllTransactions()
    val budgetsFlow: Flow<List<BudgetEntity>> = budgetDao.observeAllBudgets()

    /**
     * Ensures default student wallets (Cash, GCash, Maya, GrabPay, Bank) exist on first launch.
     */
    suspend fun ensureDefaultWalletsSeeded() {
        seedMutex.withLock {
            if (walletDao.getCount() == 0) {
                walletDao.insertAll(SpendSenseDatabase.defaultStudentWallets())
            }
        }
    }

    // -------------------------------------------------------------------------
    // Wallet Operations
    // -------------------------------------------------------------------------

    suspend fun getWallets(): List<WalletEntity> {
        ensureDefaultWalletsSeeded()
        return walletDao.getAllWallets()
    }

    suspend fun createWallet(
        name: String,
        type: WalletType,
        initialBalance: Double = 0.0,
        providerTag: String? = null
    ): WalletEntity {
        ensureDefaultWalletsSeeded()
        requireFinite(initialBalance, "Initial balance")
        val now = System.currentTimeMillis()
        val cleanName = name.trim()
        require(cleanName.isNotEmpty()) { "Wallet name cannot be empty" }

        val tag = (providerTag?.trim()?.takeIf { it.isNotEmpty() } ?: cleanName)
            .uppercase()
            .replace(Regex("[^A-Z0-9_]"), "")

        val entity = WalletEntity(
            name = cleanName,
            type = type,
            providerTag = tag,
            balance = initialBalance,
            isDefault = false,
            createdAt = now,
            updatedAt = now
        )
        val id = walletDao.insert(entity)
        val saved = entity.copy(id = id)
        _events.tryEmit(BackendEvent.WalletUpdated(saved))
        return saved
    }

    suspend fun updateWalletBalance(walletId: Long, newBalance: Double): WalletEntity {
        ensureDefaultWalletsSeeded()
        requireFinite(newBalance, "Wallet balance")
        val existing = walletDao.getById(walletId)
            ?: throw IllegalArgumentException("Wallet not found: $walletId")
        val now = System.currentTimeMillis()
        walletDao.setBalance(walletId, newBalance, now)
        val updated = existing.copy(balance = newBalance, updatedAt = now)
        _events.tryEmit(BackendEvent.WalletUpdated(updated))
        return updated
    }

    suspend fun updateWallet(
        walletId: Long,
        name: String? = null,
        type: WalletType? = null,
        balance: Double? = null
    ): WalletEntity {
        ensureDefaultWalletsSeeded()
        if (balance != null) {
            requireFinite(balance, "Wallet balance")
        }
        val existing = walletDao.getById(walletId)
            ?: throw IllegalArgumentException("Wallet not found: $walletId")
        val updated = existing.copy(
            name = name?.trim()?.takeIf { it.isNotEmpty() } ?: existing.name,
            type = type ?: existing.type,
            balance = balance ?: existing.balance,
            updatedAt = System.currentTimeMillis()
        )
        walletDao.update(updated)
        _events.tryEmit(BackendEvent.WalletUpdated(updated))
        return updated
    }

    suspend fun deleteWallet(walletId: Long): Boolean {
        val existing = walletDao.getById(walletId) ?: return false
        require(!existing.isDefault) { "Default wallets cannot be deleted" }
        walletDao.deleteById(walletId)
        _events.tryEmit(BackendEvent.WalletDeleted(walletId))
        return true
    }

    // -------------------------------------------------------------------------
    // Transaction Operations (Manual + Automated SMS Ingestion)
    // -------------------------------------------------------------------------

    suspend fun persistParsedSmsTransaction(
        parsed: ParsedSmsTransaction,
        source: TransactionSource,
        pipelineStartNanos: Long,
        suppressAlerts: Boolean = false,
        suppressEvents: Boolean = false
    ): SmsIngestionResult {
        ensureDefaultWalletsSeeded()
        requireFinite(parsed.amount, "Parsed SMS amount")
        require(parsed.amount > 0.0) { "Parsed SMS amount must be positive" }

        // Defense-in-depth: encrypt raw SMS string with hardware-backed KeyStore AES-256-GCM
        // in addition to full-database SQLCipher encryption.
        val preview = parsed.rawMessage
            .replace(Regex("\\s+"), " ")
            .trim()
            .take(120)

        var duplicateTx: TransactionEntity? = null
        var savedTransaction: TransactionEntity? = null
        var updatedWallet: WalletEntity? = null

        // Serialize SMS deduplication + insertion so concurrent live broadcasts and inbox
        // scans can never race and double-insert the same SMS receipt.
        smsIngestionMutex.withLock {
            val existingDuplicate = findDuplicateTransaction(parsed)
            if (existingDuplicate != null) {
                duplicateTx = existingDuplicate
            } else {
                val encryptedRawSms = runCatching {
                    keyStoreManager.encryptText(parsed.rawMessage)
                }.getOrNull()

                val now = System.currentTimeMillis()
                val delta = signedAmount(parsed.amount, parsed.type)

                database.withTransaction {
                    // Re-check inside the SQLite transaction for strict atomicity
                    val txDuplicate = findDuplicateTransaction(parsed)
                    if (txDuplicate != null) {
                        duplicateTx = txDuplicate
                        return@withTransaction
                    }

                    // Resolve target wallet (exact provider match -> wallet tag -> Bank fallback)
                    val targetWallet = resolveWalletForProvider(parsed.normalizedProvider)
                    val preliminaryLatencyMs = (System.nanoTime() - pipelineStartNanos) / 1_000_000.0
                    val entity = TransactionEntity(
                        walletId = targetWallet.id,
                        amount = parsed.amount,
                        currency = parsed.currency,
                        type = parsed.type,
                        category = parsed.category,
                        merchant = parsed.merchant,
                        note = if (parsed.needsReview) "Flagged for quick review" else null,
                        referenceId = parsed.referenceId,
                        source = source,
                        senderId = parsed.senderId,
                        rawSmsEncrypted = encryptedRawSms,
                        rawSmsPreview = preview,
                        remainingBalance = parsed.remainingBalance,
                        timestamp = parsed.timestamp,
                        needsReview = parsed.needsReview,
                        confidence = parsed.confidence,
                        processingLatencyMs = preliminaryLatencyMs,
                        simSubscriptionId = parsed.simSubscriptionId,
                        createdAt = now,
                        updatedAt = now
                    )

                    val insertedId = transactionDao.insert(entity)

                    // Only reconcile wallet balance directly from remainingBalance on live SMS_AUTO
                    // when the SMS is at least as recent as the wallet's last update. Simulated and
                    // historical inbox imports always apply +/- deltas so they never corrupt real
                    // balances and reverse cleanly on Clear Fake Data.
                    val shouldReconcileBalance = source == TransactionSource.SMS_AUTO &&
                        parsed.remainingBalance != null &&
                        parsed.remainingBalance.isFinite() &&
                        targetWallet.providerTag.equals(parsed.normalizedProvider, ignoreCase = true) &&
                        parsed.timestamp >= targetWallet.updatedAt

                    if (shouldReconcileBalance) {
                        walletDao.setBalance(targetWallet.id, parsed.remainingBalance!!, now)
                    } else {
                        walletDao.adjustBalance(targetWallet.id, delta, now)
                    }

                    val finalLatencyMs = (System.nanoTime() - pipelineStartNanos) / 1_000_000.0
                    val persisted = entity.copy(id = insertedId, processingLatencyMs = finalLatencyMs)
                    transactionDao.update(persisted)

                    updatedWallet = walletDao.getById(targetWallet.id)
                    savedTransaction = persisted
                }
            }
        }

        val dup = duplicateTx
        if (dup != null) {
            val totalLatencyMs = (System.nanoTime() - pipelineStartNanos) / 1_000_000.0
            if (!suppressEvents) {
                _events.tryEmit(
                    BackendEvent.SmsIgnored(
                        senderId = parsed.senderId,
                        reason = "Duplicate SMS transaction (Ref: ${parsed.referenceId ?: "time-window"})",
                        isDuplicate = true
                    )
                )
            }
            return SmsIngestionResult(
                accepted = false,
                ignoredReason = "Duplicate transaction already recorded",
                isDuplicate = true,
                transaction = dup,
                totalLatencyMs = totalLatencyMs,
                parsingLatencyMs = parsed.parsingDurationMs,
                classificationLatencyMs = parsed.classificationDurationMs
            )
        }

        val finalTx = savedTransaction!!
        val finalLatencyMs = finalTx.processingLatencyMs
        recordLatencySample(finalLatencyMs)

        // Broadcast real-time events to MVVM ViewModel & Flutter EventChannel
        if (!suppressEvents) {
            _events.tryEmit(
                BackendEvent.TransactionIngested(
                    transaction = finalTx,
                    wallet = updatedWallet,
                    totalLatencyMs = finalLatencyMs
                )
            )
            updatedWallet?.let { _events.tryEmit(BackendEvent.WalletUpdated(it)) }
        }

        // Evaluate budgets and fire offline OS notifications if thresholds crossed
        val triggeredAlerts = if (!suppressAlerts && finalTx.type == TransactionType.OUTFLOW) {
            evaluateAndNotifyBudgets(
                category = finalTx.category,
                triggeringTransactionId = finalTx.id,
                referenceMillis = finalTx.timestamp
            )
        } else {
            emptyList()
        }

        return SmsIngestionResult(
            accepted = true,
            transaction = finalTx,
            triggeredAlerts = triggeredAlerts,
            totalLatencyMs = finalLatencyMs,
            parsingLatencyMs = parsed.parsingDurationMs,
            classificationLatencyMs = parsed.classificationDurationMs
        )
    }

    private suspend fun findDuplicateTransaction(parsed: ParsedSmsTransaction): TransactionEntity? {
        return if (!parsed.referenceId.isNullOrBlank()) {
            transactionDao.findDuplicateByReference(parsed.referenceId, parsed.amount)
        } else {
            transactionDao.findRecentDuplicate(
                senderId = parsed.senderId,
                amount = parsed.amount,
                timestamp = parsed.timestamp
            )
        }
    }

    suspend fun addManualTransaction(
        walletId: Long,
        amount: Double,
        type: TransactionType,
        category: ExpenseCategory,
        merchant: String,
        note: String? = null,
        timestamp: Long = System.currentTimeMillis()
    ): Pair<TransactionEntity, List<BudgetStatus>> {
        ensureDefaultWalletsSeeded()
        requireFinite(amount, "Transaction amount")
        require(amount > 0.0) { "Transaction amount must be positive" }

        val now = System.currentTimeMillis()
        val delta = signedAmount(amount, type)
        var savedTx: TransactionEntity? = null
        var updatedWallet: WalletEntity? = null

        database.withTransaction {
            val wallet = walletDao.getById(walletId)
                ?: throw IllegalArgumentException("Wallet not found: $walletId")

            if (type == TransactionType.OUTFLOW) {
                ensureSufficientBalance(
                    walletName = wallet.name,
                    availableBalance = wallet.balance,
                    requiredAmount = amount
                )
            }

            val entity = TransactionEntity(
                walletId = wallet.id,
                amount = amount,
                currency = wallet.currency,
                type = type,
                category = category,
                merchant = merchant.trim().ifEmpty {
                    if (type == TransactionType.INFLOW) "Cash Inflow" else "Manual Expense"
                },
                note = note?.trim()?.takeIf { it.isNotEmpty() },
                source = TransactionSource.MANUAL,
                timestamp = timestamp,
                needsReview = false,
                confidence = 1.0,
                createdAt = now,
                updatedAt = now
            )
            val id = transactionDao.insert(entity)
            walletDao.adjustBalance(wallet.id, delta, now)
            updatedWallet = walletDao.getById(wallet.id)
            savedTx = entity.copy(id = id)
        }

        val tx = savedTx!!
        _events.tryEmit(
            BackendEvent.TransactionIngested(
                transaction = tx,
                wallet = updatedWallet,
                totalLatencyMs = 0.0
            )
        )
        updatedWallet?.let { _events.tryEmit(BackendEvent.WalletUpdated(it)) }

        val alerts = if (tx.type == TransactionType.OUTFLOW) {
            evaluateAndNotifyBudgets(tx.category, tx.id, tx.timestamp)
        } else {
            emptyList()
        }

        return tx to alerts
    }

    /**
     * Updates an existing transaction (supports manual review correction & recategorization)
     * while atomically reconciling affected wallet balance(s).
     */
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
    ): TransactionEntity {
        val existing = transactionDao.getById(transactionId)
            ?: throw IllegalArgumentException("Transaction not found: $transactionId")

        val newWalletId = walletId ?: existing.walletId
        val newAmount = amount ?: existing.amount
        val newType = type ?: existing.type
        requireFinite(newAmount, "Transaction amount")
        require(newAmount > 0.0) { "Transaction amount must be positive" }
        if (newWalletId != existing.walletId) {
            walletDao.getById(newWalletId)
                ?: throw IllegalArgumentException("Wallet not found: $newWalletId")
        }

        val now = System.currentTimeMillis()
        val updated = existing.copy(
            walletId = newWalletId,
            amount = newAmount,
            type = newType,
            category = category ?: existing.category,
            merchant = merchant?.trim()?.takeIf { it.isNotEmpty() } ?: existing.merchant,
            note = note ?: existing.note,
            timestamp = timestamp ?: existing.timestamp,
            needsReview = needsReview ?: false, // Editing resolves review flag by default
            updatedAt = now
        )

        val touchedWalletIds = mutableSetOf<Long>()
        database.withTransaction {
            val oldDelta = signedAmount(existing.amount, existing.type)
            val newDelta = signedAmount(updated.amount, updated.type)

            if (existing.source == TransactionSource.MANUAL && updated.type == TransactionType.OUTFLOW) {
                val targetWallet = walletDao.getById(updated.walletId)
                    ?: throw IllegalArgumentException("Wallet not found: ${updated.walletId}")
                val effectiveAvailable = if (existing.walletId == updated.walletId) {
                    targetWallet.balance - oldDelta
                } else {
                    targetWallet.balance
                }
                ensureSufficientBalance(
                    walletName = targetWallet.name,
                    availableBalance = effectiveAvailable,
                    requiredAmount = updated.amount
                )
            }

            if (existing.walletId == updated.walletId) {
                val diff = newDelta - oldDelta
                if (diff != 0.0) {
                    walletDao.adjustBalance(updated.walletId, diff, now)
                    touchedWalletIds.add(updated.walletId)
                }
            } else {
                // Reverse from old wallet, apply to new wallet
                walletDao.adjustBalance(existing.walletId, -oldDelta, now)
                walletDao.adjustBalance(updated.walletId, newDelta, now)
                touchedWalletIds.add(existing.walletId)
                touchedWalletIds.add(updated.walletId)
            }
            transactionDao.update(updated)
        }

        _events.tryEmit(BackendEvent.TransactionUpdated(updated))
        for (wId in touchedWalletIds) {
            walletDao.getById(wId)?.let { _events.tryEmit(BackendEvent.WalletUpdated(it)) }
        }

        // Re-evaluate budgets when an outflow's amount, type, category, or timestamp changed
        val budgetImpactChanged = updated.type == TransactionType.OUTFLOW && (
            existing.type != updated.type ||
                existing.amount != updated.amount ||
                existing.category != updated.category ||
                existing.timestamp != updated.timestamp
            )
        if (budgetImpactChanged) {
            evaluateAndNotifyBudgets(updated.category, updated.id, updated.timestamp)
        }
        return updated
    }

    suspend fun deleteTransaction(transactionId: Long): Boolean {
        val existing = transactionDao.getById(transactionId) ?: return false
        val now = System.currentTimeMillis()
        val reversal = -signedAmount(existing.amount, existing.type)

        database.withTransaction {
            transactionDao.deleteById(transactionId)
            walletDao.adjustBalance(existing.walletId, reversal, now)
        }

        _events.tryEmit(BackendEvent.TransactionDeleted(existing.id, existing.walletId))
        walletDao.getById(existing.walletId)?.let { _events.tryEmit(BackendEvent.WalletUpdated(it)) }
        return true
    }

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
    ): List<TransactionEntity> {
        ensureDefaultWalletsSeeded()
        return transactionDao.queryTransactions(
            walletId = walletId,
            type = type,
            category = category,
            startMillis = startMillis,
            endMillis = endMillis,
            needsReview = needsReview,
            searchQuery = searchQuery?.trim()?.takeIf { it.isNotEmpty() },
            limit = limit,
            offset = offset
        )
    }

    suspend fun decryptRawSmsForTransaction(transactionId: Long): String? {
        val tx = transactionDao.getById(transactionId) ?: return null
        val encrypted = tx.rawSmsEncrypted ?: return tx.rawSmsPreview
        return runCatching { keyStoreManager.decryptText(encrypted) }.getOrElse { tx.rawSmsPreview }
    }

    // -------------------------------------------------------------------------
    // Budget Envelopes & Real-Time Threshold Alerting
    // -------------------------------------------------------------------------

    suspend fun upsertBudget(
        id: Long? = null,
        name: String,
        category: ExpenseCategory?,
        limitAmount: Double,
        period: BudgetPeriod,
        warningThresholdPercent: Double = 80.0,
        criticalThresholdPercent: Double = 100.0,
        isActive: Boolean = true
    ): BudgetStatus {
        require(name.isNotBlank()) { "Budget name cannot be empty" }
        requireFinite(limitAmount, "Budget limit")
        require(limitAmount > 0.0) { "Budget limit must be positive" }
        requireFinite(warningThresholdPercent, "Warning threshold")
        requireFinite(criticalThresholdPercent, "Critical threshold")
        require(warningThresholdPercent > 0.0 && criticalThresholdPercent > 0.0) {
            "Budget thresholds must be positive"
        }
        val now = System.currentTimeMillis()

        val saved: BudgetEntity = if (id != null && id > 0L) {
            val existing = budgetDao.getById(id)
                ?: throw IllegalArgumentException("Budget not found: $id")
            val updated = existing.copy(
                name = name.trim(),
                category = category,
                limitAmount = limitAmount,
                period = period,
                warningThresholdPercent = warningThresholdPercent,
                criticalThresholdPercent = criticalThresholdPercent,
                isActive = isActive,
                updatedAt = now
            )
            budgetDao.update(updated)
            updated
        } else {
            val created = BudgetEntity(
                name = name.trim(),
                category = category,
                limitAmount = limitAmount,
                period = period,
                warningThresholdPercent = warningThresholdPercent,
                criticalThresholdPercent = criticalThresholdPercent,
                isActive = isActive,
                createdAt = now,
                updatedAt = now
            )
            val newId = budgetDao.insert(created)
            created.copy(id = newId)
        }

        return computeBudgetStatus(saved)
    }

    suspend fun deleteBudget(budgetId: Long): Boolean {
        val existing = budgetDao.getById(budgetId) ?: return false
        budgetDao.deleteById(existing.id)
        return true
    }

    suspend fun getBudgetStatuses(referenceMillis: Long = System.currentTimeMillis()): List<BudgetStatus> {
        val budgets = budgetDao.getAllBudgets()
        return budgets.map { computeBudgetStatus(it, referenceMillis) }
    }

    private suspend fun computeBudgetStatus(
        budget: BudgetEntity,
        referenceMillis: Long = System.currentTimeMillis()
    ): BudgetStatus {
        val window = BudgetPeriodCalculator.getWindowFor(budget.period, referenceMillis)
        val spent = transactionDao.getOutflowInRange(
            category = budget.category,
            startMillis = window.startMillis,
            endMillis = window.endMillis
        )
        return BudgetAlertEngine.evaluate(budget, spent, referenceMillis)
    }

    private suspend fun evaluateAndNotifyBudgets(
        category: ExpenseCategory,
        triggeringTransactionId: Long,
        referenceMillis: Long
    ): List<BudgetStatus> {
        val activeBudgets = budgetDao.getActiveBudgets()
        val triggered = mutableListOf<BudgetStatus>()
        for (budget in activeBudgets) {
            if (!BudgetAlertEngine.appliesToCategory(budget, category)) continue
            val status = computeBudgetStatus(budget, referenceMillis)
            if (status.severity == BudgetAlertSeverity.WARNING ||
                status.severity == BudgetAlertSeverity.EXCEEDED
            ) {
                triggered.add(status)
                notificationHelper.notifyBudgetAlert(status)
                _events.tryEmit(
                    BackendEvent.BudgetAlertTriggered(
                        budgetStatus = status,
                        triggeringTransactionId = triggeringTransactionId
                    )
                )
            }
        }
        return triggered
    }

    // -------------------------------------------------------------------------
    // Dashboard Aggregations & Profiling / Benchmark Support
    // -------------------------------------------------------------------------

    suspend fun getDashboardSummary(
        period: BudgetPeriod = BudgetPeriod.WEEKLY,
        referenceMillis: Long = System.currentTimeMillis()
    ): DashboardSummary {
        ensureDefaultWalletsSeeded()
        val window = BudgetPeriodCalculator.getWindowFor(period, referenceMillis)
        val wallets = walletDao.getAllWallets()
        val totalBalance = wallets.sumOf { it.balance }
        val periodInflow = transactionDao.getTotalByTypeInRange(
            TransactionType.INFLOW,
            window.startMillis,
            window.endMillis
        )
        val periodOutflow = transactionDao.getTotalByTypeInRange(
            TransactionType.OUTFLOW,
            window.startMillis,
            window.endMillis
        )
        val totalCount = transactionDao.getTotalCount()
        val pendingReviewCount = transactionDao.getPendingReviewCount()
        val rawCategoryRows = transactionDao.getCategoryBreakdownInRange(
            window.startMillis,
            window.endMillis
        )
        val categoryTotals = rawCategoryRows.map { row ->
            val pct = if (periodOutflow > 0.0) (row.totalAmount / periodOutflow) * 100.0 else 0.0
            CategoryTotal(
                category = row.category,
                totalAmount = row.totalAmount,
                transactionCount = row.transactionCount,
                percentageOfOutflow = pct
            )
        }
        val budgetStatuses = getBudgetStatuses(referenceMillis)

        return DashboardSummary(
            totalBalance = totalBalance,
            periodInflow = periodInflow,
            periodOutflow = periodOutflow,
            netCashFlow = periodInflow - periodOutflow,
            periodStartMillis = window.startMillis,
            periodEndMillis = window.endMillis,
            totalTransactionCount = totalCount,
            pendingReviewCount = pendingReviewCount,
            wallets = wallets,
            categoryBreakdown = categoryTotals,
            budgetStatuses = budgetStatuses
        )
    }

    suspend fun getDiagnostics(): BackendDiagnostics {
        ensureDefaultWalletsSeeded()
        val samples = latencySamplesMs.toList()
        val lastLatency = samples.lastOrNull() ?: 0.0
        val avgLatency = if (samples.isNotEmpty()) samples.average() else 0.0
        val hasInternetPermission = appContext.checkSelfPermission(Manifest.permission.INTERNET) ==
            PackageManager.PERMISSION_GRANTED

        return BackendDiagnostics(
            encryptionActive = true,
            encryptionCipher = "SQLCipher AES-256-CBC + Android KeyStore AES-256-GCM (128-bit tag)",
            keyStoreHardwareBacked = keyStoreManager.isHardwareBacked(),
            zeroNetworkPermissionEnforced = !hasInternetPermission,
            classifierBackend = classifierBackendNameProvider(),
            totalTransactions = transactionDao.getTotalCount(),
            totalWallets = walletDao.getCount(),
            activeBudgets = budgetDao.getActiveCount(),
            lastIngestionLatencyMs = lastLatency,
            averageIngestionLatencyMs = avgLatency,
            ingestionSampleCount = samples.size
        )
    }

    /**
     * Seeds N realistic transactions for Cold Startup & Query Latency profiling
     * (Proposal Metric 5A: 500 pre-seeded database rows rendered in < 800 ms).
     */
    suspend fun seedBenchmarkData(count: Int = 500): Int {
        ensureDefaultWalletsSeeded()
        val wallets = walletDao.getAllWallets()
        if (wallets.isEmpty() || count <= 0) return 0

        val now = System.currentTimeMillis()
        val merchantsByCategory = listOf(
            ExpenseCategory.FOOD to listOf("Jollibee Alangilan", "Campus Canteen", "Starbucks Batangas", "7-Eleven", "McDonald's"),
            ExpenseCategory.TRANSPORT to listOf("Jeepney Fare", "Angkas", "GrabCar", "Tricycle Fare", "ALPS Bus"),
            ExpenseCategory.EDUCATION to listOf("National Book Store", "Campus Printing", "Photocopy Center", "BatStateU Org Fee"),
            ExpenseCategory.BILLS_UTILITIES to listOf("Prepaid Load", "PLDT Home", "Dorm Rent", "Meralco"),
            ExpenseCategory.HEALTH to listOf("Watsons", "Mercury Drug"),
            ExpenseCategory.SHOPPING to listOf("Shopee", "Miniso", "Uniqlo"),
            ExpenseCategory.ENTERTAINMENT to listOf("Spotify", "SM Cinema", "Codashop")
        )
        val rng = Random(42)
        val fundingCount = if (count > wallets.size) wallets.size else 0
        val regularCount = count - fundingCount
        val entities = ArrayList<TransactionEntity>(count)
        val walletDeltas = mutableMapOf<Long, Double>()

        for (i in 0 until regularCount) {
            val wallet = wallets[i % wallets.size]
            val isInflow = i % 10 == 0
            val ts = now - (i * 3_600_000L) // 1 hour apart going backward
            if (isInflow) {
                val amt = (500 + rng.nextInt(1500)).toDouble()
                entities.add(
                    TransactionEntity(
                        walletId = wallet.id,
                        amount = amt,
                        type = TransactionType.INFLOW,
                        category = ExpenseCategory.ALLOWANCE_INCOME,
                        merchant = "Weekly Allowance",
                        source = TransactionSource.SMS_SIMULATED,
                        senderId = wallet.name,
                        referenceId = "BENCH-IN-$i",
                        timestamp = ts,
                        createdAt = now,
                        updatedAt = now
                    )
                )
                walletDeltas[wallet.id] = (walletDeltas[wallet.id] ?: 0.0) + amt
            } else {
                val (cat, names) = merchantsByCategory[i % merchantsByCategory.size]
                val amt = (35 + rng.nextInt(450)).toDouble()
                entities.add(
                    TransactionEntity(
                        walletId = wallet.id,
                        amount = amt,
                        type = TransactionType.OUTFLOW,
                        category = cat,
                        merchant = names[i % names.size],
                        source = if (wallet.type == WalletType.CASH) TransactionSource.MANUAL else TransactionSource.SMS_SIMULATED,
                        senderId = if (wallet.type == WalletType.CASH) null else wallet.name,
                        referenceId = "BENCH-OUT-$i",
                        timestamp = ts,
                        createdAt = now,
                        updatedAt = now
                    )
                )
                walletDeltas[wallet.id] = (walletDeltas[wallet.id] ?: 0.0) - amt
            }
        }

        // Add one tagged BENCH-FUND inflow per wallet so every wallet stays positive after seeding
        // and reverses cleanly to its exact pre-benchmark balance when Clear Fake Data runs.
        if (fundingCount > 0) {
            val fundingTs = now - (regularCount * 3_600_000L) - 3_600_000L
            for ((idx, wallet) in wallets.withIndex()) {
                val currentDelta = walletDeltas[wallet.id] ?: 0.0
                val positiveBuffer = (500 + rng.nextInt(1500)).toDouble()
                val fundingAmount = (if (currentDelta < 0.0) -currentDelta else 0.0) + positiveBuffer
                entities.add(
                    TransactionEntity(
                        walletId = wallet.id,
                        amount = fundingAmount,
                        type = TransactionType.INFLOW,
                        category = ExpenseCategory.ALLOWANCE_INCOME,
                        merchant = "Benchmark Opening Allowance",
                        source = TransactionSource.SMS_SIMULATED,
                        senderId = wallet.name,
                        referenceId = "BENCH-FUND-${wallet.id}-$idx",
                        timestamp = fundingTs,
                        createdAt = now,
                        updatedAt = now
                    )
                )
                walletDeltas[wallet.id] = currentDelta + fundingAmount
            }
        }

        database.withTransaction {
            transactionDao.insertAll(entities)
            for ((wId, delta) in walletDeltas) {
                walletDao.adjustBalance(wId, delta, now)
            }
        }
        return entities.size
    }

    /**
     * Atomically deletes all fake/simulated/demo/benchmark transactions in a single SQLite
     * transaction while reversing their net impact on every affected wallet.
     * Real SMS receipts (`SMS_AUTO`, `SMS_INBOX_IMPORT`) and normal user manual entries are untouched.
     */
    suspend fun clearFakeTransactions(): Int {
        ensureDefaultWalletsSeeded()
        val now = System.currentTimeMillis()
        var deletedCount = 0
        val touchedWalletIds = mutableSetOf<Long>()

        database.withTransaction {
            val fakeRows = transactionDao.getFakeTransactions()
            if (fakeRows.isEmpty()) return@withTransaction

            val walletReversals = mutableMapOf<Long, Double>()
            for (tx in fakeRows) {
                val reversal = -signedAmount(tx.amount, tx.type)
                walletReversals[tx.walletId] = (walletReversals[tx.walletId] ?: 0.0) + reversal
            }

            deletedCount = transactionDao.deleteFakeTransactions()
            for ((walletId, reversal) in walletReversals) {
                if (reversal != 0.0) {
                    walletDao.adjustBalance(walletId, reversal, now)
                }
                touchedWalletIds.add(walletId)
            }
        }

        for (wId in touchedWalletIds) {
            walletDao.getById(wId)?.let { _events.tryEmit(BackendEvent.WalletUpdated(it)) }
        }
        return deletedCount
    }

    suspend fun clearAllData(reseedDefaults: Boolean = true) {
        database.withTransaction {
            transactionDao.deleteAll()
            budgetDao.deleteAll()
            walletDao.deleteAll()
            if (reseedDefaults) {
                walletDao.insertAll(SpendSenseDatabase.defaultStudentWallets())
            }
        }
        latencySamplesMs.clear()
        _events.tryEmit(BackendEvent.DataCleared(reseedDefaults))
    }

    fun emitSmsIgnored(senderId: String, reason: String) {
        _events.tryEmit(
            BackendEvent.SmsIgnored(
                senderId = senderId,
                reason = reason,
                isDuplicate = false
            )
        )
    }

    fun emitInboxImportCompleted(result: InboxImportResult) {
        _events.tryEmit(BackendEvent.InboxImportCompleted(result))
    }

    // -------------------------------------------------------------------------
    // Internal Helpers
    // -------------------------------------------------------------------------

    private suspend fun resolveWalletForProvider(providerCode: String): WalletEntity {
        // 1. Direct match on providerTag (e.g., user created a dedicated "BDO" or "GCASH" wallet)
        walletDao.getByProviderTag(providerCode)?.let { return it }

        // 2. Fallback to provider's default wallet tag (e.g., BDO/BPI/UnionBank -> "BANK")
        val recognized = SmsSenderRegistry.resolve(providerCode)
        if (recognized != null) {
            walletDao.getByProviderTag(recognized.defaultWalletTag)?.let { return it }
        }

        // 3. Final fallback to first available wallet
        return walletDao.getAllWallets().first()
    }

    private fun requireFinite(value: Double, fieldName: String) {
        require(value.isFinite()) { "$fieldName must be a finite number" }
    }

    private fun ensureSufficientBalance(
        walletName: String,
        availableBalance: Double,
        requiredAmount: Double
    ) {
        if (requiredAmount > availableBalance + BALANCE_EPSILON) {
            val availableFormatted = String.format(java.util.Locale.US, "%.2f", availableBalance)
            val requiredFormatted = String.format(java.util.Locale.US, "%.2f", requiredAmount)
            throw IllegalArgumentException(
                if (availableBalance <= BALANCE_EPSILON) {
                    "$walletName has no available balance (₱$availableFormatted). Add an inflow or choose another wallet."
                } else {
                    "Insufficient balance in $walletName (available ₱$availableFormatted, entered ₱$requiredFormatted)."
                }
            )
        }
    }

    private fun signedAmount(amount: Double, type: TransactionType): Double =
        if (type == TransactionType.INFLOW) amount else -amount

    private fun recordLatencySample(latencyMs: Double) {
        latencySamplesMs.add(latencyMs)
        if (latencySamplesMs.size > MAX_LATENCY_SAMPLES) {
            latencySamplesMs.removeAt(0)
        }
    }

    companion object {
        private const val MAX_LATENCY_SAMPLES = 100
        private const val BALANCE_EPSILON = 0.0001
    }
}
