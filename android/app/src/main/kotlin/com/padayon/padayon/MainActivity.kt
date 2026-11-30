package com.padayon.padayon

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The regular app (home, practice, settings). Talks to Android via the "padayon/native" channel. */
class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "padayon/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStatus" -> result.success(
                        mapOf(
                            "overlay" to canDrawOverlays(),
                            "notifications" to notificationsGranted(),
                            "battery" to batteryUnrestricted(),
                            "enabled" to Prefs.isEnabled(this),
                            "running" to UnlockService.isRunning,
                        )
                    )
                    "requestOverlay" -> {
                        openSettings(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(null)
                    }
                    "requestNotifications" -> {
                        if (Build.VERSION.SDK_INT >= 33) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
                        }
                        result.success(null)
                    }
                    "requestBattery" -> {
                        openSettings(
                            Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName")
                            )
                        )
                        result.success(null)
                    }
                    "setEnabled" -> {
                        val on = call.arguments as? Boolean ?: false
                        Prefs.setEnabled(this, on)
                        if (on) UnlockService.start(this) else UnlockService.stop(this)
                        result.success(null)
                    }
                    "previewQuiz" -> {
                        startActivity(QuizActivity.intent(this))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        // If the user had it switched on but the service was killed, bring it back.
        if (Prefs.isEnabled(this) && !UnlockService.isRunning) UnlockService.start(this)
    }

    private fun canDrawOverlays(): Boolean = Settings.canDrawOverlays(this)

    private fun notificationsGranted(): Boolean =
        Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    private fun batteryUnrestricted(): Boolean {
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun openSettings(intent: Intent) {
        try {
            startActivity(intent)
        } catch (e: Exception) {
            // Some OEM builds don't expose the direct screen; fall back to the app's info page.
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
            )
        }
    }
}
