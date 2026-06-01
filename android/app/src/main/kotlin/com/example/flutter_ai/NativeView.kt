package com.example.flutter_ai

import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.plugin.platform.PlatformView

class NativeView(context: Context, id: Int, creationParams: Map<String?, Any?>?) : PlatformView {
    private val linearLayout: LinearLayout = LinearLayout(context)
    private val textView: TextView
    private val button: Button
    private var count = 0

    init {
        linearLayout.orientation = LinearLayout.VERTICAL
        linearLayout.setPadding(30, 30, 30, 30)
        linearLayout.setBackgroundColor(Color.LTGRAY)

        textView = TextView(context)
        textView.text = "这是 Android 原生视图 (id: $id)"
        textView.textSize = 18f
        textView.setTextColor(Color.BLACK)

        button = Button(context)
        button.text = "原生计数: $count"
        button.setOnClickListener {
            count++
            button.text = "原生计数: $count"
        }

        linearLayout.addView(textView)
        linearLayout.addView(button)
    }

    override fun getView(): View {
        return linearLayout
    }

    override fun dispose() {}
}
