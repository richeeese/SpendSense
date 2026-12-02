package com.group6.spendsense.domain.model

enum class TransactionType {
    INFLOW,
    OUTFLOW;

    companion object {
        fun fromWire(value: String?): TransactionType =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: OUTFLOW
    }
}

enum class TransactionSource {
    SMS_AUTO,
    SMS_INBOX_IMPORT,
    SMS_SIMULATED,
    MANUAL;

    companion object {
        fun fromWire(value: String?): TransactionSource =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: MANUAL
    }
}

enum class WalletType {
    CASH,
    EWALLET,
    BANK;

    companion object {
        fun fromWire(value: String?): WalletType =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: CASH
    }
}

enum class ExpenseCategory(val displayName: String) {
    FOOD("Food & Dining"),
    TRANSPORT("Transport & Commute"),
    EDUCATION("Education & School"),
    BILLS_UTILITIES("Bills & Load"),
    SHOPPING("Shopping & Supplies"),
    ENTERTAINMENT("Entertainment"),
    HEALTH("Health & Wellness"),
    ALLOWANCE_INCOME("Allowance & Income"),
    TRANSFER("Transfer & Cash-In"),
    OTHER("Other");

    companion object {
        fun fromWire(value: String?): ExpenseCategory =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: OTHER
    }
}

enum class BudgetPeriod {
    DAILY,
    WEEKLY,
    MONTHLY,
    ALL_TIME;

    companion object {
        fun fromWire(value: String?): BudgetPeriod =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: WEEKLY
    }
}

enum class BudgetAlertSeverity {
    OK,
    WARNING,
    EXCEEDED;

    companion object {
        fun fromWire(value: String?): BudgetAlertSeverity =
            entries.firstOrNull { it.name.equals(value, ignoreCase = true) } ?: OK
    }
}
