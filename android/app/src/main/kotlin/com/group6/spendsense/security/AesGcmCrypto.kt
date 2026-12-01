package com.group6.spendsense.security

import java.security.SecureRandom
import java.util.Base64
import javax.crypto.Cipher
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * AES-256-GCM authenticated encryption utility with 12-byte IV and 128-bit authentication tag.
 *
 * Works seamlessly with both hardware-backed Android KeyStore SecretKeys (where [SecretKey.getEncoded]
 * is null and KeyStore enforces internal random IV generation) and software AES-256 SecretKeys
 * (used in JVM unit tests).
 *
 * Wire format: `[12-byte IV] || [ciphertext + 16-byte GCM auth tag]`.
 */
object AesGcmCrypto {
    const val TRANSFORMATION = "AES/GCM/NoPadding"
    const val GCM_IV_LENGTH_BYTES = 12
    const val GCM_TAG_LENGTH_BITS = 128

    private val secureRandom = SecureRandom()

    fun encrypt(secretKey: SecretKey, plaintext: ByteArray): ByteArray {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        val iv: ByteArray
        if (secretKey.encoded == null) {
            // Android KeyStore key with randomizedEncryptionRequired = true generates its own IV.
            cipher.init(Cipher.ENCRYPT_MODE, secretKey)
            iv = cipher.iv
        } else {
            iv = ByteArray(GCM_IV_LENGTH_BYTES).also { secureRandom.nextBytes(it) }
            cipher.init(Cipher.ENCRYPT_MODE, secretKey, GCMParameterSpec(GCM_TAG_LENGTH_BITS, iv))
        }
        val ciphertext = cipher.doFinal(plaintext)
        return ByteArray(iv.size + ciphertext.size).apply {
            System.arraycopy(iv, 0, this, 0, iv.size)
            System.arraycopy(ciphertext, 0, this, iv.size, ciphertext.size)
        }
    }

    fun decrypt(secretKey: SecretKey, ivAndCiphertext: ByteArray): ByteArray {
        require(ivAndCiphertext.size > GCM_IV_LENGTH_BYTES) {
            "Invalid AES-GCM payload: shorter than IV length"
        }
        val iv = ivAndCiphertext.copyOfRange(0, GCM_IV_LENGTH_BYTES)
        val ciphertext = ivAndCiphertext.copyOfRange(GCM_IV_LENGTH_BYTES, ivAndCiphertext.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, secretKey, GCMParameterSpec(GCM_TAG_LENGTH_BITS, iv))
        return cipher.doFinal(ciphertext)
    }

    fun encryptStringToBase64(secretKey: SecretKey, plaintext: String): String {
        val encrypted = encrypt(secretKey, plaintext.toByteArray(Charsets.UTF_8))
        return Base64.getEncoder().encodeToString(encrypted)
    }

    fun decryptStringFromBase64(secretKey: SecretKey, encoded: String): String {
        val decoded = Base64.getDecoder().decode(encoded)
        val plaintext = decrypt(secretKey, decoded)
        return String(plaintext, Charsets.UTF_8)
    }
}
