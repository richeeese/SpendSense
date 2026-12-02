package com.group6.spendsense.bridge

import android.os.Handler
import android.os.Looper
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType
import com.group6.spendsense.domain.model.WalletType
import com.group6.spendsense.viewmodel.SpendSenseViewModel
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Callback interface provided by [com.group6.spendsense.MainActivity] for Android runtime
 * permission requests (SMS and local Notifications).
 */
interface PermissionBridge {
    fun getPermissionStatus(): Map<String, Any?>
    fun requestSmsPermissions(callback: (Map<String, Any?>) -> Unit)
    fun requestNotificationPermission(callback: (Map<String, Any?>) -> Unit)
}

/**
 * Bridges Flutter's `MethodChannel` and `EventChannel` to the native Kotlin [SpendSenseViewModel].
 *
 * Threading guarantees:
 * - All database, cryptographic, regex, and classification work executes on [Dispatchers.IO].
 * - All Flutter channel responses & EventSink emissions are marshaled onto the Android main thread.
 */
class FlutterBridgeHandler(
    private val viewModel: SpendSenseViewModel,
    private val permissionBridge: PermissionBridge
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val bridgeScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventCollectorJob: Job? = null

    @Volatile
    private var activeEventSink: EventChannel.EventSink? = null

    @Volatile
    private var isDetached: Boolean = false

    fun attach(messenger: BinaryMessenger) {
        isDetached = false
        methodChannel = MethodChannel(messenger, ChannelContract.METHOD_CHANNEL).also {
            it.setMethodCallHandler(this)
        }
        eventChannel = EventChannel(messenger, ChannelContract.EVENT_CHANNEL).also {
            it.setStreamHandler(this)
        }
    }

    fun detach() {
        isDetached = true
        activeEventSink = null
        eventCollectorJob?.cancel()
        eventCollectorJob = null
        mainHandler.removeCallbacksAndMessages(null)
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        methodChannel = null
        eventChannel = null
        bridgeScope.cancel()
    }

    private inline fun postIfAttached(crossinline block: () -> Unit) {
        if (isDetached) return
        mainHandler.post {
            if (!isDetached) {
                block()
            }
        }
    }

    // -------------------------------------------------------------------------
    // EventChannel.StreamHandler (Real-time Kotlin SharedFlow -> Flutter Stream)
    // -------------------------------------------------------------------------

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        eventCollectorJob?.cancel()
        activeEventSink = events
        eventCollectorJob = bridgeScope.launch {
            viewModel.events.collect { event ->
                val serialized = PayloadSerializer.eventToMap(event)
                postIfAttached {
                    val sink = activeEventSink
                    if (sink === events) {
                        sink.success(serialized)
                    }
                }
            }
        }
    }

    override fun onCancel(arguments: Any?) {
        activeEventSink = null
        eventCollectorJob?.cancel()
        eventCollectorJob = null
    }

    // -------------------------------------------------------------------------
    // MethodChannel.MethodCallHandler (Request / Response RPC)
    // -------------------------------------------------------------------------

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        // Synchronous / Activity-driven permission calls
        when (call.method) {
            ChannelContract.METHOD_CHECK_PERMISSIONS -> {
                result.success(permissionBridge.getPermissionStatus())
                return
            }
            ChannelContract.METHOD_REQUEST_SMS_PERMISSIONS -> {
                permissionBridge.requestSmsPermissions { status ->
                    postIfAttached { result.success(status) }
                }
                return
            }
            ChannelContract.METHOD_REQUEST_NOTIFICATION_PERMISSION -> {
                permissionBridge.requestNotificationPermission { status ->
                    postIfAttached { result.success(status) }
                }
                return
            }
            ChannelContract.METHOD_GET_CATEGORIES -> {
                result.success(PayloadSerializer.categoryMetadataList())
                return
            }
            ChannelContract.METHOD_GET_SAMPLE_SMS_TEMPLATES -> {
                val templates = viewModel.getSampleSmsTemplates().map {
                    PayloadSerializer.sampleSmsTemplateToMap(it)
                }
                result.success(templates)
                return
            }
        }

        // Asynchronous background calls executed on Dispatchers.IO
        bridgeScope.launch {
            try {
                val response: Any? = dispatchAsyncMethod(call)
                postIfAttached { result.success(response) }
            } catch (e: IllegalArgumentException) {
                postIfAttached {
                    result.error(ChannelContract.ERR_INVALID_ARGUMENT, e.message, null)
                }
            } catch (e: SecurityException) {
                postIfAttached {
                    result.error(ChannelContract.ERR_PERMISSION_DENIED, e.message, null)
                }
            } catch (e: NotImplementedError) {
                postIfAttached { result.notImplemented() }
            } catch (e: Exception) {
                postIfAttached {
                    result.error(
                        ChannelContract.ERR_BACKEND_FAILURE,
                        e.message ?: "Unexpected native backend error",
                        e.javaClass.simpleName
                    )
                }
            }
        }
    }

    private suspend fun dispatchAsyncMethod(call: MethodCall): Any? {
        return when (call.method) {
            ChannelContract.METHOD_GET_DASHBOARD_SUMMARY -> {
                val period = BudgetPeriod.fromWire(call.argument<String>("period"))
                PayloadSerializer.dashboardSummaryToMap(viewModel.getDashboardSummary(period))
            }

            ChannelContract.METHOD_GET_DIAGNOSTICS -> {
                PayloadSerializer.diagnosticsToMap(viewModel.getDiagnostics())
            }

            ChannelContract.METHOD_GET_WALLETS -> {
                viewModel.getWallets().map { PayloadSerializer.walletToMap(it) }
            }

            ChannelContract.METHOD_CREATE_WALLET -> {
                val name = call.requireString("name")
                val type = WalletType.fromWire(call.argument<String>("type"))
                val initialBalance = call.doubleArg("initialBalance") ?: 0.0
                val providerTag = call.argument<String>("providerTag")
                PayloadSerializer.walletToMap(
                    viewModel.createWallet(name, type, initialBalance, providerTag)
                )
            }

            ChannelContract.METHOD_UPDATE_WALLET -> {
                val walletId = call.requireLong("walletId")
                val name = call.argument<String>("name")
                val type = call.argument<String>("type")?.let { WalletType.fromWire(it) }
                val balance = call.doubleArg("balance")
                PayloadSerializer.walletToMap(
                    viewModel.updateWallet(walletId, name, type, balance)
                )
            }

            ChannelContract.METHOD_UPDATE_WALLET_BALANCE -> {
                val walletId = call.requireLong("walletId")
                val newBalance = call.requireDouble("newBalance")
                PayloadSerializer.walletToMap(
                    viewModel.updateWalletBalance(walletId, newBalance)
                )
            }

            ChannelContract.METHOD_DELETE_WALLET -> {
                val walletId = call.requireLong("walletId")
                viewModel.deleteWallet(walletId)
            }

            ChannelContract.METHOD_GET_TRANSACTIONS -> {
                val walletId = call.longArg("walletId")
                val type = call.argument<String>("type")?.let { TransactionType.fromWire(it) }
                val category = call.argument<String>("category")?.let { ExpenseCategory.fromWire(it) }
                val startMillis = call.longArg("startMillis")
                val endMillis = call.longArg("endMillis")
                val needsReview = call.argument<Boolean>("needsReview")
                val searchQuery = call.argument<String>("searchQuery")
                val limit = call.intArg("limit") ?: 100
                val offset = call.intArg("offset") ?: 0

                viewModel.getTransactions(
                    walletId = walletId,
                    type = type,
                    category = category,
                    startMillis = startMillis,
                    endMillis = endMillis,
                    needsReview = needsReview,
                    searchQuery = searchQuery,
                    limit = limit,
                    offset = offset
                ).map { PayloadSerializer.transactionToMap(it) }
            }

            ChannelContract.METHOD_ADD_MANUAL_TRANSACTION -> {
                val walletId = call.requireLong("walletId")
                val amount = call.requireDouble("amount")
                val type = TransactionType.fromWire(call.requireString("type"))
                val category = ExpenseCategory.fromWire(call.argument<String>("category"))
                val merchant = call.argument<String>("merchant").orEmpty()
                val note = call.argument<String>("note")
                val timestamp = call.longArg("timestamp") ?: System.currentTimeMillis()

                val (tx, alerts) = viewModel.addManualTransaction(
                    walletId = walletId,
                    amount = amount,
                    type = type,
                    category = category,
                    merchant = merchant,
                    note = note,
                    timestamp = timestamp
                )
                mapOf(
                    "transaction" to PayloadSerializer.transactionToMap(tx),
                    "triggeredAlerts" to alerts.map { PayloadSerializer.budgetStatusToMap(it) }
                )
            }

            ChannelContract.METHOD_UPDATE_TRANSACTION -> {
                val transactionId = call.requireLong("transactionId")
                val walletId = call.longArg("walletId")
                val amount = call.doubleArg("amount")
                val type = call.argument<String>("type")?.let { TransactionType.fromWire(it) }
                val category = call.argument<String>("category")?.let { ExpenseCategory.fromWire(it) }
                val merchant = call.argument<String>("merchant")
                val note = call.argument<String>("note")
                val timestamp = call.longArg("timestamp")
                val needsReview = call.argument<Boolean>("needsReview")

                val updated = viewModel.updateTransaction(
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
                PayloadSerializer.transactionToMap(updated)
            }

            ChannelContract.METHOD_DELETE_TRANSACTION -> {
                val transactionId = call.requireLong("transactionId")
                viewModel.deleteTransaction(transactionId)
            }

            ChannelContract.METHOD_DECRYPT_RAW_SMS -> {
                val transactionId = call.requireLong("transactionId")
                viewModel.decryptRawSms(transactionId)
            }

            ChannelContract.METHOD_GET_BUDGET_STATUSES -> {
                viewModel.getBudgetStatuses().map { PayloadSerializer.budgetStatusToMap(it) }
            }

            ChannelContract.METHOD_UPSERT_BUDGET -> {
                val id = call.longArg("id")
                val name = call.requireString("name")
                val category = call.argument<String>("category")
                    ?.takeIf { it.isNotBlank() }
                    ?.let { ExpenseCategory.fromWire(it) }
                val limitAmount = call.requireDouble("limitAmount")
                val period = BudgetPeriod.fromWire(call.argument<String>("period"))
                val warningThreshold = call.doubleArg("warningThresholdPercent") ?: 80.0
                val criticalThreshold = call.doubleArg("criticalThresholdPercent") ?: 100.0
                val isActive = call.argument<Boolean>("isActive") ?: true

                PayloadSerializer.budgetStatusToMap(
                    viewModel.upsertBudget(
                        id = id,
                        name = name,
                        category = category,
                        limitAmount = limitAmount,
                        period = period,
                        warningThresholdPercent = warningThreshold,
                        criticalThresholdPercent = criticalThreshold,
                        isActive = isActive
                    )
                )
            }

            ChannelContract.METHOD_DELETE_BUDGET -> {
                val budgetId = call.requireLong("budgetId")
                viewModel.deleteBudget(budgetId)
            }

            ChannelContract.METHOD_SIMULATE_SMS -> {
                val sender = call.requireString("sender")
                val body = call.requireString("body")
                val timestamp = call.longArg("timestamp") ?: System.currentTimeMillis()
                PayloadSerializer.smsIngestionResultToMap(
                    viewModel.simulateSms(sender, body, timestamp)
                )
            }

            ChannelContract.METHOD_IMPORT_INBOX_SMS -> {
                val lookbackDays = call.intArg("lookbackDays") ?: 30
                val maxMessages = call.intArg("maxMessages") ?: 500
                PayloadSerializer.inboxImportResultToMap(
                    viewModel.importInboxSms(lookbackDays, maxMessages)
                )
            }

            ChannelContract.METHOD_SEED_BENCHMARK_DATA -> {
                val count = call.intArg("count") ?: 500
                viewModel.seedBenchmarkData(count)
            }

            ChannelContract.METHOD_CLEAR_FAKE_TRANSACTIONS -> {
                viewModel.clearFakeTransactions()
            }

            ChannelContract.METHOD_CLEAR_ALL_DATA -> {
                val reseedDefaults = call.argument<Boolean>("reseedDefaults") ?: true
                viewModel.clearAllData(reseedDefaults)
                true
            }

            else -> throw NotImplementedError("Method not implemented: ${call.method}")
        }
    }

    // Safe numeric/string argument extractors (Dart ints may arrive as Int or Long)
    private fun MethodCall.longArg(key: String): Long? = (argument<Any>(key) as? Number)?.toLong()
    private fun MethodCall.intArg(key: String): Int? = (argument<Any>(key) as? Number)?.toInt()
    private fun MethodCall.doubleArg(key: String): Double? = (argument<Any>(key) as? Number)?.toDouble()

    private fun MethodCall.requireLong(key: String): Long =
        longArg(key) ?: throw IllegalArgumentException("Missing or invalid integer parameter: '$key'")

    private fun MethodCall.requireDouble(key: String): Double =
        doubleArg(key) ?: throw IllegalArgumentException("Missing or invalid numeric parameter: '$key'")

    private fun MethodCall.requireString(key: String): String =
        argument<String>(key)?.takeIf { it.isNotBlank() }
            ?: throw IllegalArgumentException("Missing or empty string parameter: '$key'")
}
