package com.group6.spendsense.data.local.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.group6.spendsense.data.local.entity.WalletEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface WalletDao {
    @Query("SELECT * FROM wallets ORDER BY isDefault DESC, id ASC")
    fun observeAllWallets(): Flow<List<WalletEntity>>

    @Query("SELECT * FROM wallets ORDER BY isDefault DESC, id ASC")
    suspend fun getAllWallets(): List<WalletEntity>

    @Query("SELECT * FROM wallets WHERE id = :id LIMIT 1")
    suspend fun getById(id: Long): WalletEntity?

    @Query("SELECT * FROM wallets WHERE UPPER(providerTag) = UPPER(:providerTag) LIMIT 1")
    suspend fun getByProviderTag(providerTag: String): WalletEntity?

    @Query("SELECT COALESCE(SUM(balance), 0.0) FROM wallets")
    suspend fun getTotalBalance(): Double

    @Query("SELECT COUNT(*) FROM wallets")
    suspend fun getCount(): Int

    @Insert(onConflict = OnConflictStrategy.ABORT)
    suspend fun insert(wallet: WalletEntity): Long

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertAll(wallets: List<WalletEntity>): List<Long>

    @Update
    suspend fun update(wallet: WalletEntity)

    @Query("UPDATE wallets SET balance = balance + :delta, updatedAt = :updatedAt WHERE id = :walletId")
    suspend fun adjustBalance(walletId: Long, delta: Double, updatedAt: Long = System.currentTimeMillis())

    @Query("UPDATE wallets SET balance = :newBalance, updatedAt = :updatedAt WHERE id = :walletId")
    suspend fun setBalance(walletId: Long, newBalance: Double, updatedAt: Long = System.currentTimeMillis())

    @Query("DELETE FROM wallets WHERE id = :walletId")
    suspend fun deleteById(walletId: Long)

    @Query("DELETE FROM wallets")
    suspend fun deleteAll()
}
