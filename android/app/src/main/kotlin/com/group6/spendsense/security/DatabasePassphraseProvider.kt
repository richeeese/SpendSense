package com.group6.spendsense.security

import android.annotation.SuppressLint
import android.content.Context
import android.util.Base64
import android.util.Log
import com.group6.spendsense.data.local.SpendSenseDatabase
import java.security.SecureRandom

/**
 * Generates and protects the 256-bit SQLCipher database passphrase using the
 * hardware-backed Android KeyStore AES-256-GCM master key.
 *
 * The raw 32-byte key is never stored in plaintext anywhere on disk; only the
 * AES-256-GCM wrapped ciphertext (with 12-byte IV + 128-bit auth tag) is persisted
 * in private app SharedPreferences using synchronous commit().
 *
 * If Android KeyStore permanently invalidates the wrapping key (e.g., after an OS
 * restore or hardware keystore reset), the unrecoverable encrypted database is
 * wiped and a fresh KeyStore key + passphrase is generated so the app never
 * permanently crash-loops on startup.
 */
class DatabasePassphraseProvider(
    context: Context,
    private val keyStoreManager: KeyStoreManager,
    private val databaseName: String = SpendSenseDatabase.DATABASE_NAME
) {
    private val appContext = context.applicationContext
    private val prefs = appContext.getSharedPreferences(
        PREFS_NAME,
        Context.MODE_PRIVATE
    )

    @Synchronized
    @SuppressLint("ApplySharedPref")
    fun getOrCreatePassphrase(): ByteArray {
        val wrappedBase64 = prefs.getString(KEY_WRAPPED_DB_PASSPHRASE, null)

        if (wrappedBase64 != null) {
            try {
                val masterKey = keyStoreManager.getOrCreateMasterKey()
                val wrappedBytes = Base64.decode(wrappedBase64, Base64.NO_WRAP)
                return AesGcmCrypto.decrypt(masterKey, wrappedBytes)
            } catch (e: Exception) {
                Log.w(
                    TAG,
                    "Failed to unwrap SQLCipher passphrase (KeyStore invalidated or prefs corrupted); " +
                        "wiping unrecoverable DB '$databaseName' and regenerating key: ${e.message}"
                )
                appContext.deleteDatabase(databaseName)
                prefs.edit().remove(KEY_WRAPPED_DB_PASSPHRASE).commit()
                val freshMasterKey = keyStoreManager.resetMasterKey()
                return createAndPersistPassphrase(freshMasterKey)
            }
        }

        val masterKey = try {
            keyStoreManager.getOrCreateMasterKey()
        } catch (e: Exception) {
            Log.w(TAG, "Master key unavailable on first init; resetting KeyStore alias: ${e.message}")
            keyStoreManager.resetMasterKey()
        }
        return createAndPersistPassphrase(masterKey)
    }

    @SuppressLint("ApplySharedPref")
    private fun createAndPersistPassphrase(masterKey: javax.crypto.SecretKey): ByteArray {
        // Generate a fresh 256-bit (32-byte) cryptographically secure random passphrase.
        val rawPassphrase = ByteArray(PASSPHRASE_LENGTH_BYTES).also {
            SecureRandom().nextBytes(it)
        }
        val wrapped = AesGcmCrypto.encrypt(masterKey, rawPassphrase)
        val encoded = Base64.encodeToString(wrapped, Base64.NO_WRAP)
        // Use synchronous commit() so the wrapped key is durable before SQLCipher creates the DB.
        prefs.edit().putString(KEY_WRAPPED_DB_PASSPHRASE, encoded).commit()
        return rawPassphrase
    }

    companion object {
        private const val TAG = "SpendSensePassphrase"
        private const val PREFS_NAME = "spendsense_secure_keystore_bridge"
        private const val KEY_WRAPPED_DB_PASSPHRASE = "wrapped_sqlcipher_key_v1"
        private const val PASSPHRASE_LENGTH_BYTES = 32
    }
}
