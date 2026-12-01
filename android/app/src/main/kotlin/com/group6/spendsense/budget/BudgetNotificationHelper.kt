package com.group6.spendsense.budget

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.group6.spendsense.domain.model.BudgetAlertSeverity
import com.group6.spendsense.domain.model.BudgetStatus
import java.util.Locale

/**
 * Dispatches 100% offline local Android OS notifications when a student's spending
 * crosses a budget envelope's WARNING (default 80%) or EXCEEDED (100%) threshold.
 */
class BudgetNotificationHelper(private val context: Context) {

    private val appContext = context.applicationContext

    init {
        ensureNotificationChannel()
    }

    fun ensureNotificationChannel() {
        val manager = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Offline real-time alerts when allowance or category budgets approach or exceed their limits."
        }
        manager.createNotificationChannel(channel)
    }

    fun notifyBudgetAlert(status: BudgetStatus) {
        if (status.severity == BudgetAlertSeverity.OK) return
        if (!canPostNotifications()) {
            Log.d(TAG, "Skipping OS budget notification: POST_NOTIFICATIONS permission not granted.")
            return
        }

        val percentStr = String.format(Locale.US, "%.0f%%", status.utilizationPercent)
        val spentStr = String.format(Locale.US, "₱%,.2f", status.spentAmount)
        val limitStr = String.format(Locale.US, "₱%,.2f", status.budget.limitAmount)

        val (title, message) = when (status.severity) {
            BudgetAlertSeverity.EXCEEDED -> {
                "Budget Exceeded: ${status.budget.name}" to
                    "You have spent $spentStr of your $limitStr ${status.budget.period.name.lowercase()} limit ($percentStr)."
            }
            BudgetAlertSeverity.WARNING -> {
                "Budget Warning: ${status.budget.name}" to
                    "You have reached $percentStr ($spentStr / $limitStr) of your ${status.budget.period.name.lowercase()} budget."
            }
            BudgetAlertSeverity.OK -> return
        }

        val notification = NotificationCompat.Builder(appContext, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle(title)
            .setContentText(message)
            .setStyle(NotificationCompat.BigTextStyle().bigText(message))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build()

        val notificationId = NOTIFICATION_ID_BASE + status.budget.id.toInt()
        try {
            NotificationManagerCompat.from(appContext).notify(notificationId, notification)
        } catch (se: SecurityException) {
            Log.w(TAG, "Unable to post budget notification: ${se.message}")
        }
    }

    fun canPostNotifications(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                appContext,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    companion object {
        private const val TAG = "SpendSenseNotify"
        const val CHANNEL_ID = "spendsense_budget_alerts"
        private const val CHANNEL_NAME = "SpendSense Budget Alerts"
        private const val NOTIFICATION_ID_BASE = 6000
    }
}
