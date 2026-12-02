package com.group6.spendsense.bridge

/**
 * Single source of truth for Android Platform Channel names, method identifiers,
 * and error codes shared between the Kotlin core and the Flutter Dart service layer.
 */
object ChannelContract {
    const val METHOD_CHANNEL = "com.group6.spendsense/backend"
    const val EVENT_CHANNEL = "com.group6.spendsense/events"

    // Dashboard, Metadata & Diagnostics
    const val METHOD_GET_DASHBOARD_SUMMARY = "getDashboardSummary"
    const val METHOD_GET_DIAGNOSTICS = "getDiagnostics"
    const val METHOD_GET_CATEGORIES = "getCategories"

    // Runtime Permissions
    const val METHOD_CHECK_PERMISSIONS = "checkPermissions"
    const val METHOD_REQUEST_SMS_PERMISSIONS = "requestSmsPermissions"
    const val METHOD_REQUEST_NOTIFICATION_PERMISSION = "requestNotificationPermission"

    // Wallets
    const val METHOD_GET_WALLETS = "getWallets"
    const val METHOD_CREATE_WALLET = "createWallet"
    const val METHOD_UPDATE_WALLET = "updateWallet"
    const val METHOD_UPDATE_WALLET_BALANCE = "updateWalletBalance"
    const val METHOD_DELETE_WALLET = "deleteWallet"

    // Transactions
    const val METHOD_GET_TRANSACTIONS = "getTransactions"
    const val METHOD_ADD_MANUAL_TRANSACTION = "addManualTransaction"
    const val METHOD_UPDATE_TRANSACTION = "updateTransaction"
    const val METHOD_DELETE_TRANSACTION = "deleteTransaction"
    const val METHOD_DECRYPT_RAW_SMS = "decryptRawSms"

    // Budgets
    const val METHOD_GET_BUDGET_STATUSES = "getBudgetStatuses"
    const val METHOD_UPSERT_BUDGET = "upsertBudget"
    const val METHOD_DELETE_BUDGET = "deleteBudget"

    // SMS Simulator (Testing Drawer), Historical Inbox Import & Benchmarks
    const val METHOD_GET_SAMPLE_SMS_TEMPLATES = "getSampleSmsTemplates"
    const val METHOD_SIMULATE_SMS = "simulateSms"
    const val METHOD_IMPORT_INBOX_SMS = "importInboxSms"
    const val METHOD_SEED_BENCHMARK_DATA = "seedBenchmarkData"
    const val METHOD_CLEAR_FAKE_TRANSACTIONS = "clearFakeTransactions"
    const val METHOD_CLEAR_ALL_DATA = "clearAllData"

    // Error Codes
    const val ERR_INVALID_ARGUMENT = "INVALID_ARGUMENT"
    const val ERR_PERMISSION_DENIED = "PERMISSION_DENIED"
    const val ERR_BACKEND_FAILURE = "BACKEND_FAILURE"
    const val ERR_PERMISSION_IN_PROGRESS = "PERMISSION_IN_PROGRESS"
}
