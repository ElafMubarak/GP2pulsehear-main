package com.example.pulse_hear

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.pulse_hear/ble_background"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    startForegroundService(
                        Intent(this, BleBackgroundService::class.java)
                    )
                    result.success(null)
                }
                "stop" -> {
                    stopService(Intent(this, BleBackgroundService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
