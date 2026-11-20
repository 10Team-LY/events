package com.tenteam.events

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var connectivityChannel: ConnectivityChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        connectivityChannel = ConnectivityChannel(context).apply {
            register(flutterEngine.dartExecutor.binaryMessenger)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        connectivityChannel?.unregister()
        connectivityChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
