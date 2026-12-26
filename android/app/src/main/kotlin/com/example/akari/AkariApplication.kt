package com.example.akari

import android.app.Application
import android.util.Log

/**
 * Owns [ScreenWakeManager] for the process lifetime so wake detection is not
 * torn down when [MainActivity] is paused/destroyed.
 */
class AkariApplication : Application() {
    lateinit var screenWakeManager: ScreenWakeManager
        private set
    lateinit var ttsManager: TtsManager
        private set

    override fun onCreate() {
        super.onCreate()
        instance = this
        screenWakeManager = ScreenWakeManager(applicationContext)
        screenWakeManager.restoreFromPrefs()
        ttsManager = TtsManager(applicationContext)
        Log.d(TAG, "AkariApplication ready")
    }

    companion object {
        private const val TAG = "AkariApp"
        lateinit var instance: AkariApplication
            private set
    }
}
