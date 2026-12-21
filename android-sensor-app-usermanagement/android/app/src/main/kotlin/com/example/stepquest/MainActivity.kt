package com.example.stepquest

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// FlutterFragmentActivity est requis par le plugin local_auth (BiometricPrompt).
class MainActivity : FlutterFragmentActivity() {
    private var sensorBridge: SensorBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val bridge = SensorBridge(this)
        bridge.register(flutterEngine.dartExecutor.binaryMessenger)
        sensorBridge = bridge
    }

    override fun onPause() {
        sensorBridge?.onActivityPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        sensorBridge?.onActivityResume()
    }

    override fun onDestroy() {
        sensorBridge?.onActivityDestroy()
        sensorBridge = null
        super.onDestroy()
    }
}
