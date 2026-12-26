package com.example.akari

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.RemoteViews

/**
 * Resizable home-screen learning card with prev/next navigation.
 */
class LearningCardWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_PREV, ACTION_NEXT -> {
                try {
                    val delta = if (intent.action == ACTION_NEXT) 1 else -1
                    LockScreenCardStore.navigate(context, delta)
                    updateAll(context)
                } catch (e: Exception) {
                    Log.e(TAG, "Widget nav failed", e)
                }
            }
            else -> super.onReceive(context, intent)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle?,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        private const val TAG = "AkariWidget"
        const val ACTION_PREV = "com.example.akari.action.WIDGET_PREV"
        const val ACTION_NEXT = "com.example.akari.action.WIDGET_NEXT"

        fun updateAll(context: Context) {
            try {
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(
                    ComponentName(context, LearningCardWidgetProvider::class.java),
                )
                if (ids.isEmpty()) return
                for (id in ids) {
                    updateWidget(context, manager, id)
                }
                Log.d(TAG, "Updated ${ids.size} widget(s)")
            } catch (e: Exception) {
                Log.e(TAG, "updateAll failed", e)
            }
        }

        fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            try {
                val json = LockScreenCardStore.readCardJson(context)
                val content = LearningCardRemoteViews.parse(json)
                val views = buildViews(context, content, appWidgetId)
                manager.updateAppWidget(appWidgetId, views)
            } catch (e: Exception) {
                Log.e(TAG, "Premium widget update failed, using fallback", e)
                try {
                    val fallback = RemoteViews(
                        context.packageName,
                        R.layout.widget_learning_card_fallback,
                    )
                    val openApp = PendingIntent.getActivity(
                        context,
                        appWidgetId,
                        Intent(context, MainActivity::class.java)
                            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    fallback.setOnClickPendingIntent(R.id.widget_fallback_root, openApp)
                    manager.updateAppWidget(appWidgetId, fallback)
                } catch (fallbackError: Exception) {
                    Log.e(TAG, "Fallback widget update also failed", fallbackError)
                }
            }
        }

        private fun buildViews(
            context: Context,
            content: LearningCardRemoteViews.CardContent,
            appWidgetId: Int,
        ): RemoteViews {
            val views = LearningCardRemoteViews.bindWidget(context.packageName, content)

            val openApp = PendingIntent.getActivity(
                context,
                appWidgetId,
                Intent(context, MainActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openApp)
            views.setOnClickPendingIntent(
                R.id.widget_prev,
                navIntent(context, appWidgetId, ACTION_PREV, 1000 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_next,
                navIntent(context, appWidgetId, ACTION_NEXT, 2000 + appWidgetId),
            )
            return views
        }

        private fun navIntent(
            context: Context,
            appWidgetId: Int,
            action: String,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, LearningCardWidgetProvider::class.java).apply {
                this.action = action
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            }
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
