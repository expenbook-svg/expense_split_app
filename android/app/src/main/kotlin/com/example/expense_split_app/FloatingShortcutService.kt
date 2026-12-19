package com.example.expense_split_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs

class FloatingShortcutService : Service() {

    companion object {
        var isRunning: Boolean = false
            private set

        private const val CHANNEL_ID = "veloce_floating_shortcut"
        private const val NOTIFICATION_ID = 4091
    }

    private lateinit var windowManager: WindowManager
    private var rootContainer: LinearLayout? = null
    private var menuCard: LinearLayout? = null
    private var isMenuOpen = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        if (!Settings.canDrawOverlays(this)) {
            stopSelf()
            return
        }

        isRunning = true
        startForegroundNotification()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        showFloatingHandle()
    }

    override fun onDestroy() {
        isRunning = false
        rootContainer?.let {
            try {
                windowManager.removeView(it)
            } catch (_: Exception) {
            }
        }
        rootContainer = null
        super.onDestroy()
    }

    private fun startForegroundNotification() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Quick Expense Side Shortcut",
                NotificationManager.IMPORTANCE_MIN,
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val notification = builder
            .setContentTitle("Expense & Split Shortcut Active")
            .setContentText("Tap the side pill to log or split an expense")
            .setSmallIcon(android.R.drawable.ic_input_add)
            .build()

        startForeground(NOTIFICATION_ID, notification)
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
    }

    private fun showFloatingHandle() {
        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.END or Gravity.TOP
            x = 0
            y = dp(240)
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        // 4-option popup menu (initially hidden)
        val menu = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.GONE
            setPadding(dp(10), dp(10), dp(10), dp(10))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#EE1E2025"))
                cornerRadius = dp(18).toFloat()
                setStroke(dp(1), Color.parseColor("#6600E5A3"))
            }
        }

        val actions = listOf(
            "Add Expense" to "com.example.expense_split_app.ACTION_ADD_EXPENSE",
            "Split Bill" to "com.example.expense_split_app.ACTION_SPLIT_BILL",
            "Scan Receipt" to "com.example.expense_split_app.ACTION_SCAN_RECEIPT",
            "AI Coach" to "com.example.expense_split_app.ACTION_AI_COACH",
        )

        actions.forEachIndexed { index, (label, action) ->
            val btn = TextView(this).apply {
                text = label
                setTextColor(Color.parseColor("#E2E2E9"))
                textSize = 13f
                setPadding(dp(14), dp(10), dp(14), dp(10))
                background = GradientDrawable().apply {
                    setColor(
                        if (index == 0) Color.parseColor("#00E5A3")
                        else Color.parseColor("#282A2F"),
                    )
                    cornerRadius = dp(12).toFloat()
                }
                if (index == 0) {
                    setTextColor(Color.parseColor("#003825"))
                }
                setOnClickListener {
                    toggleMenu()
                    launchAction(action)
                }
            }
            val lp = LinearLayout.LayoutParams(
                dp(136),
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                if (index > 0) topMargin = dp(6)
            }
            menu.addView(btn, lp)
        }

        val closeBtn = TextView(this).apply {
            text = "Hide Shortcut"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#FFB3B0"))
            textSize = 11f
            setPadding(dp(8), dp(8), dp(8), dp(4))
            setOnClickListener { stopSelf() }
        }
        menu.addView(closeBtn)

        // Side handle pill docked to right edge
        val handle = TextView(this).apply {
            text = "+"
            gravity = Gravity.CENTER
            textSize = 20f
            setTextColor(Color.parseColor("#003825"))
            setPadding(dp(12), dp(14), dp(10), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#00E5A3"))
                cornerRadii = floatArrayOf(
                    dp(20).toFloat(), dp(20).toFloat(),
                    0f, 0f,
                    0f, 0f,
                    dp(20).toFloat(), dp(20).toFloat(),
                )
            }
        }

        var initialY = 0
        var initialTouchY = 0f
        var moved = false
        handle.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialY = params.y
                    initialTouchY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dy = (event.rawY - initialTouchY).toInt()
                    if (abs(dy) > dp(6)) moved = true
                    params.y = initialY + dy
                    windowManager.updateViewLayout(container, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) toggleMenu()
                    true
                }
                else -> false
            }
        }

        val menuLp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        ).apply {
            marginEnd = dp(8)
        }
        container.addView(menu, menuLp)
        container.addView(handle)

        menuCard = menu
        rootContainer = container
        windowManager.addView(container, params)
    }

    private fun toggleMenu() {
        isMenuOpen = !isMenuOpen
        menuCard?.visibility = if (isMenuOpen) View.VISIBLE else View.GONE
    }

    private fun launchAction(action: String) {
        val intent = Intent(this, MainActivity::class.java).apply {
            this.action = action
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(intent)
    }
}
