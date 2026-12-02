package com.group6.spendsense.data.local.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.domain.model.ExpenseCategory
import com.group6.spendsense.domain.model.TransactionType
import kotlinx.coroutines.flow.Flow

data class CategoryAggregateRow(
    val category: ExpenseCategory,
    val totalAmount: Double,
    val transactionCount: Int
)

@Dao
interface TransactionDao {
    @Query("SELECT * FROM transactions ORDER BY timestamp DESC, id DESC")
    fun observeAllTransactions(): Flow<List<TransactionEntity>>

    @Query("SELECT * FROM transactions ORDER BY timestamp DESC, id DESC LIMIT :limit OFFSET :offset")
    suspend fun getRecentTransactions(limit: Int = 100, offset: Int = 0): List<TransactionEntity>

    @Query(
        """
        SELECT * FROM transactions
        WHERE (:walletId IS NULL OR walletId = :walletId)
          AND (:type IS NULL OR type = :type)
          AND (:category IS NULL OR category = :category)
          AND (:startMillis IS NULL OR timestamp >= :startMillis)
          AND (:endMillis IS NULL OR timestamp <= :endMillis)
          AND (:needsReview IS NULL OR needsReview = :needsReview)
          AND (:searchQuery IS NULL OR merchant LIKE '%' || :searchQuery || '%' OR note LIKE '%' || :searchQuery || '%' OR referenceId LIKE '%' || :searchQuery || '%')
        ORDER BY timestamp DESC, id DESC
        LIMIT :limit OFFSET :offset
        """
    )
    suspend fun queryTransactions(
        walletId: Long? = null,
        type: TransactionType? = null,
        category: ExpenseCategory? = null,
        startMillis: Long? = null,
        endMillis: Long? = null,
        needsReview: Boolean? = null,
        searchQuery: String? = null,
        limit: Int = 100,
        offset: Int = 0
    ): List<TransactionEntity>

    @Query("SELECT * FROM transactions WHERE id = :id LIMIT 1")
    suspend fun getById(id: Long): TransactionEntity?

    @Query(
        """
        SELECT * FROM transactions
        WHERE referenceId = :referenceId AND amount = :amount
        LIMIT 1
        """
    )
    suspend fun findDuplicateByReference(referenceId: String, amount: Double): TransactionEntity?

    @Query(
        """
        SELECT * FROM transactions
        WHERE senderId = :senderId AND amount = :amount AND ABS(timestamp - :timestamp) <= :windowMillis
        LIMIT 1
        """
    )
    suspend fun findRecentDuplicate(
        senderId: String,
        amount: Double,
        timestamp: Long,
        windowMillis: Long = 10_000L
    ): TransactionEntity?

    @Query(
        """
        SELECT COALESCE(SUM(amount), 0.0) FROM transactions
        WHERE type = :type AND timestamp >= :startMillis AND timestamp <= :endMillis
        """
    )
    suspend fun getTotalByTypeInRange(
        type: TransactionType,
        startMillis: Long,
        endMillis: Long
    ): Double

    @Query(
        """
        SELECT COALESCE(SUM(amount), 0.0) FROM transactions
        WHERE type = 'OUTFLOW'
          AND (:category IS NULL OR category = :category)
          AND timestamp >= :startMillis
          AND timestamp <= :endMillis
        """
    )
    suspend fun getOutflowInRange(
        category: ExpenseCategory?,
        startMillis: Long,
        endMillis: Long
    ): Double

    @Query(
        """
        SELECT category, COALESCE(SUM(amount), 0.0) AS totalAmount, COUNT(*) AS transactionCount
        FROM transactions
        WHERE type = 'OUTFLOW' AND timestamp >= :startMillis AND timestamp <= :endMillis
        GROUP BY category
        ORDER BY totalAmount DESC
        """
    )
    suspend fun getCategoryBreakdownInRange(
        startMillis: Long,
        endMillis: Long
    ): List<CategoryAggregateRow>

    @Query("SELECT COUNT(*) FROM transactions")
    suspend fun getTotalCount(): Int

    @Query("SELECT COUNT(*) FROM transactions WHERE needsReview = 1")
    suspend fun getPendingReviewCount(): Int

    @Insert(onConflict = OnConflictStrategy.ABORT)
    suspend fun insert(transaction: TransactionEntity): Long

    @Insert(onConflict = OnConflictStrategy.ABORT)
    suspend fun insertAll(transactions: List<TransactionEntity>): List<Long>

    @Update
    suspend fun update(transaction: TransactionEntity)

    @Query("DELETE FROM transactions WHERE id = :id")
    suspend fun deleteById(id: Long)

    @Query(
        """
        SELECT * FROM transactions
        WHERE source NOT IN ('SMS_AUTO', 'SMS_INBOX_IMPORT')
          AND (
            source = 'SMS_SIMULATED'
            OR referenceId LIKE 'BENCH-%'
            OR note LIKE '%[DEMO]%'
            OR (source = 'MANUAL' AND note IN ('Silog lunch', 'Round-trip commute', 'Monthly music plan'))
          )
        """
    )
    suspend fun getFakeTransactions(): List<TransactionEntity>

    @Query(
        """
        DELETE FROM transactions
        WHERE source NOT IN ('SMS_AUTO', 'SMS_INBOX_IMPORT')
          AND (
            source = 'SMS_SIMULATED'
            OR referenceId LIKE 'BENCH-%'
            OR note LIKE '%[DEMO]%'
            OR (source = 'MANUAL' AND note IN ('Silog lunch', 'Round-trip commute', 'Monthly music plan'))
          )
        """
    )
    suspend fun deleteFakeTransactions(): Int

    @Query("DELETE FROM transactions")
    suspend fun deleteAll()
}
