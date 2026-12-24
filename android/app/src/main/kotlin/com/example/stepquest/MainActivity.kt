package com.example.stepquest

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var sensorBridge: SensorBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SensorBridge(this).apply {
            register(flutterEngine.dartExecutor.binaryMessenger)
            sensorBridge = this
        }
    }

    override fun onPause() {
        sensorBridge?.onActivityPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        sensorBridge?.onActivityResume()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        sensorBridge?.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        sensorBridge?.onActivityDestroy()
        sensorBridge = null
        super.onDestroy()
    }
}
