package com.example.flutter_ai

import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StringCodec

class MainActivity : FlutterActivity() {
    private val METHOD_CHANNEL = "com.example.flutter_ai/method"
    private val EVENT_CHANNEL = "com.example.flutter_ai/event"
    private val MESSAGE_CHANNEL = "com.example.flutter_ai/message"
    private val NATIVE_VIEW_TYPE = "com.example.flutter_ai/native_view"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. MethodChannel: Flutter 主动调用原生方法
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSystemVersion" -> {
                    result.success("Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})")
                }
                "getDeviceInfo" -> {
                    result.success("${Build.MANUFACTURER} ${Build.MODEL}")
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // 2. EventChannel: 原生持续向 Flutter 推送数据
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                private var handler: Handler? = null
                private var runnable: Runnable? = null
                private var count = 0

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    handler = Handler(Looper.getMainLooper())
                    runnable = object : Runnable {
                        override fun run() {
                            count++
                            // 模拟推送一个 0.0 到 1.0 之间的随机数或递增数
                            events?.success(count % 100 / 100.0)
                            handler?.postDelayed(this, 500)
                        }
                    }
                    handler?.post(runnable!!)
                }

                override fun onCancel(arguments: Any?) {
                    handler?.removeCallbacks(runnable!!)
                    handler = null
                    runnable = null
                }
            }
        )

        // 3. BasicMessageChannel: Flutter 和原生互相传消息
        val messageChannel = BasicMessageChannel(flutterEngine.dartExecutor.binaryMessenger, MESSAGE_CHANNEL, StringCodec.INSTANCE)
        messageChannel.setMessageHandler { message, reply ->
            // 原生收到消息后，处理一下并返回
            val processedMessage = "原生收到: \"$message\"，并反转为: \"${message?.reversed()}\""
            reply.reply(processedMessage)
        }

        // 4. PlatformView: Flutter 嵌入原生 View
        flutterEngine.platformViewsController.registry.registerViewFactory(
            NATIVE_VIEW_TYPE, NativeViewFactory()
        )
    }
}
