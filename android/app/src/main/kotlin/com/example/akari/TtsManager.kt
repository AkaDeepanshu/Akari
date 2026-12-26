package com.example.akari

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Native Japanese TTS wrapper. Prefers [GOOGLE_TTS] because Samsung's default
 * engine (com.samsung.SMT) does not ship Japanese on many devices.
 */
class TtsManager(private val context: Context) {
    private var tts: TextToSpeech? = null
    private var activeEngine: String? = null
    private val ready = AtomicBoolean(false)
    private var japaneseAvailable = false
    private var missingLanguageData = false
    private var googleTtsInstalled = false
    private var speechRate = 0.88f
    private val audioManager =
        context.applicationContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    private enum class InitState { IDLE, INITIALIZING, READY, FAILED }

    private var initState = InitState.IDLE
    private val pendingCallbacks = mutableListOf<(String) -> Unit>()
    private var engineQueue = emptyList<String?>()
    private var engineQueueIndex = 0

    fun initialize(onComplete: (String) -> Unit) {
        synchronized(this) {
            pendingCallbacks.add(onComplete)
            if (initState == InitState.INITIALIZING) return
            if (initState == InitState.READY && tts != null && ready.get()) {
                flushCallbacks()
                return
            }
            initState = InitState.INITIALIZING
            ready.set(false)
            japaneseAvailable = false
            missingLanguageData = false
            engineQueue = buildEngineQueue()
            engineQueueIndex = 0
        }
        tryNextEngine()
    }

    private fun buildEngineQueue(): List<String?> {
        val installed = discoverEnginePackages()
        googleTtsInstalled = installed.contains(GOOGLE_TTS)
        Log.d(TAG, "Installed TTS engines: $installed")

        val ordered = mutableListOf<String?>()
        if (googleTtsInstalled) ordered.add(GOOGLE_TTS)
        for (pkg in installed) {
            if (pkg != GOOGLE_TTS && pkg != SAMSUNG_TTS) ordered.add(pkg)
        }
        ordered.add(null)
        return ordered.distinct()
    }

    private fun discoverEnginePackages(): List<String> {
        val intent = Intent(TextToSpeech.Engine.INTENT_ACTION_TTS_SERVICE)
        val services = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.queryIntentServices(
                intent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.queryIntentServices(
                intent,
                PackageManager.MATCH_DEFAULT_ONLY,
            )
        }
        return services.map { it.serviceInfo.packageName }.distinct()
    }

    private fun tryNextEngine() {
        if (engineQueueIndex >= engineQueue.size) {
            synchronized(this) {
                initState = InitState.FAILED
                ready.set(false)
                japaneseAvailable = false
            }
            Log.w(TAG, "No TTS engine with Japanese support (googleInstalled=$googleTtsInstalled)")
            flushCallbacks()
            return
        }

        val engine = engineQueue[engineQueueIndex++]
        Log.d(TAG, "Trying TTS engine: ${engine ?: "system-default"}")

        tts?.stop()
        tts?.shutdown()
        tts = null
        ready.set(false)

        tts = if (engine != null) {
            TextToSpeech(context.applicationContext, { status ->
                onEngineReady(status, engine)
            }, engine)
        } else {
            TextToSpeech(context.applicationContext) { status ->
                onEngineReady(status, null)
            }
        }
    }

    private fun onEngineReady(status: Int, engine: String?) {
        if (status != TextToSpeech.SUCCESS) {
            Log.w(TAG, "Engine $engine init failed status=$status")
            tryNextEngine()
            return
        }

        val engineObj = tts
        if (engineObj == null) {
            tryNextEngine()
            return
        }

        configureAudio(engineObj)

        when (val localeResult = evaluateJapanese(engineObj)) {
            LocaleResult.AVAILABLE -> {
                activeEngine = engine
                engineObj.setSpeechRate(speechRate)
                synchronized(this) {
                    initState = InitState.READY
                    ready.set(true)
                    japaneseAvailable = true
                    missingLanguageData = false
                }
                logStreamVolumes()
                Log.d(TAG, "Japanese ready via engine=${engine ?: "default"}")
                flushCallbacks()
            }
            LocaleResult.MISSING_DATA -> {
                activeEngine = engine
                synchronized(this) {
                    initState = InitState.READY
                    ready.set(true)
                    japaneseAvailable = false
                    missingLanguageData = true
                }
                Log.d(TAG, "Japanese voice data missing on engine=$engine")
                flushCallbacks()
            }
            LocaleResult.NOT_SUPPORTED -> {
                Log.d(TAG, "Engine $engine does not support Japanese")
                tryNextEngine()
            }
        }
    }

    private var speakComplete: ((Boolean, Int) -> Unit)? = null
    private var utteranceSeq = 0

