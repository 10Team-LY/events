package com.tenteam.events

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Native Android Connectivity Channel.
 * Uses ConnectivityManager and NetworkCapabilities to detect OS-validated internet access
 * without any backend health-checks or polling.
 */
class ConnectivityChannel(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL_NAME = "com.tenteam.events/connectivity_method"
        const val EVENT_CHANNEL_NAME = "com.tenteam.events/connectivity"
    }

    private val connectivityManager =
        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    fun register(messenger: BinaryMessenger) {
        methodChannel = MethodChannel(messenger, METHOD_CHANNEL_NAME).apply {
            setMethodCallHandler(this@ConnectivityChannel)
        }
        eventChannel = EventChannel(messenger, EVENT_CHANNEL_NAME).apply {
            setStreamHandler(this@ConnectivityChannel)
        }
    }

    fun unregister() {
        stopMonitoring()
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        methodChannel = null
        eventChannel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInitialConnectivity" -> {
                result.success(getCurrentNetworkState())
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startMonitoring()
        // Immediately emit current state upon subscription
        eventSink?.success(getCurrentNetworkState())
    }

    override fun onCancel(arguments: Any?) {
        stopMonitoring()
        eventSink = null
    }

    private fun startMonitoring() {
        if (networkCallback != null) return

        networkCallback = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(
                network: Network,
                networkCapabilities: NetworkCapabilities
            ) {
                val state = parseCapabilities(networkCapabilities)
                mainHandler.post {
                    eventSink?.success(state)
                }
            }

            override fun onLost(network: Network) {
                val state = mapOf(
                    "isConnected" to false,
                    "isValidated" to false,
                    "connectionType" to "none"
                )
                mainHandler.post {
                    eventSink?.success(state)
                }
            }
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                connectivityManager.registerDefaultNetworkCallback(networkCallback!!)
            }
        } catch (_: Exception) {
            // Graceful fallback for restricted environments
        }
    }

    private fun stopMonitoring() {
        networkCallback?.let {
            try {
                connectivityManager.unregisterNetworkCallback(it)
            } catch (_: Exception) {}
            networkCallback = null
        }
    }

    private fun getCurrentNetworkState(): Map<String, Any> {
        val activeNetwork = connectivityManager.activeNetwork ?: return mapOf(
            "isConnected" to false,
            "isValidated" to false,
            "connectionType" to "none"
        )
        val capabilities = connectivityManager.getNetworkCapabilities(activeNetwork)
        return parseCapabilities(capabilities)
    }

    private fun parseCapabilities(capabilities: NetworkCapabilities?): Map<String, Any> {
        if (capabilities == null) {
            return mapOf(
                "isConnected" to false,
                "isValidated" to false,
                "connectionType" to "none"
            )
        }

        val hasInternet = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        val isValidated = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        val notSuspended = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED)
        val isWifi = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        val isCellular = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
        val isEthernet = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)

        val isConnected = hasInternet && isValidated && notSuspended
        val connectionType = when {
            isWifi -> "wifi"
            isCellular -> "mobile"
            isEthernet -> "ethernet"
            else -> if (hasInternet) "other" else "none"
        }

        return mapOf(
            "isConnected" to isConnected,
            "isValidated" to isValidated,
            "connectionType" to connectionType
        )
    }
}

