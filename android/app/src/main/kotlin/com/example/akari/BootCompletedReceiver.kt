package com.example.akari

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Restarts the wake foreground service after reboot when learning cards are on.
 */
class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_LOCKED_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }

        if (!LockScreenCardStore.isEnabled(context)) {
            Log.d(TAG, "Boot: cards disabled")
            return
        }

        Log.d(TAG, "Boot: starting wake service")
        LockScreenWakeService.start(context)
    }

    companion object {
        private const val TAG = "AkariBoot"
    }
}
