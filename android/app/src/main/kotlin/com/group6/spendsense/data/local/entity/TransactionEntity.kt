package com.group6.spendsense.data.local.entity

import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionSource
import com.group6.spendsense.domain.model.TransactionType

@Entity(
    tableName = "transactions",
    foreignKeys = [
        ForeignKey(
            entity = WalletEntity::class,
            parentColumns = ["id"],
            childColumns = ["walletId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [
        Index(value = ["walletId"]),
        Index(value = ["timestamp"]),
        Index(value = ["category"]),
        Index(value = ["type"]),
        Index(value = ["referenceId"]),
        Index(value = ["needsReview"])
    ]
)
data class TransactionEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,
    val walletId: Long,
    val amount: Double,
    val currency: String = "PHP",
    val type: TransactionType,
    val category: ExpenseCategory,
    val merchant: String,
    val note: String? = null,
    val referenceId: String? = null,
    val source: TransactionSource,
    val senderId: String? = null,
    val rawSmsEncrypted: String? = null,
    val rawSmsPreview: String? = null,
    val remainingBalance: Double? = null,
    val timestamp: Long = System.currentTimeMillis(),
    val needsReview: Boolean = false,
    val confidence: Double = 1.0,
    val processingLatencyMs: Double = 0.0,
    val simSubscriptionId: Int = -1,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)
