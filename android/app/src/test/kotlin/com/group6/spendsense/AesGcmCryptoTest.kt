package com.group6.spendsense

import com.group6.spendsense.security.AesGcmCrypto
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test
import javax.crypto.AEADBadTagException
import javax.crypto.KeyGenerator

/**
 * Verifies AES-256-GCM authenticated encryption (12-byte random IV + 128-bit GCM auth tag)
 * used for KeyStore key wrapping and raw SMS payload encryption.
 */
class AesGcmCryptoTest {

    private fun generateTestAes256Key() = KeyGenerator.getInstance("AES").apply {
        init(256)
    }.generateKey()

    @Test
    fun encryptAndDecryptRoundTripSucceedsWithUniqueIvs() {
        val key = generateTestAes256Key()
        val smsPayload = "You have paid PHP 185.00 to JOLLIBEE ALANGILAN via GCash. Ref. No. 901234567801."

        val encrypted1 = AesGcmCrypto.encrypt(key, smsPayload.toByteArray(Charsets.UTF_8))
        val encrypted2 = AesGcmCrypto.encrypt(key, smsPayload.toByteArray(Charsets.UTF_8))

        // Semantic security: same plaintext produces different ciphertexts due to random 12-byte IV
        assertFalse(encrypted1.contentEquals(encrypted2))

        val decrypted1 = String(AesGcmCrypto.decrypt(key, encrypted1), Charsets.UTF_8)
        val decrypted2 = String(AesGcmCrypto.decrypt(key, encrypted2), Charsets.UTF_8)
        assertEquals(smsPayload, decrypted1)
        assertEquals(smsPayload, decrypted2)
    }

    @Test(expected = AEADBadTagException::class)
    fun tamperedCiphertextFails128BitGcmAuthenticationTag() {
        val key = generateTestAes256Key()
        val original = "Sensitive student financial ledger entry".toByteArray(Charsets.UTF_8)
        val encrypted = AesGcmCrypto.encrypt(key, original)

        // Flip a bit in the ciphertext / auth tag
        val tampered = encrypted.copyOf()
        tampered[tampered.lastIndex] = (tampered[tampered.lastIndex].toInt() xor 0xFF).toByte()

        AesGcmCrypto.decrypt(key, tampered)
    }

    @Test
    fun stringBase64HelperRoundTripMatchesBytes() {
        val key = generateTestAes256Key()
        val rawPassphrase = ByteArray(32) { it.toByte() }
        val wrapped = AesGcmCrypto.encrypt(key, rawPassphrase)
        val unwrapped = AesGcmCrypto.decrypt(key, wrapped)
        assertArrayEquals(rawPassphrase, unwrapped)
    }
}
