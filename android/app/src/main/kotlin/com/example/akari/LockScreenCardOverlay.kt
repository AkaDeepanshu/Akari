package com.example.akari

import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject

/**
 * Shows a fixed-size learning card over the lock screen using a system overlay.
 *
 * Background [Activity] starts are blocked on modern Android while the app is not
 * visible, so the card often only appeared after unlock. Overlay windows with
 * [WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED] are the supported way for a
 * normal app to draw above the keyguard once the user grants
 * "Display over other apps".
 */
object LockScreenCardOverlay {
    private const val TAG = "AkariLockOverlay"

    @Volatile
    private var overlayView: View? = null

    fun canDrawOverlays(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    fun openOverlaySettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val intent = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:${context.packageName}"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    fun show(context: Context, cardJson: String): Boolean {
        if (!canDrawOverlays(context)) {
            Log.w(TAG, "Overlay permission not granted")
            return false
        }

        val appContext = context.applicationContext
        val wm = appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager

        dismiss(appContext)

        val view = LayoutInflater.from(appContext)
            .inflate(R.layout.activity_lock_screen_card, null)
        bindCard(view, cardJson)

        view.findViewById<TextView>(R.id.card_dismiss).setOnClickListener {
            dismiss(appContext)
        }
        view.findViewById<View>(R.id.lock_root).setOnClickListener {
            dismiss(appContext)
        }
        view.findViewById<View>(R.id.card_container).setOnClickListener { /* consume */ }

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val flags = (WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
            or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            or WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
            or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
            or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            flags,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            // Do not dim or replace the lock-screen background.
            dimAmount = 0f
            format = PixelFormat.TRANSLUCENT
        }

        return try {
            wm.addView(view, params)
            overlayView = view
            Log.d(TAG, "Overlay card shown")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to show overlay card", e)
            false
        }
    }

    fun dismiss(context: Context) {
        val view = overlayView ?: return
        overlayView = null
        try {
            val wm = context.applicationContext
                .getSystemService(Context.WINDOW_SERVICE) as WindowManager
            wm.removeView(view)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to remove overlay", e)
        }
    }

    private fun bindCard(root: View, rawJson: String) {
        val meaningView = root.findViewById<TextView>(R.id.card_meaning)
        val expressionView = root.findViewById<TextView>(R.id.card_expression)
        val readingView = root.findViewById<TextView>(R.id.card_reading)
        val romajiView = root.findViewById<TextView>(R.id.card_romaji)
        val focusView = root.findViewById<TextView>(R.id.card_focus)
        val metaView = root.findViewById<TextView>(R.id.card_meta)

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
            readingView.visibility = if (showReading) View.VISIBLE else View.GONE
            if (showReading) readingView.text = reading

            romajiView.visibility = if (romaji.isNotBlank()) View.VISIBLE else View.GONE
            if (romaji.isNotBlank()) romajiView.text = romaji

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
            Log.e(TAG, "bind failed", e)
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

    fun dp(context: Context, value: Float): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value,
            context.resources.displayMetrics,
        ).toInt()
    }
}
