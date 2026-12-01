package com.group6.spendsense.data.local.entity

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import com.group6.spendsense.domain.model.WalletType

@Entity(
    tableName = "wallets",
    indices = [
        Index(value = ["providerTag"])
    ]
)
data class WalletEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,
    val name: String,
    val type: WalletType,
    val providerTag: String,
    val balance: Double = 0.0,
    val currency: String = "PHP",
    val isDefault: Boolean = false,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)
