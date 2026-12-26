package com.example.akari

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val wakeManager = AkariApplication.instance.screenWakeManager
        val wakeMethods = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ScreenWakeManager.METHOD_CHANNEL,
        )

        wakeMethods.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestNotificationPermission" -> {
                    requestNotifications()
                    result.success(LockScreenCardNotifier.areNotificationsEnabled(this))
                }
                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    wakeManager.setEnabled(enabled)
                    result.success(null)
                }
                "isAvailable" -> result.success(wakeManager.isAvailable())
                "isLockScreenPresentationAvailable" ->
                    result.success(wakeManager.isLockScreenPresentationAvailable())
                "showLockScreenCard" -> result.success(wakeManager.showLockScreenCardNow())
                "takePendingItemId" -> result.success(wakeManager.takePendingItemId())
                "openOverlaySettings" -> {
                    wakeManager.openOverlaySettings()
                    result.success(null)
                }
                "canDrawOverlays" -> result.success(wakeManager.canDrawOverlays())
                "canUseFullScreenIntent" -> result.success(wakeManager.canUseFullScreenIntent())
                "openFullScreenIntentSettings" -> {
                    wakeManager.openFullScreenIntentSettings()
                    result.success(null)
                }
                "areNotificationsEnabled" ->
                    result.success(wakeManager.areNotificationsEnabled())
                "openNotificationSettings" -> {
                    wakeManager.openNotificationSettings()
                    result.success(null)
                }
                "updateHomeWidget" -> {
                    LearningCardWidgetProvider.updateAll(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ScreenWakeManager.EVENT_CHANNEL,
        ).setStreamHandler(wakeManager)

        bindTtsChannel(flutterEngine)
        maybeRequestNotificationsOnLaunch()
    }

    private fun bindTtsChannel(flutterEngine: FlutterEngine) {
        val tts = AkariApplication.instance.ttsManager
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TTS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    tts.initialize { status ->
                        runOnUiThread { result.success(status) }
                    }
                }
                "availability" -> result.success(tts.availabilityLabel())
                "isJapaneseAvailable" -> result.success(tts.isJapaneseAvailable())
                "speak" -> {
                    val text = call.argument<String>("text") ?: ""
                    tts.speak(text) { success, errorCode ->
                        runOnUiThread {
                            result.success(
                                mapOf(
                                    "success" to success,
                                    "errorCode" to errorCode,
                                    "availability" to tts.availabilityLabel(),
                                ),
                            )
                        }
                    }
                }
                "stop" -> {
                    tts.stop()
                    result.success(null)
                }
                "setSpeechRate" -> {
                    val rate = call.argument<Double>("rate")?.toFloat() ?: 0.88f
                    tts.setSpeechRate(rate)
                    result.success(null)
                }
                "openTtsSettings" -> {
                    tts.openTtsSettings()
                    result.success(null)
                }
                "dispose" -> {
                    tts.shutdown()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun maybeRequestNotificationsOnLaunch() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
            == PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        window.decorView.post { requestNotifications() }
    }

    private fun requestNotifications() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_POST_NOTIFICATIONS,
        )
    }

    companion object {
        private const val REQUEST_POST_NOTIFICATIONS = 1101
        const val TTS_CHANNEL = "com.example.akari/tts"
    }
}
