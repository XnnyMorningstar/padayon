package com.padayon.padayon

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.provider.Settings

/**
 * Foreground service that waits for ACTION_USER_PRESENT (sent by Android the moment the
 * user gets past the lock screen) and then opens the quiz.
 *
 * ACTION_USER_PRESENT can't be declared in the manifest on Android 8+, so it has to be
 * registered at runtime by something that stays alive — this service.
 */
class UnlockService : Service() {

    companion object {
        @Volatile
        var isRunning = false

        private const val SERVICE_CHANNEL = "padayon_service"
        private const val QUIZ_CHANNEL = "padayon_quiz"
        private const val SERVICE_NOTIFICATION_ID = 7
        private const val QUIZ_NOTIFICATION_ID = 8
        /** Ignore unlocks that come within this window of the previous quiz (double unlock events). */
        private const val DEBOUNCE_MS = 3_000L

        fun start(context: Context) {
            val i = Intent(context, UnlockService::class.java)
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(i) else context.startService(i)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, UnlockService::class.java))
        }
    }

    private var lastLaunch = 0L

    private val unlockReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_USER_PRESENT) onUnlocked()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createChannels()
        val notification = serviceNotification()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(
                SERVICE_NOTIFICATION_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(SERVICE_NOTIFICATION_ID, notification)
        }

        val filter = IntentFilter(Intent.ACTION_USER_PRESENT)
        if (Build.VERSION.SDK_INT >= 33) {
            // USER_PRESENT is a protected system broadcast, so exporting is harmless.
            registerReceiver(unlockReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(unlockReceiver, filter)
        }
        isRunning = true
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!Prefs.isEnabled(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        try {
            unregisterReceiver(unlockReceiver)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    private fun onUnlocked() {
        if (!Prefs.isEnabled(this) || QuizActivity.isShowing) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastLaunch < DEBOUNCE_MS) return
        lastLaunch = now

        // With "Display over other apps" granted, Android lets us open the quiz directly.
        if (Settings.canDrawOverlays(this)) {
            try {
                startActivity(QuizActivity.intent(this))
                return
            } catch (_: Exception) {
                // fall through to notification
            }
        }
        // Without it, the best we're allowed to do is a high-priority notification.
        postQuizNotification()
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(SERVICE_CHANNEL, "PADAYON reviewer running", NotificationManager.IMPORTANCE_MIN)
                .apply { description = "Keeps the unlock quiz active." ; setShowBadge(false) }
        )
        nm.createNotificationChannel(
            NotificationChannel(QUIZ_CHANNEL, "Unlock quiz", NotificationManager.IMPORTANCE_HIGH)
                .apply { description = "Shown when the quiz can't open by itself." }
        )
    }

    private fun builder(channel: String): Notification.Builder =
        if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channel)
        else @Suppress("DEPRECATION") Notification.Builder(this)

    private fun serviceNotification(): Notification {
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return builder(SERVICE_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_padayon)
            .setContentTitle("PADAYON is your CSC Reviewer")
            .setContentText("A quiz will appear each time you unlock your phone.")
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    private fun postQuizNotification() {
        val pi = PendingIntent.getActivity(
            this, 1, QuizActivity.intent(this),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val n = builder(QUIZ_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_padayon)
            .setContentTitle("Padayon! Your CSC question is ready")
            .setContentText("Tap to answer today's review question.")
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build()
        getSystemService(NotificationManager::class.java).notify(QUIZ_NOTIFICATION_ID, n)
    }
}
