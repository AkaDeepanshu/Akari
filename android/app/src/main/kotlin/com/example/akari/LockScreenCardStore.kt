package com.example.akari

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Reads Flutter-prepared lock-screen card payload(s) from SharedPreferences.
 *
 * Flutter `shared_preferences` stores values under the
 * `FlutterSharedPreferences` file with a `flutter.` key prefix.
 */
object LockScreenCardStore {
    private const val PREFS = "FlutterSharedPreferences"
    private const val CARD_KEY = "flutter.lock_screen_card_json"
    private const val QUEUE_KEY = "flutter.lock_screen_card_queue_json"
    private const val INDEX_KEY = "flutter.lock_screen_card_index"
    private const val ENABLED_KEY = "flutter.lock_screen_cards_enabled"

    data class PreviewLines(
        val title: String,
        val subtitle: String,
        val body: String,
    )

    fun isEnabled(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains(ENABLED_KEY)) return true
        // Flutter may store bools as Boolean, or rarely other types after migrations.
        return when (val raw = prefs.all[ENABLED_KEY]) {
            is Boolean -> raw
            is Number -> raw.toInt() != 0
            is String -> raw.equals("true", ignoreCase = true) || raw == "1"
            else -> true
        }
    }

    fun readCardJson(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val cached = prefs.getString(CARD_KEY, null)
        if (!cached.isNullOrBlank()) return cached
        return readAtIndex(context, readIndex(prefs))
    }

    /** Advance to the next card in the rotation (lock-screen wake). */
    fun advance(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val queue = loadQueue(prefs) ?: return prefs.getString(CARD_KEY, null)
        if (queue.length() == 0) return null

        val nextIndex = (readIndex(prefs) + 1) % queue.length()
        return persistIndexAndCard(prefs, queue, nextIndex)
    }

    /** Widget prev/next — does not wrap backwards into duplicate wakes. */
    fun navigate(context: Context, delta: Int): String? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val queue = loadQueue(prefs) ?: return prefs.getString(CARD_KEY, null)
        if (queue.length() == 0) return null

        val size = queue.length()
        val nextIndex = ((readIndex(prefs) + delta) % size + size) % size
        return persistIndexAndCard(prefs, queue, nextIndex)
    }

    /** @deprecated Use [advance] — kept for call-site clarity. */
    fun consumeNextCardJson(context: Context): String? = advance(context)

    fun readItemId(context: Context): String? {
        val json = readCardJson(context) ?: return null
        return try {
            JSONObject(json).optString("id").ifBlank { null }
        } catch (_: Exception) {
            null
        }
    }

    fun previewLines(cardJson: String): PreviewLines {
        return try {
            val json = JSONObject(cardJson)
            val meanings = json.optJSONArray("meanings") ?: JSONArray()
            val meaning = if (meanings.length() > 0) meanings.optString(0) else "今日の日本語"
            val expression = json.optString("expression", "")
            val reading = json.optString("reading", "")
            val romaji = json.optString("romanization", "")
            val body = buildString {
                append(expression)
                if (reading.isNotBlank()) append('\n').append(reading)
                if (romaji.isNotBlank()) append('\n').append(romaji)
            }
            PreviewLines(
                title = "今日の日本語",
                subtitle = "$meaning · $expression",
                body = "$meaning\n$body",
            )
        } catch (_: Exception) {
            PreviewLines("今日の日本語", "Learning card", "今日の日本語")
        }
    }

    private fun loadQueue(prefs: android.content.SharedPreferences): JSONArray? {
        val queueRaw = prefs.getString(QUEUE_KEY, null) ?: return null
        return try {
            val array = JSONArray(queueRaw)
            if (array.length() == 0) null else array
        } catch (_: Exception) {
            null
        }
    }

    private fun readIndex(prefs: android.content.SharedPreferences): Int {
        if (!prefs.contains(INDEX_KEY)) return 0
        // Flutter shared_preferences may store Dart ints as Long on Android.
        return when (val raw = prefs.all[INDEX_KEY]) {
            is Int -> raw.coerceAtLeast(0)
            is Long -> raw.toInt().coerceAtLeast(0)
            is String -> raw.toIntOrNull()?.coerceAtLeast(0) ?: 0
            else -> 0
        }
    }

    private fun readAtIndex(context: Context, index: Int): String? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val queue = loadQueue(prefs) ?: return null
        if (queue.length() == 0) return null
        val safe = index.coerceIn(0, queue.length() - 1)
        return queue.getJSONObject(safe).toString()
    }

    private fun persistIndexAndCard(
        prefs: android.content.SharedPreferences,
        queue: JSONArray,
        index: Int,
    ): String {
        val card = queue.getJSONObject(index).toString()
        prefs.edit()
            .putInt(INDEX_KEY, index)
            .putString(CARD_KEY, card)
            .apply()
        return card
    }
}
