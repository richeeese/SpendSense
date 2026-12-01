package com.group6.spendsense.telephony

import android.util.Log
import com.group6.spendsense.data.repository.SpendSenseRepository
import com.group6.spendsense.domain.model.SmsIngestionResult
import com.group6.spendsense.domain.model.TransactionSource

/**
 * Coordinates the end-to-end on-device SMS ingestion pipeline:
 * 1. Sender verification + resilient regex parsing + on-device expense classification
 * 2. Deduplication + AES-256-GCM payload encryption + SQLCipher Room atomic persistence
 * 3. Wallet balance sync + real-time budget threshold alert evaluation + EventChannel push
 *
 * Shared by both live GSM [SmsBroadcastReceiver] and the in-app SMS Simulator drawer so
 * demonstrations and benchmarks exercise the exact same production code path.
 */
class SmsIngestionPipeline(
    private val parser: SmsRegexParser,
    private val repository: SpendSenseRepository
) {
    suspend fun processIncomingSms(
        senderId: String,
        messageBody: String,
        timestamp: Long = System.currentTimeMillis(),
        source: TransactionSource = TransactionSource.SMS_AUTO,
        simSubscriptionId: Int = -1,
        receivedAtNanos: Long = System.nanoTime()
    ): SmsIngestionResult {
        return when (
            val outcome = parser.parse(
                senderId = senderId,
                rawMessage = messageBody,
                timestamp = timestamp,
                simSubscriptionId = simSubscriptionId
            )
        ) {
            is SmsParseOutcome.Ignored -> {
                val elapsedMs = (System.nanoTime() - receivedAtNanos) / 1_000_000.0
                Log.d(TAG, "Ignored SMS from '$senderId': ${outcome.reason} (${"%.2f".format(elapsedMs)} ms)")
                repository.emitSmsIgnored(senderId = senderId, reason = outcome.reason)
                SmsIngestionResult(
                    accepted = false,
                    ignoredReason = outcome.reason,
                    totalLatencyMs = elapsedMs
                )
            }
            is SmsParseOutcome.Success -> {
                val result = repository.persistParsedSmsTransaction(
                    parsed = outcome.parsed,
                    source = source,
                    pipelineStartNanos = receivedAtNanos
                )
                Log.i(
                    TAG,
                    "Ingested ${outcome.parsed.normalizedProvider} ${outcome.parsed.type} " +
                        "PHP ${outcome.parsed.amount} (${outcome.parsed.category}) in " +
                        "${"%.2f".format(result.totalLatencyMs)} ms"
                )
                result
            }
        }
    }

    companion object {
        private const val TAG = "SpendSensePipeline"
    }
}
