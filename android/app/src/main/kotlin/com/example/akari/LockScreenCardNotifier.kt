package com.example.akari

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Posts a high-priority full-screen intent that launches
 * [LockScreenLearningActivity] over the keyguard, with a premium custom
 * notification card as the shade / lock-screen companion UI.
 */
object LockScreenCardNotifier {
    private const val TAG = "AkariLockNotify"

    const val SERVICE_CHANNEL_ID = "akari_wake_service"
    const val CARD_CHANNEL_ID = "akari_lock_card"
    const val SERVICE_NOTIFICATION_ID = 2001
    const val CARD_NOTIFICATION_ID = 2002

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)

        manager.createNotificationChannel(
            NotificationChannel(
                SERVICE_CHANNEL_ID,
                "Learning card service",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Keeps wake detection running so cards can appear on the lock screen"
                setShowBadge(false)
            },
        )

        manager.createNotificationChannel(
            NotificationChannel(
                CARD_CHANNEL_ID,
                "Lock screen learning cards",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Shows a Japanese learning card when the screen wakes"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(false)
                enableVibration(false)
                setSound(null, null)
            },
        )
    }

    fun buildServiceNotification(context: Context): Notification {
        ensureChannels(context)
        val openApp = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(context, SERVICE_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("Akari is watching for wake")
            .setContentText("Learning cards ready on lock screen")
            .setColor(0xFF2FE0C0.toInt())
            .setOngoing(true)
            .setContentIntent(openApp)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .build()
    }

    fun showLockScreenCard(context: Context, cardJson: String): Boolean {
        ensureChannels(context)

        val launch = Intent(context, LockScreenLearningActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_NO_USER_ACTION,
            )
            putExtra(LockScreenLearningActivity.EXTRA_CARD_JSON, cardJson)
        }

        val fullScreen = PendingIntent.getActivity(
            context,
            1,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val content = LearningCardRemoteViews.parse(cardJson)
        val collapsed = LearningCardRemoteViews.bindNotificationCollapsed(
            context.packageName,
            content,
        )
        val expanded = LearningCardRemoteViews.bindNotificationExpanded(
            context.packageName,
            content,
        )

        val notification = NotificationCompat.Builder(context, CARD_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(0xFF2FE0C0.toInt())
            .setContentTitle(content.meaning)
            .setContentText("${content.expression} · ${content.meta}")
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(collapsed)
            .setCustomBigContentView(expanded)
            .setCustomHeadsUpContentView(collapsed)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setFullScreenIntent(fullScreen, true)
            .setContentIntent(fullScreen)
            .setAutoCancel(true)
            .setTimeoutAfter(20_000)
            .build()

        return try {
            NotificationManagerCompat.from(context).notify(CARD_NOTIFICATION_ID, notification)
            // Keep FSI Activity path for immediate lock-screen card.
            LockScreenLearningActivity.launch(context, cardJson)
            LearningCardWidgetProvider.updateAll(context)
            Log.d(TAG, "Custom notification + FSI posted")
            true
        } catch (e: SecurityException) {
            Log.e(TAG, "Missing notification permission", e)
            false
        } catch (e: Exception) {
            Log.e(TAG, "Failed to post lock-screen card", e)
            false
        }
    }

    fun cancelCardNotification(context: Context) {
        NotificationManagerCompat.from(context).cancel(CARD_NOTIFICATION_ID)
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = context.getSystemService(NotificationManager::class.java)
        return manager.canUseFullScreenIntent()
    }

    fun openFullScreenIntentSettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return
        val intent = Intent(android.provider.Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
            data = android.net.Uri.parse("package:${context.packageName}")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, context.packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(fallback)
        }
    }

    fun areNotificationsEnabled(context: Context): Boolean {
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun openNotificationSettings(context: Context) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, context.packageName)
            }
        } else {
            Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = android.net.Uri.parse("package:${context.packageName}")
            }
        }.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }
}
