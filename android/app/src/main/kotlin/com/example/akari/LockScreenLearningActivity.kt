package com.example.akari

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.View
import android.view.WindowManager
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject

/**
 * Lightweight native lock-screen card.
 *
 * Intentionally NOT a FlutterActivity — cold-starting Flutter over the keyguard
 * is slow and often appears only after unlock. This Activity uses
 * [setShowWhenLocked] and a transparent window so the system lock screen stays
 * visible behind a fixed-size floating card.
 */
class LockScreenLearningActivity : Activity() {
    private var screenOffReceiver: BroadcastReceiver? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        configureLockScreenWindow()
        super.onCreate(savedInstanceState)
        LockScreenCardNotifier.cancelCardNotification(this)
        setContentView(R.layout.activity_lock_screen_card)

        val json = intent.getStringExtra(EXTRA_CARD_JSON)
            ?: LockScreenCardStore.readCardJson(applicationContext)
        bindCard(json)

        findViewById<TextView>(R.id.card_dismiss).setOnClickListener { finish() }
        findViewById<View>(R.id.lock_root).setOnClickListener { finish() }
        findViewById<View>(R.id.card_container).setOnClickListener { /* consume */ }

        registerScreenOffReceiver()
        Log.d(TAG, "Lock card shown; keyguardLocked=${isKeyguardLocked()}")
    }

    private fun configureLockScreenWindow() {
        // Must be set before the window is shown so the card can appear over keyguard.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                setInheritShowWhenLocked(true)
            }
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }

        window.setLayout(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
        )
        // Fully clear — do not dim or replace the lock-screen wallpaper.
        window.statusBarColor = android.graphics.Color.TRANSPARENT
        window.navigationBarColor = android.graphics.Color.TRANSPARENT
        window.setBackgroundDrawableResource(android.R.color.transparent)
        setFinishOnTouchOutside(true)
    }

    private fun bindCard(rawJson: String?) {
        val meaningView = findViewById<TextView>(R.id.card_meaning)
        val expressionView = findViewById<TextView>(R.id.card_expression)
        val readingView = findViewById<TextView>(R.id.card_reading)
        val romajiView = findViewById<TextView>(R.id.card_romaji)
        val focusView = findViewById<TextView>(R.id.card_focus)
        val metaView = findViewById<TextView>(R.id.card_meta)

        if (rawJson.isNullOrBlank()) {
            meaningView.text = "No card"
            expressionView.text = "—"
            readingView.visibility = View.GONE
            romajiView.visibility = View.GONE
            focusView.visibility = View.GONE
            metaView.text = ""
            return
        }

        try {
            val json = JSONObject(rawJson)
            val meanings = json.optJSONArray("meanings") ?: JSONArray()
            val primary = if (meanings.length() > 0) meanings.optString(0) else ""
            val expression = json.optString("expression", "—")
            val reading = json.optString("reading", "")
            val romaji = json.optString("romanization", "")
            val focus = json.optString("focusCharacter", "")
            val focusRomaji = json.optString("focusRomanization", "")
            val level = json.optString("jlptLevel", "N5")
            val type = json.optString("type", "vocabulary").replaceFirstChar {
                if (it.isLowerCase()) it.titlecase() else it.toString()
            }

            meaningView.text = formatPrimaryMeaning(primary)
            expressionView.text = expression

            val showReading = reading.isNotBlank() &&
                reading.lowercase() != romaji.lowercase()
            if (showReading) {
                readingView.visibility = View.VISIBLE
                readingView.text = reading
            } else {
                readingView.visibility = View.GONE
            }

            if (romaji.isNotBlank()) {
                romajiView.visibility = View.VISIBLE
                romajiView.text = romaji
            } else {
                romajiView.visibility = View.GONE
            }

            if (focus.isNotBlank()) {
                focusView.visibility = View.VISIBLE
                focusView.text = if (focusRomaji.isNotBlank()) {
                    "Focus: $focus · $focusRomaji"
                } else {
                    "Focus: $focus"
                }
            } else {
                focusView.visibility = View.GONE
            }

            metaView.text = "$level · $type"
        } catch (e: Exception) {
            Log.e(TAG, "Failed to bind card JSON", e)
            meaningView.text = "Error"
            expressionView.text = "—"
        }
    }

    private fun formatPrimaryMeaning(raw: String): String {
        val concise = raw.split(Regex("[;,]")).firstOrNull()?.trim().orEmpty()
        if (concise.isEmpty()) return ""
        if (concise.lowercase().startsWith("to ")) return concise.lowercase()
        return concise.replaceFirstChar { it.uppercase() }
    }

    private fun isKeyguardLocked(): Boolean {
        val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return km.isKeyguardLocked
    }

    private fun registerScreenOffReceiver() {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == Intent.ACTION_SCREEN_OFF) {
                    finish()
                }
            }
        }
        screenOffReceiver = receiver
        val filter = IntentFilter(Intent.ACTION_SCREEN_OFF)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(receiver, filter)
        }
    }

    override fun onDestroy() {
        screenOffReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {
            }
        }
        screenOffReceiver = null
        super.onDestroy()
    }

    companion object {
        private const val TAG = "AkariLockCard"
        const val EXTRA_CARD_JSON = "card_json"

        fun launch(context: Context, cardJson: String): Boolean {
            return try {
                val keyguard = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                Log.d(TAG, "Launching lock card; keyguardLocked=${keyguard.isKeyguardLocked}")

                val intent = Intent(context, LockScreenLearningActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_NO_USER_ACTION,
                    )
                    putExtra(EXTRA_CARD_JSON, cardJson)
                }
                context.startActivity(intent)
                true
            } catch (e: Exception) {
                Log.w(TAG, "Failed to launch lock-screen learning Activity", e)
                false
            }
        }
    }
}
