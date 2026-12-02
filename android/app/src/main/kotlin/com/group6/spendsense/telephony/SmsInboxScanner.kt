package com.group6.spendsense.telephony

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.Telephony
import android.util.Log
import androidx.core.content.ContextCompat
import com.group6.spendsense.data.repository.SpendSenseRepository
import com.group6.spendsense.domain.model.InboxImportResult
import com.group6.spendsense.domain.model.TransactionSource

/**
 * Privacy-preserving, user-initiated historical SMS inbox scanner.
 *
 * Security & Privacy Guarantees:
 * - Runs ONLY when explicitly invoked by the user (never automatically on app startup).
 * - Operates 100% locally via Android's [Telephony.Sms.Inbox.CONTENT_URI] with zero network usage.
 * - Immediately discards non-financial/personal SMS in RAM via [SmsSenderRegistry.resolve] —
 *   personal messages are never persisted, logged, or emitted over Platform Channels.
 * - Processes messages chronologically (`DATE ASC`) so wallet balances reconcile to the latest
 *   authoritative receipt, while suppressing per-message OS budget alert notifications.
 */
class SmsInboxScanner(
    private val appContext: Context,
    private val parser: SmsRegexParser,
    private val repository: SpendSenseRepository
) {
    suspend fun scanAndImport(
        lookbackDays: Int = DEFAULT_LOOKBACK_DAYS,
        maxMessages: Int = DEFAULT_MAX_MESSAGES
    ): InboxImportResult {
        val granted = ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            throw SecurityException("READ_SMS permission is required to import historical SMS receipts.")
        }

        val safeDays = lookbackDays.coerceIn(1, MAX_LOOKBACK_DAYS)
        val safeMax = maxMessages.coerceIn(1, MAX_MESSAGES_CAP)
        val startNanos = System.nanoTime()
        val cutoffMillis = System.currentTimeMillis() - (safeDays.toLong() * MILLIS_PER_DAY)

        repository.ensureDefaultWalletsSeeded()

        val projection = arrayOf(
            Telephony.Sms.ADDRESS,
            Telephony.Sms.BODY,
            Telephony.Sms.DATE,
            Telephony.Sms.SUBSCRIPTION_ID
        )

        var scannedCount = 0
        var importedCount = 0
        var duplicateCount = 0
        var ignoredCount = 0

        val cursor = appContext.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            projection,
            "${Telephony.Sms.DATE} >= ?",
            arrayOf(cutoffMillis.toString()),
            "${Telephony.Sms.DATE} ASC"
        )

        cursor?.use { c ->
            val addressIdx = c.getColumnIndex(Telephony.Sms.ADDRESS)
            val bodyIdx = c.getColumnIndex(Telephony.Sms.BODY)
            val dateIdx = c.getColumnIndex(Telephony.Sms.DATE)
            val subIdx = c.getColumnIndex(Telephony.Sms.SUBSCRIPTION_ID)

            while (c.moveToNext() && scannedCount < safeMax) {
                scannedCount++

                val sender = if (addressIdx >= 0) c.getString(addressIdx).orEmpty() else ""
                val body = if (bodyIdx >= 0) c.getString(bodyIdx).orEmpty() else ""

                // Privacy gate: drop personal/non-financial SMS immediately in RAM.
                if (SmsSenderRegistry.resolve(sender, body) == null) {
                    ignoredCount++
                    continue
                }

                val timestamp = if (dateIdx >= 0 && !c.isNull(dateIdx)) {
                    c.getLong(dateIdx).takeIf { it > 0L } ?: System.currentTimeMillis()
                } else {
                    System.currentTimeMillis()
                }
                val simSubId = if (subIdx >= 0 && !c.isNull(subIdx)) c.getInt(subIdx) else -1

                val msgStartNanos = System.nanoTime()
                when (
                    val outcome = parser.parse(
                        senderId = sender,
                        rawMessage = body,
                        timestamp = timestamp,
                        simSubscriptionId = simSubId
                    )
                ) {
                    is SmsParseOutcome.Ignored -> {
                        ignoredCount++
                    }
                    is SmsParseOutcome.Success -> {
                        val persistResult = repository.persistParsedSmsTransaction(
                            parsed = outcome.parsed,
                            source = TransactionSource.SMS_INBOX_IMPORT,
                            pipelineStartNanos = msgStartNanos,
                            suppressAlerts = true,
                            suppressEvents = true
                        )
                        if (persistResult.accepted) {
                            importedCount++
                        } else if (persistResult.isDuplicate) {
                            duplicateCount++
                        } else {
                            ignoredCount++
                        }
                    }
                }
            }
        }

        val durationMs = (System.nanoTime() - startNanos) / 1_000_000.0
        val result = InboxImportResult(
            scannedCount = scannedCount,
            importedCount = importedCount,
            duplicateCount = duplicateCount,
            ignoredCount = ignoredCount,
            durationMs = durationMs,
            lookbackDays = safeDays
        )

        Log.i(
            TAG,
            "Inbox import complete (${safeDays}d): scanned=$scannedCount, " +
                "imported=$importedCount, duplicates=$duplicateCount, ignored=$ignoredCount " +
                "in ${"%.1f".format(durationMs)} ms"
        )
        repository.emitInboxImportCompleted(result)
        return result
    }

    companion object {
        private const val TAG = "SpendSenseInboxImport"
        private const val MILLIS_PER_DAY = 86_400_000L
        const val DEFAULT_LOOKBACK_DAYS = 30
        const val MAX_LOOKBACK_DAYS = 365
        const val DEFAULT_MAX_MESSAGES = 500
        const val MAX_MESSAGES_CAP = 2000
    }
}
