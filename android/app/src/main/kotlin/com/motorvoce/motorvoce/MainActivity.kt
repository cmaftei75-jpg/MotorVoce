package com.motorvoce.motorvoce

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Trimite apăsările de pe butonul de pe volan / căști către Flutter. */
object MediaBus {
    @Volatile var sink: EventChannel.EventSink? = null
    private val main = Handler(Looper.getMainLooper())
    fun emit(s: String) { main.post { sink?.success(s) } }
}

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        useHighestRefreshRate()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val m = flutterEngine.dartExecutor.binaryMessenger

        val spp = Spp(applicationContext)
        MethodChannel(m, "motorvoce/spp").setMethodCallHandler { call, result -> spp.handle(call, result) }
        EventChannel(m, "motorvoce/spp_in").setStreamHandler(spp)

        MethodChannel(m, "motorvoce/engine").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> EngineSynth.start()
                    "stop" -> EngineSynth.stop()
                    "set" -> EngineSynth.set(
                        (call.argument<Double>("rpm") ?: 0.0).toFloat(),
                        (call.argument<Double>("load") ?: 0.0).toFloat()
                    )
                    "profile" -> EngineSynth.setProfile(call.argument<String>("id") ?: "v12")
                    "volume" -> EngineSynth.volume = (call.argument<Double>("v") ?: 0.8).toFloat()
                }
            } catch (e: Exception) {
            }
            result.success(null)
        }

        MethodChannel(m, "motorvoce/service").setMethodCallHandler { call, result ->
            val i = Intent(this, KeepAliveService::class.java)
            try {
                when (call.method) {
                    "start" -> if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                    "stop" -> stopService(i)
                }
                result.success(true)
            } catch (e: Exception) {
                result.success(false)
            }
        }

        EventChannel(m, "motorvoce/media").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { MediaBus.sink = events }
            override fun onCancel(arguments: Any?) { MediaBus.sink = null }
        })
    }

    /** Folosește cea mai mare rată de reîmprospătare a ecranului (90/120/144 Hz). */
    @Suppress("DEPRECATION")
    private fun useHighestRefreshRate() {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay
        display ?: return
        val current = display.mode
        val best = display.supportedModes
            .filter { it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight }
            .maxByOrNull { it.refreshRate } ?: return
        val params = window.attributes
        params.preferredDisplayModeId = best.modeId
        window.attributes = params
    }
}
