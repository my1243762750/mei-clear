package com.example.flutter_ai

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StringCodec
import java.io.File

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

        // 4. Video player chooser
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.clear_video/player").setMethodCallHandler { call, result ->
            if (call.method == "openWithChooser") {
                val path = call.argument<String>("path")
                val type = call.argument<String>("type") ?: "video/*"
                if (path != null) {
                    try {
                        val file = File(path)
                        val uri = FileProvider.getUriForFile(this, "com.example.flutter_ai.fileprovider", file)
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, type)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(intent, "选择播放器"))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("OPEN_ERROR", e.message, null)
                    }
                } else {
                    result.error("NO_PATH", "File path is null", null)
                }
            } else {
                result.notImplemented()
            }
        }

        // 5. PlatformView: Flutter 嵌入原生 View
        flutterEngine.platformViewsController.registry.registerViewFactory(
            NATIVE_VIEW_TYPE, NativeViewFactory()
        )
    }
}
