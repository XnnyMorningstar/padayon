package com.padayon.padayon

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Full-screen quiz shown right after the phone is unlocked.
 * Runs the Dart function `quizMain()` (see lib/main.dart) instead of the normal app.
 * Answering — right or wrong — calls "close", which dismisses it and returns the user
 * to whatever they were doing.
 *
 * Android does not let apps block Home/Recents. So if the user leaves by accident
 * (Home or Recents without answering or skipping), the quiz comes back ONCE with a
 * hint. Leaving a second time is treated as a skip, so the user is never trapped.
 */
class QuizActivity : FlutterActivity() {

    companion object {
        @Volatile
        var isShowing = false

        fun intent(context: Context): Intent =
            Intent(context, QuizActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS or
                    Intent.FLAG_ACTIVITY_NO_ANIMATION
            )
    }

    /** Set when Dart asks to close (answered or skipped). */
    private var closing = false

    /** The quiz has already been brought back once after an accidental Home/Recents press. */
    private var bounced = false

    private val handler = Handler(Looper.getMainLooper())

    override fun getDartEntrypointFunctionName(): String = "quizMain"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isShowing = true
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "padayon/quiz")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "close" -> {
                        closing = true
                        result.success(null)
                        finishAndRemoveTask()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Called when the user presses Home or Recents (not when the screen turns off). */
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (closing) return
        if (bounced) {
            // Second time: the user really wants to go. Treat it as a skip.
            closing = true
            finishAndRemoveTask()
            return
        }
        bounced = true
        handler.postDelayed({
            if (closing || isFinishing) return@postDelayed
            try {
                // Allowed from the background because "Display over other apps" is granted.
                startActivity(intent(this))
                Toast.makeText(
                    this,
                    "Answer the question or tap \"Skip this question\" to continue.",
                    Toast.LENGTH_LONG
                ).show()
            } catch (_: Exception) {
                closing = true
                finishAndRemoveTask()
            }
        }, 350)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        isShowing = false
        super.onDestroy()
    }
}