    private fun configureAudio(engine: TextToSpeech) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            engine.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build(),
            )
        }
        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                Log.d(TAG, "utterance onStart id=$utteranceId")
            }

            override fun onDone(utteranceId: String?) {
                Log.d(TAG, "utterance onDone id=$utteranceId")
                val cb = speakComplete
                speakComplete = null
                cb?.invoke(true, 0)
                abandonAudioFocus()
            }

            @Deprecated("Deprecated in API")
            override fun onError(utteranceId: String?) {
                Log.e(TAG, "utterance onError id=$utteranceId")
                handleSpeakError(TextToSpeech.ERROR)
                val cb = speakComplete
                speakComplete = null
                cb?.invoke(false, TextToSpeech.ERROR)
                abandonAudioFocus()
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                Log.e(TAG, "utterance onError id=$utteranceId code=$errorCode (${errorLabel(errorCode)})")
                handleSpeakError(errorCode)
                val cb = speakComplete
                speakComplete = null
                cb?.invoke(false, errorCode)
                abandonAudioFocus()
            }
        })
    }

    /** True when an on-device Japanese voice is installed (not cloud-only). */
    private fun offlineVoiceReady(engine: TextToSpeech, locale: Locale): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val features = engineFeatures(engine, locale)
            Log.d(TAG, "TTS features for $locale: $features")
            if (features.contains("notNetwork")) {
                return true
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                features.contains("embeddedTts")
            ) {
                return true
            }
            if (features.contains("networkSynth")) {
                return false
            }
        }
        return true
    }

    private fun engineFeatures(engine: TextToSpeech, locale: Locale): Set<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return emptySet()
        @Suppress("UNCHECKED_CAST")
        return when (val raw = engine.getFeatures(locale)) {
            is Array<*> -> (raw as Array<*>).mapNotNull { it as? String }.toSet()
            is Iterable<*> -> raw.mapNotNull { it as? String }.toSet()
            else -> emptySet()
        }
    }

    private fun handleSpeakError(errorCode: Int) {
        when (errorCode) {
            TextToSpeech.ERROR_NETWORK,
            TextToSpeech.ERROR_NETWORK_TIMEOUT,
            TextToSpeech.ERROR_NOT_INSTALLED_YET,
            TextToSpeech.ERROR_SYNTHESIS,
            -> {
                japaneseAvailable = false
                missingLanguageData = true
            }
        }
    }

    private fun errorLabel(code: Int): String = when (code) {
        TextToSpeech.ERROR -> "ERROR"
        TextToSpeech.ERROR_INVALID_REQUEST -> "ERROR_INVALID_REQUEST"
        TextToSpeech.ERROR_NETWORK -> "ERROR_NETWORK (install offline Japanese voice)"
        TextToSpeech.ERROR_NETWORK_TIMEOUT -> "ERROR_NETWORK_TIMEOUT"
        TextToSpeech.ERROR_NOT_INSTALLED_YET -> "ERROR_NOT_INSTALLED_YET"
        TextToSpeech.ERROR_OUTPUT -> "ERROR_OUTPUT"
        TextToSpeech.ERROR_SERVICE -> "ERROR_SERVICE"
        TextToSpeech.ERROR_SYNTHESIS -> "ERROR_SYNTHESIS"
        else -> "error_$code"
    }

    private enum class LocaleResult { AVAILABLE, MISSING_DATA, NOT_SUPPORTED }

    private fun evaluateJapanese(engine: TextToSpeech): LocaleResult {
        val candidates = listOf(
            Locale.JAPAN,
            Locale.JAPANESE,
            Locale.forLanguageTag("ja-JP"),
        )
        var sawMissing = false
        for (locale in candidates) {
            when (engine.isLanguageAvailable(locale)) {
                TextToSpeech.LANG_AVAILABLE,
                TextToSpeech.LANG_COUNTRY_AVAILABLE,
                TextToSpeech.LANG_COUNTRY_VAR_AVAILABLE,
                -> {
                    when (val setResult = engine.setLanguage(locale)) {
                        TextToSpeech.LANG_AVAILABLE,
                        TextToSpeech.LANG_COUNTRY_AVAILABLE,
                        TextToSpeech.LANG_COUNTRY_VAR_AVAILABLE,
                        -> {
                            Log.d(TAG, "Set locale $locale")
                            return if (offlineVoiceReady(engine, locale)) {
                                LocaleResult.AVAILABLE
                            } else {
                                Log.w(TAG, "Japanese locale set but offline voice not installed")
                                LocaleResult.MISSING_DATA
                            }
                        }
                        TextToSpeech.LANG_MISSING_DATA -> sawMissing = true
                        else -> Log.w(TAG, "setLanguage($locale) failed code=$setResult")
                    }
                }
                TextToSpeech.LANG_MISSING_DATA -> sawMissing = true
            }
        }
        return if (sawMissing) LocaleResult.MISSING_DATA else LocaleResult.NOT_SUPPORTED
    }

    fun availabilityLabel(): String = when {
        !ready.get() && initState == InitState.INITIALIZING -> "unknown"
        japaneseAvailable -> "ready"
        missingLanguageData -> "missing_language"
        !googleTtsInstalled -> "needs_google_tts"
        else -> "unsupported"
    }

    fun isJapaneseAvailable(): Boolean = ready.get() && japaneseAvailable

    fun speak(text: String, onComplete: ((Boolean, Int) -> Unit)? = null) {
        val engine = tts
        if (engine == null || !ready.get() || !japaneseAvailable) {
            Log.w(
                TAG,
                "speak skipped ready=${ready.get()} jp=$japaneseAvailable label=${availabilityLabel()}",
            )
            onComplete?.invoke(false, TextToSpeech.ERROR_NOT_INSTALLED_YET)
            return
        }
        if (text.isBlank()) {
            onComplete?.invoke(false, TextToSpeech.ERROR_INVALID_REQUEST)
            return
        }

        requestAudioFocus()
        speakComplete = onComplete

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val params = Bundle().apply {
                putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_MUSIC)
                putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
            }
            val utteranceId = "${UTTERANCE_ID}_${++utteranceSeq}"
            val result = engine.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
            Log.d(
                TAG,
                "speak('$text') result=$result engine=$activeEngine " +
                    "musicVol=${audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)}/" +
                    "${audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)}",
            )
            if (result == TextToSpeech.ERROR) {
                handleSpeakError(TextToSpeech.ERROR_SYNTHESIS)
                val cb = speakComplete
                speakComplete = null
                cb?.invoke(false, TextToSpeech.ERROR_SYNTHESIS)
            }
        } else {
            @Suppress("DEPRECATION")
            val params = hashMapOf(
                TextToSpeech.Engine.KEY_PARAM_STREAM to AudioManager.STREAM_MUSIC.toString(),
            )
            @Suppress("DEPRECATION")
            engine.speak(text, TextToSpeech.QUEUE_FLUSH, params)
            onComplete?.invoke(true, 0)
        }
    }

    private fun requestAudioFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                .build()
            audioManager.requestAudioFocus(focusRequest)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK,
            )
        }
    }

    private fun abandonAudioFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // No persistent request stored — focus abandons automatically after utterance.
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
    }

    private fun logStreamVolumes() {
        Log.d(
            TAG,
            "Volumes music=${audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)}/" +
                "${audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)} " +
                "accessibility=${audioManager.getStreamVolume(AudioManager.STREAM_ACCESSIBILITY)}/" +
                "${audioManager.getStreamMaxVolume(AudioManager.STREAM_ACCESSIBILITY)}",
        )
    }

    fun stop() {
        tts?.stop()
    }

    fun setSpeechRate(rate: Float) {
        speechRate = rate.coerceIn(0.5f, 1.5f)
        tts?.setSpeechRate(speechRate)
    }

    fun openTtsSettings() {
        if (missingLanguageData || !japaneseAvailable) {
            openInstallJapaneseVoice()
            return
        }
        if (!googleTtsInstalled) {
            openGoogleTtsInstaller()
            return
        }
        val intent = Intent("com.android.settings.TTS_SETTINGS").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            context.startActivity(
                Intent(android.provider.Settings.ACTION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                },
            )
        }
    }

    /** Opens Google TTS voice download UI for Japanese offline synthesis. */
    fun openInstallJapaneseVoice() {
        val attempts = listOf(
            Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA).apply {
                setPackage(GOOGLE_TTS)
                putExtra(TextToSpeech.Engine.EXTRA_CHECK_VOICE_DATA_FOR, Locale.JAPAN.toString())
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
            Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA).apply {
                setPackage(GOOGLE_TTS)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
            Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
        )
        for (intent in attempts) {
            try {
                context.startActivity(intent)
                Log.d(TAG, "Opened voice install: ${intent.action} pkg=${intent.`package`}")
                return
            } catch (e: Exception) {
                Log.w(TAG, "Voice install intent failed", e)
            }
        }
        openGoogleTtsInstaller()
    }

    fun openGoogleTtsInstaller() {
        val market = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("market://details?id=$GOOGLE_TTS"),
        ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        try {
            context.startActivity(market)
        } catch (_: Exception) {
            context.startActivity(
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/apps/details?id=$GOOGLE_TTS"),
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) },
            )
        }
    }

    fun shutdown() {
        synchronized(this) {
            initState = InitState.IDLE
            pendingCallbacks.clear()
        }
        ready.set(false)
        japaneseAvailable = false
        missingLanguageData = false
        tts?.stop()
        tts?.shutdown()
        tts = null
        activeEngine = null
        Log.d(TAG, "TTS shutdown")
    }

    private fun flushCallbacks() {
        val label = availabilityLabel()
        val callbacks = synchronized(this) {
            val copy = pendingCallbacks.toList()
            pendingCallbacks.clear()
            copy
        }
        for (cb in callbacks) {
            cb(label)
        }
    }

    companion object {
        private const val TAG = "AkariTTS"
        private const val UTTERANCE_ID = "akari_tts"
        private const val GOOGLE_TTS = "com.google.android.tts"
        private const val SAMSUNG_TTS = "com.samsung.SMT"
    }
}
