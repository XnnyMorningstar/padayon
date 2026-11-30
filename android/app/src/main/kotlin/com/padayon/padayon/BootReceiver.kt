package com.padayon.padayon

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Restarts the unlock listener after a reboot or app update, if the user had it on. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                if (Prefs.isEnabled(context)) {
                    try {
                        UnlockService.start(context)
                    } catch (_: Exception) {
                        // Some OEMs block background starts; it will restart next time the app opens.
                    }
                }
            }
        }
    }
}

/** Tiny native-side store for the on/off switch (readable at boot, before Flutter runs). */
object Prefs {
    private const val FILE = "padayon_native"
    private const val KEY_ENABLED = "enabled"

    fun isEnabled(context: Context): Boolean =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, on: Boolean) {
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit()
            .putBoolean(KEY_ENABLED, on).apply()
    }
}
