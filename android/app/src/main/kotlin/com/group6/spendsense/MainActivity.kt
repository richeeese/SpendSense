package com.group6.spendsense

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.group6.spendsense.bridge.FlutterBridgeHandler
import com.group6.spendsense.bridge.PermissionBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Host [FlutterActivity] wiring SpendSense's native Kotlin core to Flutter via
 * `MethodChannel` (`com.group6.spendsense/backend`) and `EventChannel` (`com.group6.spendsense/events`),
 * and handling Android runtime permissions for SMS interception and local budget alerts.
 */
class MainActivity : FlutterActivity(), PermissionBridge {

    private var bridgeHandler: FlutterBridgeHandler? = null
    private val pendingSmsPermissionCallbacks = mutableListOf<(Map<String, Any?>) -> Unit>()
    private val pendingNotificationPermissionCallbacks = mutableListOf<(Map<String, Any?>) -> Unit>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val backend = SpendSenseBackend.getInstance(applicationContext)
        bridgeHandler = FlutterBridgeHandler(
            viewModel = backend.viewModel,
            permissionBridge = this
        ).also { handler ->
            handler.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        pendingSmsPermissionCallbacks.clear()
        pendingNotificationPermissionCallbacks.clear()
        bridgeHandler?.detach()
        bridgeHandler = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        pendingSmsPermissionCallbacks.clear()
        pendingNotificationPermissionCallbacks.clear()
        super.onDestroy()
    }

    // -------------------------------------------------------------------------
    // PermissionBridge Implementation
    // -------------------------------------------------------------------------

    override fun getPermissionStatus(): Map<String, Any?> {
        val receiveSms = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECEIVE_SMS
        ) == PackageManager.PERMISSION_GRANTED

        val readSms = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED

        val notifications = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        return mapOf(
            "receiveSmsGranted" to receiveSms,
            "readSmsGranted" to readSms,
            "notificationsGranted" to notifications,
            "androidSdkInt" to Build.VERSION.SDK_INT
        )
    }

    override fun requestSmsPermissions(callback: (Map<String, Any?>) -> Unit) {
        val status = getPermissionStatus()
        if (status["receiveSmsGranted"] == true && status["readSmsGranted"] == true) {
            callback(status)
            return
        }
        val alreadyInFlight = pendingSmsPermissionCallbacks.isNotEmpty()
        pendingSmsPermissionCallbacks.add(callback)
        if (!alreadyInFlight) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.RECEIVE_SMS,
                    Manifest.permission.READ_SMS
                ),
                REQUEST_CODE_SMS_PERMISSIONS
            )
        }
    }

    override fun requestNotificationPermission(callback: (Map<String, Any?>) -> Unit) {
        val status = getPermissionStatus()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || status["notificationsGranted"] == true) {
            callback(status)
            return
        }
        val alreadyInFlight = pendingNotificationPermissionCallbacks.isNotEmpty()
        pendingNotificationPermissionCallbacks.add(callback)
        if (!alreadyInFlight) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_CODE_NOTIFICATION_PERMISSION
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            REQUEST_CODE_SMS_PERMISSIONS -> {
                val callbacks = pendingSmsPermissionCallbacks.toList()
                pendingSmsPermissionCallbacks.clear()
                val updatedStatus = getPermissionStatus()
                callbacks.forEach { it(updatedStatus) }
            }
            REQUEST_CODE_NOTIFICATION_PERMISSION -> {
                val callbacks = pendingNotificationPermissionCallbacks.toList()
                pendingNotificationPermissionCallbacks.clear()
                val updatedStatus = getPermissionStatus()
                callbacks.forEach { it(updatedStatus) }
            }
        }
    }

    companion object {
        private const val REQUEST_CODE_SMS_PERMISSIONS = 6010
        private const val REQUEST_CODE_NOTIFICATION_PERMISSION = 6011
    }
}
