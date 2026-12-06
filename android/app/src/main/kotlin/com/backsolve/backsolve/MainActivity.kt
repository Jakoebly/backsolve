package com.backsolve.backsolve

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The Flutter activity, plus one channel for the answer haptics
 * (`AnswerHaptics` in lib/presentation/feedback/answer_feedback.dart).
 *
 * Flutter's built-in haptics go through View.performHapticFeedback, whose
 * strongest effect (LONG_PRESS, a heavy click) was still too weak on a
 * Galaxy S23 (user request, 2026-12-01). This plays a pattern on the
 * vibrator itself, with its own length and strength.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "waveform") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val timings = call.argument<List<Number>>("timings")
                val amplitudes = call.argument<List<Number>>("amplitudes")
                if (timings == null || amplitudes == null || timings.size != amplitudes.size) {
                    result.error("bad_args", "timings and amplitudes must have the same length", null)
                    return@setMethodCallHandler
                }
                result.success(playWaveform(timings, amplitudes))
            }
    }

    /**
     * Plays [timings] (ms; off, on, off, on…) at [amplitudes] (0–255) once.
     * Returns false when the device has no vibrator.
     */
    private fun playWaveform(timings: List<Number>, amplitudes: List<Number>): Boolean {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return false
        val pattern = timings.map { it.toLong() }.toLongArray()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Without amplitude control a motor plays every non-zero step at
            // its default strength.
            val levels = amplitudes.map { it.toInt().coerceIn(0, 255) }.toIntArray()
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, levels, -1))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, -1)
        }
        return true
    }

    private companion object {
        const val CHANNEL = "backsolve/haptics"
    }
}
