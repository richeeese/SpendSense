package com.group6.spendsense.security

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.Log
import java.security.KeyStore
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory

/**
 * Manages the hardware-backed AES-256-GCM master key inside Android KeyStore.
 *
 * Per SpendSense Security Requirements:
 * - AES-256-GCM with 128-bit authentication tag
 * - Prefers StrongBox Keymaster (API 28+) with graceful fallback to TEE hardware KeyStore
 * - Key material never leaves the Android KeyStore boundary
 */
class KeyStoreManager(
    private val keyAlias: String = DEFAULT_MASTER_KEY_ALIAS
) {
    private val keyStore: KeyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }

    @Synchronized
    fun getOrCreateMasterKey(): SecretKey {
        val existing = keyStore.getKey(keyAlias, null) as? SecretKey
        if (existing != null) return existing
        return generateMasterKey()
    }

    /**
     * Deletes any existing (possibly invalidated) KeyStore entry and generates a
     * fresh hardware-backed AES-256-GCM master key.
     */
    @Synchronized
    fun resetMasterKey(): SecretKey {
        try {
            if (keyStore.containsAlias(keyAlias)) {
                keyStore.deleteEntry(keyAlias)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed to delete existing KeyStore alias '$keyAlias': ${e.message}")
        }
        return generateMasterKey()
    }

    fun isHardwareBacked(): Boolean {
        return try {
            val key = getOrCreateMasterKey()
            val factory = SecretKeyFactory.getInstance(key.algorithm, ANDROID_KEYSTORE)
            val keyInfo = factory.getKeySpec(key, KeyInfo::class.java) as KeyInfo
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                keyInfo.securityLevel == KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT ||
                    keyInfo.securityLevel == KeyProperties.SECURITY_LEVEL_STRONGBOX
            } else {
                @Suppress("DEPRECATION")
                keyInfo.isInsideSecureHardware
            }
        } catch (e: Exception) {
            Log.w(TAG, "Unable to query KeyStore hardware backing status: ${e.message}")
            false
        }
    }

    fun encryptText(plaintext: String): String =
        AesGcmCrypto.encryptStringToBase64(getOrCreateMasterKey(), plaintext)

    fun decryptText(base64Payload: String): String =
        AesGcmCrypto.decryptStringFromBase64(getOrCreateMasterKey(), base64Payload)

    private fun generateMasterKey(): SecretKey {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            try {
                return generateKeyInternal(useStrongBox = true)
            } catch (e: Exception) {
                Log.i(TAG, "StrongBox unavailable on this device, falling back to TEE KeyStore: ${e.message}")
            }
        }
        return generateKeyInternal(useStrongBox = false)
    }

    private fun generateKeyInternal(useStrongBox: Boolean): SecretKey {
        val keyGenerator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val builder = KeyGenParameterSpec.Builder(
            keyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)

        if (useStrongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            builder.setIsStrongBoxBacked(true)
        }

        keyGenerator.init(builder.build())
        return keyGenerator.generateKey()
    }

    companion object {
        private const val TAG = "SpendSenseKeyStore"
        private const val ANDROID_KEYSTORE = "AndroidKeyStore"
        const val DEFAULT_MASTER_KEY_ALIAS = "spendsense_aes256_gcm_master_key"
    }
}
