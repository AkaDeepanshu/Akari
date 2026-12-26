package com.example.akari

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.app.KeyguardManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/**
 * Sticky foreground service that listens for screen wake even when the UI
 * process would otherwise be killed after leaving recents.
 *
 * Force-stop from system settings still kills everything until the user opens
 * Akari again (or the device reboots and [BootCompletedReceiver] restarts us).
 */
class LockScreenWakeService : Service() {
    private var registered = false
    private var lastEventAtMs = 0L

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_ON -> onScreenOn()
                Intent.ACTION_SCREEN_OFF -> {
                    LockScreenCardOverlay.dismiss(this@LockScreenWakeService)
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        LockScreenCardNotifier.ensureChannels(this)
        Log.d(TAG, "Service created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = LockScreenCardNotifier.buildServiceNotification(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceCompat.startForeground(
                this,
                LockScreenCardNotifier.SERVICE_NOTIFICATION_ID,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            @Suppress("DEPRECATION")
            startForeground(LockScreenCardNotifier.SERVICE_NOTIFICATION_ID, notification)
        }

        if (intent?.action == ACTION_STOP) {
            stopSelfSafely()
            return START_NOT_STICKY
        }

        if (!LockScreenCardStore.isEnabled(this)) {
            Log.d(TAG, "Cards disabled — stopping")
            stopSelfSafely()
            return START_NOT_STICKY
        }

        registerWakeReceiver()
        return START_STICKY
    }

    private fun onScreenOn() {
        if (!LockScreenCardStore.isEnabled(this)) return

        val now = System.currentTimeMillis()
        if (now - lastEventAtMs < DEBOUNCE_MS) {
            Log.d(TAG, "Debounced SCREEN_ON")
            return
        }
        lastEventAtMs = now

        val keyguard = getSystemService(KEYGUARD_SERVICE) as KeyguardManager
        Log.d(TAG, "SCREEN_ON keyguardLocked=${keyguard.isKeyguardLocked}")

        val cardJson = LockScreenCardStore.advance(this)
        if (cardJson.isNullOrBlank()) {
            Log.w(TAG, "No card payload prepared")
            return
        }

        // Primary path: custom notification + FSI Activity over the lock screen.
        val posted = LockScreenCardNotifier.showLockScreenCard(this, cardJson)
        LearningCardWidgetProvider.updateAll(this)
        Log.d(TAG, "Lock card FSI posted=$posted")
    }

    private fun registerWakeReceiver() {
        if (registered) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(receiver, filter)
        }
        registered = true
        Log.d(TAG, "Wake receiver registered")
    }

    private fun unregisterWakeReceiver() {
        if (!registered) return
        try {
            unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
        }
        registered = false
    }

    private fun stopSelfSafely() {
        unregisterWakeReceiver()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        unregisterWakeReceiver()
        super.onDestroy()
        Log.d(TAG, "Service destroyed")
    }

    companion object {
        private const val TAG = "AkariWakeService"
        private const val DEBOUNCE_MS = 1500L
        const val ACTION_STOP = "com.example.akari.action.STOP_WAKE_SERVICE"

        fun start(context: Context) {
            val intent = Intent(context, LockScreenWakeService::class.java)
            ContextCompat.startForegroundService(context, intent)
            Log.d(TAG, "start requested")
        }

        fun stop(context: Context) {
            val intent = Intent(context, LockScreenWakeService::class.java).apply {
                action = ACTION_STOP
            }
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (_: Exception) {
                context.stopService(Intent(context, LockScreenWakeService::class.java))
            }
            Log.d(TAG, "stop requested")
        }
    }
}
