package com.group6.spendsense.data.local

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import com.group6.spendsense.data.local.dao.BudgetDao
import com.group6.spendsense.data.local.dao.TransactionDao
import com.group6.spendsense.data.local.dao.WalletDao
import com.group6.spendsense.data.local.entity.BudgetEntity
import com.group6.spendsense.data.local.entity.TransactionEntity
import com.group6.spendsense.data.local.entity.WalletEntity
import com.group6.spendsense.domain.model.WalletType
import com.group6.spendsense.security.DatabasePassphraseProvider
import net.zetetic.database.sqlcipher.SupportOpenHelperFactory

@Database(
    entities = [
        WalletEntity::class,
        TransactionEntity::class,
        BudgetEntity::class
    ],
    version = 1,
    exportSchema = false
)
@TypeConverters(Converters::class)
abstract class SpendSenseDatabase : RoomDatabase() {
    abstract fun walletDao(): WalletDao
    abstract fun transactionDao(): TransactionDao
    abstract fun budgetDao(): BudgetDao

    companion object {
        const val DATABASE_NAME = "spendsense_encrypted.db"

        @Volatile
        private var instance: SpendSenseDatabase? = null

        @Volatile
        private var sqlCipherLoaded: Boolean = false

        fun getInstance(
            context: Context,
            passphraseProvider: DatabasePassphraseProvider
        ): SpendSenseDatabase {
            return instance ?: synchronized(this) {
                instance ?: buildEncryptedDatabase(
                    context.applicationContext,
                    passphraseProvider
                ).also { instance = it }
            }
        }

        private fun buildEncryptedDatabase(
            appContext: Context,
            passphraseProvider: DatabasePassphraseProvider
        ): SpendSenseDatabase {
            if (!sqlCipherLoaded) {
                System.loadLibrary("sqlcipher")
                sqlCipherLoaded = true
            }
            val passphrase = passphraseProvider.getOrCreatePassphrase()
            val factory = SupportOpenHelperFactory(passphrase)

            return Room.databaseBuilder(
                appContext,
                SpendSenseDatabase::class.java,
                DATABASE_NAME
            )
                .openHelperFactory(factory)
                .fallbackToDestructiveMigration(dropAllTables = true)
                .build()
        }

        fun defaultStudentWallets(now: Long = System.currentTimeMillis()): List<WalletEntity> = listOf(
            WalletEntity(
                name = "Cash",
                type = WalletType.CASH,
                providerTag = "CASH",
                balance = 0.0,
                isDefault = true,
                createdAt = now,
                updatedAt = now
            ),
            WalletEntity(
                name = "GCash",
                type = WalletType.EWALLET,
                providerTag = "GCASH",
                balance = 0.0,
                isDefault = true,
                createdAt = now,
                updatedAt = now
            ),
            WalletEntity(
                name = "Maya",
                type = WalletType.EWALLET,
                providerTag = "MAYA",
                balance = 0.0,
                isDefault = true,
                createdAt = now,
                updatedAt = now
            ),
            WalletEntity(
                name = "GrabPay",
                type = WalletType.EWALLET,
                providerTag = "GRABPAY",
                balance = 0.0,
                isDefault = true,
                createdAt = now,
                updatedAt = now
            ),
            WalletEntity(
                name = "Bank",
                type = WalletType.BANK,
                providerTag = "BANK",
                balance = 0.0,
                isDefault = true,
                createdAt = now,
                updatedAt = now
            )
        )
    }
}
