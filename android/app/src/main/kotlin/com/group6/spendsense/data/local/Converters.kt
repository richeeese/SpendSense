package com.group6.spendsense.data.local

import androidx.room.TypeConverter
import com.group6.spendsense.domain.model.BudgetPeriod
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionSource
import com.group6.spendsense.domain.model.TransactionType
import com.group6.spendsense.domain.model.WalletType

class Converters {
    @TypeConverter
    fun fromTransactionType(value: TransactionType): String = value.name

    @TypeConverter
    fun toTransactionType(value: String): TransactionType = TransactionType.fromWire(value)

    @TypeConverter
    fun fromTransactionSource(value: TransactionSource): String = value.name

    @TypeConverter
    fun toTransactionSource(value: String): TransactionSource = TransactionSource.fromWire(value)

    @TypeConverter
    fun fromWalletType(value: WalletType): String = value.name

    @TypeConverter
    fun toWalletType(value: String): WalletType = WalletType.fromWire(value)

    @TypeConverter
    fun fromExpenseCategory(value: ExpenseCategory): String = value.name

    @TypeConverter
    fun toExpenseCategory(value: String): ExpenseCategory = ExpenseCategory.fromWire(value)

    @TypeConverter
    fun fromBudgetPeriod(value: BudgetPeriod): String = value.name

    @TypeConverter
    fun toBudgetPeriod(value: String): BudgetPeriod = BudgetPeriod.fromWire(value)
}
