package com.example.akari

import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/**
 * Shared binder for premium notification + home-widget RemoteViews.
 */
object LearningCardRemoteViews {
    data class CardContent(
        val meaning: String,
        val secondaryMeaning: String?,
        val expression: String,
        val reading: String?,
        val romanization: String?,
        val focusLine: String?,
        val meta: String,
    )

    fun parse(cardJson: String?): CardContent {
        if (cardJson.isNullOrBlank()) {
            return CardContent(
                meaning = "Open Akari to load a card",
                secondaryMeaning = null,
                expression = "明",
                reading = "あかり",
                romanization = "akari",
                focusLine = null,
                meta = "N5 · VOCAB",
            )
        }
        return try {
            val json = JSONObject(cardJson)
            val meanings = json.optJSONArray("meanings") ?: JSONArray()
            val meaning = meanings.optString(0).ifBlank { "今日の日本語" }
            val secondary = if (meanings.length() > 1) meanings.optString(1) else null
            val expression = json.optString("expression", "—")
            val reading = json.optString("reading").ifBlank { null }
            val romaji = json.optString("romanization").ifBlank { null }
            val focus = json.optString("focusCharacter").ifBlank { null }
            val focusRomaji = json.optString("focusRomanization").ifBlank { null }
            val focusLine = when {
                focus == null -> null
                focusRomaji != null -> "Focus · $focus · $focusRomaji"
                else -> "Focus · $focus"
            }
            val type = json.optString("type", "vocab").uppercase()
            val level = json.optString("jlptLevel", "N5")
            CardContent(
                meaning = meaning,
                secondaryMeaning = secondary,
                expression = expression,
                reading = reading,
                romanization = romaji,
                focusLine = focusLine,
                meta = "$level · $type",
            )
        } catch (_: Exception) {
            CardContent("Learning card", null, "—", null, null, null, "AKARI")
        }
    }

    fun bindNotificationCollapsed(packageName: String, content: CardContent): RemoteViews {
        return RemoteViews(packageName, R.layout.notification_card_collapsed).apply {
            setTextViewText(R.id.notif_meaning, content.meaning)
            setTextViewText(R.id.notif_expression, content.expression)
            setTextViewText(R.id.notif_meta_compact, content.meta)
        }
    }

    fun bindNotificationExpanded(packageName: String, content: CardContent): RemoteViews {
        return RemoteViews(packageName, R.layout.notification_card_expanded).apply {
            setTextViewText(R.id.notif_meaning_big, content.meaning)
            setTextViewText(R.id.notif_expression_big, content.expression)
            setTextViewText(R.id.notif_meta, content.meta)
            bindOptional(R.id.notif_reading, content.reading)
            bindOptional(R.id.notif_romaji, content.romanization)
            bindOptional(R.id.notif_focus, content.focusLine)
        }
    }

    fun bindWidget(packageName: String, content: CardContent): RemoteViews {
        return RemoteViews(packageName, R.layout.widget_learning_card).apply {
            setTextViewText(R.id.widget_meaning, content.meaning)
            setTextViewText(R.id.widget_expression, content.expression)
            setTextViewText(R.id.widget_meta, content.meta)
            bindOptional(R.id.widget_reading, content.reading)
            bindOptional(R.id.widget_romaji, content.romanization)
            bindOptional(R.id.widget_focus, content.focusLine)
        }
    }

    private fun RemoteViews.bindOptional(viewId: Int, value: String?) {
        if (value.isNullOrBlank()) {
            setViewVisibility(viewId, View.GONE)
        } else {
            setViewVisibility(viewId, View.VISIBLE)
            setTextViewText(viewId, value)
        }
    }
}
