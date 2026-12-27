package com.mismetas

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // El modo enfoque mantiene la pantalla encendida (RF-21.6).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mismetas/pantalla")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "encendida" -> {
                        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                        if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
