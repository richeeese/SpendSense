package com.group6.spendsense.security

import android.content.Context
import android.util.Base64
import java.security.SecureRandom

/**
 * Generates and protects the 256-bit SQLCipher database passphrase using the
 * hardware-backed Android KeyStore AES-256-GCM master key.
 *
 * The raw 32-byte key is never stored in plaintext anywhere on disk; only the
 * AES-256-GCM wrapped ciphertext (with 12-byte IV + 128-bit auth tag) is persisted
 * in private app SharedPreferences.
 */
class DatabasePassphraseProvider(
    context: Context,
    private val keyStoreManager: KeyStoreManager
) {
    private val prefs = context.applicationContext.getSharedPreferences(
        PREFS_NAME,
        Context.MODE_PRIVATE
    )

    @Synchronized
    fun getOrCreatePassphrase(): ByteArray {
        val masterKey = keyStoreManager.getOrCreateMasterKey()
        val wrappedBase64 = prefs.getString(KEY_WRAPPED_DB_PASSPHRASE, null)

        if (wrappedBase64 != null) {
            val wrappedBytes = Base64.decode(wrappedBase64, Base64.NO_WRAP)
            return AesGcmCrypto.decrypt(masterKey, wrappedBytes)
        }

        // Generate a fresh 256-bit (32-byte) cryptographically secure random passphrase.
        val rawPassphrase = ByteArray(PASSPHRASE_LENGTH_BYTES).also {
            SecureRandom().nextBytes(it)
        }
        val wrapped = AesGcmCrypto.encrypt(masterKey, rawPassphrase)
        val encoded = Base64.encodeToString(wrapped, Base64.NO_WRAP)
        prefs.edit().putString(KEY_WRAPPED_DB_PASSPHRASE, encoded).apply()
        return rawPassphrase
    }

    companion object {
        private const val PREFS_NAME = "spendsense_secure_keystore_bridge"
        private const val KEY_WRAPPED_DB_PASSPHRASE = "wrapped_sqlcipher_key_v1"
        private const val PASSPHRASE_LENGTH_BYTES = 32
    }
}
