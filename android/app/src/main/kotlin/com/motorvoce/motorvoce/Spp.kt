package com.motorvoce.motorvoce

import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.Executors

/** Bluetooth clasic (SPP) pentru adaptoarele ELM327 ieftine. */
class Spp(private val ctx: Context) : EventChannel.StreamHandler {
    private var socket: BluetoothSocket? = null
    @Volatile private var sink: EventChannel.EventSink? = null
    private val main = Handler(Looper.getMainLooper())
    private val writer = Executors.newSingleThreadExecutor()
    private val uuid: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink = events }
    override fun onCancel(arguments: Any?) { sink = null }

    private fun adapter(): BluetoothAdapter? =
        (ctx.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    @SuppressLint("MissingPermission")
    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "bonded" -> {
                val list = try {
                    adapter()?.bondedDevices?.map {
                        mapOf("name" to (it.name ?: it.address), "address" to it.address)
                    } ?: emptyList()
                } catch (e: Exception) {
                    emptyList<Map<String, String>>()
                }
                result.success(list)
            }
            "connect" -> {
                val addr = call.argument<String>("address")
                if (addr == null) { result.success(false); return }
                Thread {
                    val ok = try {
                        close()
                        val ad = adapter() ?: throw Exception("fără Bluetooth")
                        try { ad.cancelDiscovery() } catch (e: Exception) {}
                        val dev = ad.getRemoteDevice(addr)
                        val s = open(dev)
                        socket = s
                        readLoop(s)
                        true
                    } catch (e: Exception) {
                        false
                    }
                    main.post { result.success(ok) }
                }.start()
            }
            "write" -> {
                val d = call.argument<String>("data") ?: ""
                writer.execute {
                    try {
                        socket?.outputStream?.write(d.toByteArray())
                        socket?.outputStream?.flush()
                    } catch (e: Exception) {
                    }
                }
                result.success(null)
            }
            "disconnect" -> { close(); result.success(null) }
            else -> result.notImplemented()
        }
    }

    @SuppressLint("MissingPermission")
    private fun open(dev: BluetoothDevice): BluetoothSocket {
        try {
            val s = dev.createRfcommSocketToServiceRecord(uuid); s.connect(); return s
        } catch (e: Exception) {}
        try {
            val s = dev.createInsecureRfcommSocketToServiceRecord(uuid); s.connect(); return s
        } catch (e: Exception) {}
        val m = dev.javaClass.getMethod("createRfcommSocket", Int::class.javaPrimitiveType)
        val s = m.invoke(dev, 1) as BluetoothSocket
        s.connect()
        return s
    }

    private fun readLoop(s: BluetoothSocket) {
        Thread {
            val buf = ByteArray(1024)
            try {
                val ins = s.inputStream
                while (true) {
                    val n = ins.read(buf)
                    if (n < 0) break
                    val str = String(buf, 0, n)
                    main.post { sink?.success(str) }
                }
            } catch (e: Exception) {
            }
            main.post { sink?.success("\u0000CLOSED") }
        }.start()
    }

    private fun close() {
        try { socket?.close() } catch (e: Exception) {}
        socket = null
    }
}
