package com.example.blind_vision_helper

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val VOLUME_CHANNEL = "com.example.blind_vision_helper/volume"
    private var volumeEventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // EventChannel: sends "up" or "down" strings to Flutter when volume keys pressed
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, VOLUME_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    volumeEventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    volumeEventSink = null
                }
            })
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        return when (keyCode) {
            KeyEvent.KEYCODE_VOLUME_UP -> {
                volumeEventSink?.success("up")
                true   // consume — prevents system volume UI from appearing
            }
            KeyEvent.KEYCODE_VOLUME_DOWN -> {
                volumeEventSink?.success("down")
                true
            }
            else -> super.onKeyDown(keyCode, event)
        }
    }
}