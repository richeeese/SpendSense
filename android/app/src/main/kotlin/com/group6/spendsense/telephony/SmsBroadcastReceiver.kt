package com.group6.spendsense.telephony

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.util.Log
import com.group6.spendsense.SpendSenseBackend
import com.group6.spendsense.domain.model.TransactionSource
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout

/**
 * Custom Kotlin BroadcastReceiver integrated with Android's Telephony GSM subsystem.
 *
 * Responsibilities (Per SpendSense Objective 2 & Evaluation Plan):
 * - Intercepts `android.provider.Telephony.SMS_RECEIVED` broadcasts within < 2 seconds of arrival.
 * - Captures exact `System.nanoTime()` at `onReceive()` entry for End-to-End Processing Latency
 *   profiling (< 250 ms target).
 * - Reassembles multi-part GSM 7-bit 160-character SMS PDUs grouped by originating address.
 * - Extracts SIM subscription ID for dual-SIM student handsets.
 * - Executes parsing, classification, SQLCipher persistence, and OS budget alerting asynchronously
 *   off the main thread via [goAsync] + Kotlin Coroutines, functioning even when Flutter UI is closed.
 */
class SmsBroadcastReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val receivedAtNanos = System.nanoTime()
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val pdus = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (pdus.isNullOrEmpty()) return

        val simSubscriptionId = extractSimSubscriptionId(intent)

        // Group and concatenate multi-part GSM SMS segments per sender
        val groupedBodies = linkedMapOf<String, StringBuilder>()
        val senderTimestamps = mutableMapOf<String, Long>()
        for (sms in pdus) {
            val sender = sms.displayOriginatingAddress ?: sms.originatingAddress ?: continue
            val bodyPart = sms.displayMessageBody ?: sms.messageBody ?: ""
            groupedBodies.getOrPut(sender) { StringBuilder() }.append(bodyPart)
            if (!senderTimestamps.containsKey(sender)) {
                senderTimestamps[sender] = sms.timestampMillis.takeIf { it > 0L }
                    ?: System.currentTimeMillis()
            }
        }

        if (groupedBodies.isEmpty()) return

        val pendingResult = goAsync()
        val appContext = context.applicationContext

        receiverScope.launch {
            try {
                withTimeout(BROADCAST_TIMEOUT_MS) {
                    val backend = SpendSenseBackend.getInstance(appContext)
                    for ((sender, bodyBuilder) in groupedBodies) {
                        val fullBody = bodyBuilder.toString()
                        val timestamp = senderTimestamps[sender] ?: System.currentTimeMillis()
                        backend.smsIngestionPipeline.processIncomingSms(
                            senderId = sender,
                            messageBody = fullBody,
                            timestamp = timestamp,
                            source = TransactionSource.SMS_AUTO,
                            simSubscriptionId = simSubscriptionId,
                            receivedAtNanos = receivedAtNanos
                        )
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error processing intercepted GSM SMS: ${e.message}", e)
            } finally {
                pendingResult.finish()
            }
        }
    }

    private fun extractSimSubscriptionId(intent: Intent): Int {
        val candidates = listOf(
            "android.telephony.extra.SUBSCRIPTION_INDEX",
            "subscription",
            "sub_id"
        )
        for (key in candidates) {
            val value = intent.getIntExtra(key, -1)
            if (value >= 0) return value
        }
        return -1
    }

    companion object {
        private const val TAG = "SpendSenseSmsReceiver"
        private const val BROADCAST_TIMEOUT_MS = 8_000L
        private val receiverScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    }
}
