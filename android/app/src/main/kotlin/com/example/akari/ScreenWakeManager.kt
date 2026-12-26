package com.example.akari

import android.util.Log
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter bridge for enabling/disabling lock-screen wake cards and diagnostics.
 *
 * Actual SCREEN_ON handling lives in [LockScreenWakeService] so it continues
 * after the UI is removed from recents.
 */
class ScreenWakeManager(
    private val appContext: android.content.Context,
) : EventChannel.StreamHandler {
    private var events: EventChannel.EventSink? = null
    private var pendingItemId: String? = null

    fun setEnabled(value: Boolean) {
        if (value) {
            LockScreenWakeService.start(appContext)
        } else {
            LockScreenCardOverlay.dismiss(appContext)
            LockScreenCardNotifier.cancelCardNotification(appContext)
            LockScreenWakeService.stop(appContext)
        }
        Log.d(TAG, "setEnabled=$value")
    }

    fun isAvailable(): Boolean = true

    fun isLockScreenPresentationAvailable(): Boolean {
        return LockScreenCardNotifier.areNotificationsEnabled(appContext) &&
            LockScreenCardNotifier.canUseFullScreenIntent(appContext)
    }

    fun canDrawOverlays(): Boolean =
        LockScreenCardOverlay.canDrawOverlays(appContext)

    fun openOverlaySettings() {
        LockScreenCardOverlay.openOverlaySettings(appContext)
    }

    fun canUseFullScreenIntent(): Boolean =
        LockScreenCardNotifier.canUseFullScreenIntent(appContext)

    fun openFullScreenIntentSettings() {
        LockScreenCardNotifier.openFullScreenIntentSettings(appContext)
    }

    fun areNotificationsEnabled(): Boolean =
        LockScreenCardNotifier.areNotificationsEnabled(appContext)

    fun openNotificationSettings() {
        LockScreenCardNotifier.openNotificationSettings(appContext)
    }

    fun showLockScreenCardNow(): Boolean {
        val cardJson = LockScreenCardStore.readCardJson(appContext) ?: return false
        // Preview while unlocked: launch Activity directly.
        val launched = LockScreenLearningActivity.launch(appContext, cardJson)
        if (launched) {
            pendingItemId = LockScreenCardStore.readItemId(appContext)
        }
        return launched
    }

    fun takePendingItemId(): String? {
        val id = pendingItemId
        pendingItemId = null
        return id
    }

    fun restoreFromPrefs() {
        val enabled = LockScreenCardStore.isEnabled(appContext)
        Log.d(TAG, "restoreFromPrefs enabled=$enabled")
        setEnabled(enabled)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        this.events = events
    }

    override fun onCancel(arguments: Any?) {
        this.events = null
    }

    fun dispose() {
        events = null
    }

    companion object {
        private const val TAG = "AkariScreenWake"
        const val METHOD_CHANNEL = "com.example.akari/screen_wake"
        const val EVENT_CHANNEL = "com.example.akari/screen_wake/events"
    }
}

fun ScreenWakeManager.bindMethodChannel(channel: MethodChannel) {
    channel.setMethodCallHandler { call, result ->
        when (call.method) {
            "setEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                setEnabled(enabled)
                result.success(null)
            }
            "isAvailable" -> result.success(isAvailable())
            "isLockScreenPresentationAvailable" ->
                result.success(isLockScreenPresentationAvailable())
            "showLockScreenCard" -> result.success(showLockScreenCardNow())
            "takePendingItemId" -> result.success(takePendingItemId())
            "openOverlaySettings" -> {
                openOverlaySettings()
                result.success(null)
            }
            "canDrawOverlays" -> result.success(canDrawOverlays())
            "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
            "openFullScreenIntentSettings" -> {
                openFullScreenIntentSettings()
                result.success(null)
            }
            "areNotificationsEnabled" -> result.success(areNotificationsEnabled())
            "openNotificationSettings" -> {
                openNotificationSettings()
                result.success(null)
            }
            "requestNotificationPermission" -> {
                // Handled from MainActivity when possible; report current state.
                result.success(areNotificationsEnabled())
            }
            else -> result.notImplemented()
        }
    }
}
