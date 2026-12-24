package com.example.stepquest

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import android.Manifest
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Pont natif Android léger pour le module Exercices :
 * - Flux TYPE_ACCELEROMETER avec timestamp matériel exact (nanosecondes)
 * - Vérification de présence du capteur
 * - Désinscription garantie dans onPause() / réinscription dans onResume()
 * - Maintien de l'écran allumé (FLAG_KEEP_SCREEN_ON)
 * - Retour haptique (Vibrator) et sons système légers (ToneGenerator)
 */
class SensorBridge(private val activity: Activity) :
    SensorEventListener,
    EventChannel.StreamHandler,
    MethodChannel.MethodCallHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.stepquest/sensors_control"
        const val EVENT_CHANNEL = "com.example.stepquest/accelerometer"
        const val STEP_EVENT_CHANNEL = "com.example.stepquest/step_counter"
        private const val REQUEST_ACTIVITY_RECOGNITION = 4321
    }

    private val sensorManager =
        activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val accelerometer: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val stepCounter: Sensor? =
        sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)

    private var eventSink: EventChannel.EventSink? = null
    private var isStreamRequested = false
    private var isRegistered = false
    private var samplingDelay = SensorManager.SENSOR_DELAY_GAME
    private var stepSink: EventChannel.EventSink? = null
    private var isStepStreamRequested = false
    private var isStepRegistered = false
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var toneGenerator: ToneGenerator? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
        EventChannel(messenger, STEP_EVENT_CHANNEL).setStreamHandler(stepStreamHandler)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasAccelerometer" -> {
                result.success(accelerometer != null)
            }
            "hasStepCounter" -> {
                result.success(stepCounter != null)
            }
            "hasActivityRecognitionPermission" -> {
                result.success(hasActivityRecognitionPermission())
            }
            "requestActivityRecognitionPermission" -> {
                if (hasActivityRecognitionPermission()) {
                    result.success(true)
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.success(true)
                } else {
                    pendingPermissionResult = result
                    ActivityCompat.requestPermissions(
                        activity,
                        arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                        REQUEST_ACTIVITY_RECOGNITION
                    )
                }
            }
            "setKeepScreenOn" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                activity.runOnUiThread {
                    if (enabled) {
                        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                }
                result.success(null)
            }
            "vibrate" -> {
                val durationMs = (call.argument<Number>("durationMs")?.toLong() ?: 40L)
                    .coerceIn(10L, 1000L)
                val amplitude = (call.argument<Number>("amplitude")?.toInt() ?: 180)
                    .coerceIn(1, 255)
                triggerVibration(durationMs, amplitude)
                result.success(null)
            }
            "vibratePattern" -> {
                val timings = call.argument<List<Number>>("timings")?.map { it.toLong() }?.toLongArray()
                if (timings != null && timings.isNotEmpty()) {
                    triggerVibrationPattern(timings)
                }
                result.success(null)
            }
            "playTone" -> {
                val kind = call.argument<String>("kind") ?: "tick"
                playTone(kind)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        isStreamRequested = true
        if (arguments is Map<*, *>) {
            val rate = arguments["rate"] as? String
            samplingDelay = when (rate) {
                "fastest" -> SensorManager.SENSOR_DELAY_FASTEST
                "ui" -> SensorManager.SENSOR_DELAY_UI
                "normal" -> SensorManager.SENSOR_DELAY_NORMAL
                else -> SensorManager.SENSOR_DELAY_GAME
            }
        }
        if (accelerometer == null) {
            events?.error(
                "SENSOR_MISSING",
                "Aucun accéléromètre détecté sur cet appareil.",
                null
            )
            isStreamRequested = false
            return
        }
        registerSensorListener()
    }

    override fun onCancel(arguments: Any?) {
        isStreamRequested = false
        eventSink = null
        unregisterSensorListener()
    }

    private val stepStreamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            stepSink = events
            isStepStreamRequested = true
            if (stepCounter == null) {
                events?.error(
                    "SENSOR_MISSING",
                    "Aucun capteur de pas détecté sur cet appareil.",
                    null
                )
                isStepStreamRequested = false
                return
            }
            if (!hasActivityRecognitionPermission()) {
                events?.error(
                    "PERMISSION_DENIED",
                    "Autorisation ACTIVITY_RECOGNITION requise.",
                    null
                )
                isStepStreamRequested = false
                return
            }
            registerStepListener()
        }

        override fun onCancel(arguments: Any?) {
            isStepStreamRequested = false
            stepSink = null
            unregisterStepListener()
        }
    }

    private fun hasActivityRecognitionPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ActivityCompat.checkSelfPermission(
                activity,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == REQUEST_ACTIVITY_RECOGNITION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    fun onActivityPause() {
        // Désinscription garantie lorsque l'application passe en arrière-plan
        unregisterSensorListener()
        unregisterStepListener()
    }

    fun onActivityResume() {
        if (isStreamRequested && eventSink != null) {
            registerSensorListener()
        }
        if (isStepStreamRequested && stepSink != null) {
            registerStepListener()
        }
    }

    fun onActivityDestroy() {
        unregisterSensorListener()
        unregisterStepListener()
        isStreamRequested = false
        isStepStreamRequested = false
        eventSink = null
        stepSink = null
        pendingPermissionResult = null
        try {
            toneGenerator?.release()
        } catch (_: Throwable) {
        }
        toneGenerator = null
    }

    private fun registerSensorListener() {
        val sensor = accelerometer ?: return
        if (isRegistered) return
        sensorManager.registerListener(this, sensor, samplingDelay)
        isRegistered = true
    }

    private fun registerStepListener() {
        val sensor = stepCounter ?: return
        if (isStepRegistered) return
        sensorManager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
        isStepRegistered = true
    }

    private fun unregisterStepListener() {
        if (!isStepRegistered) return
        sensorManager.unregisterListener(this, stepCounter)
        isStepRegistered = false
    }

    private fun unregisterSensorListener() {
        if (!isRegistered) return
        sensorManager.unregisterListener(this)
        isRegistered = false
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        when (event.sensor.type) {
            Sensor.TYPE_ACCELEROMETER -> {
                val sink = eventSink ?: return
                // [timestampNs (Long exact 64-bit), x, y, z]
                sink.success(
                    listOf<Any>(
                        event.timestamp,
                        event.values[0].toDouble(),
                        event.values[1].toDouble(),
                        event.values[2].toDouble()
                    )
                )
            }
            Sensor.TYPE_STEP_COUNTER -> {
                stepSink?.success(event.values[0].toInt())
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // Aucune action requise
    }

    private fun getVibrator(): Vibrator? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = activity.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                activity.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun triggerVibration(durationMs: Long, amplitude: Int) {
        val vibrator = getVibrator() ?: return
        if (!vibrator.hasVibrator()) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (vibrator.hasAmplitudeControl()) {
                    VibrationEffect.createOneShot(durationMs, amplitude)
                } else {
                    VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
                }
                vibrator.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs)
            }
        } catch (_: Throwable) {
        }
    }

    private fun triggerVibrationPattern(timings: LongArray) {
        val vibrator = getVibrator() ?: return
        if (!vibrator.hasVibrator()) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(timings, -1))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(timings, -1)
            }
        } catch (_: Throwable) {
        }
    }

    private fun ensureToneGenerator(): ToneGenerator? {
        if (toneGenerator == null) {
            toneGenerator = try {
                ToneGenerator(AudioManager.STREAM_MUSIC, 65)
            } catch (_: Throwable) {
                null
            }
        }
        return toneGenerator
    }

    private fun playTone(kind: String) {
        val tg = ensureToneGenerator() ?: return
        try {
            when (kind) {
                "countdown" -> tg.startTone(ToneGenerator.TONE_PROP_BEEP, 110)
                "go" -> tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 220)
                "success" -> tg.startTone(ToneGenerator.TONE_PROP_ACK, 180)
                "warning" -> tg.startTone(ToneGenerator.TONE_SUP_ERROR, 180)
                "complete" -> tg.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 320)
                "bonus" -> tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 160)
                else -> tg.startTone(ToneGenerator.TONE_PROP_BEEP, 90)
            }
        } catch (_: Throwable) {
        }
    }
}
