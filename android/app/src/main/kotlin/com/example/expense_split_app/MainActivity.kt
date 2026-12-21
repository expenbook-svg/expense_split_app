package com.example.expense_split_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.TextUtils
import androidx.core.app.NotificationCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.function.Consumer
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.example.expense_split_app/native_bridge"
    private val eventChannelName = "com.example.expense_split_app/upi_events"

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var pendingInitialShare: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createAlertChannel()
        pendingInitialShare = extractShareIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val shared = extractShareIntent(intent) ?: return
        val sink = eventSink
        if (sink != null) {
            mainHandler.post { sink.success(shared) }
        } else {
            pendingInitialShare = shared
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isNotificationAccessEnabled" -> {
                        result.success(isNotificationServiceEnabled())
                    }
                    "openNotificationAccessSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "consumePendingPayments" -> {
                        result.success(UpiNotificationListenerService.drainPending(applicationContext))
                    }
                    "consumeInitialShare" -> {
                        val data = pendingInitialShare
                        pendingInitialShare = null
                        result.success(data)
                    }
                    "canDrawOverlays" -> {
                        result.success(Settings.canDrawOverlays(this))
                    }
                    "openOverlaySettings" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        )
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "isFloatingBubbleRunning" -> {
                        result.success(FloatingShortcutService.isRunning)
                    }
                    "startFloatingBubble" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.success(false)
                        } else {
                            val svcIntent = Intent(this, FloatingShortcutService::class.java)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(svcIntent)
                            } else {
                                startService(svcIntent)
                            }
                            result.success(true)
                        }
                    }
                    "stopFloatingBubble" -> {
                        stopService(Intent(this, FloatingShortcutService::class.java))
                        result.success(true)
                    }
                    "getCurrentLocation" -> {
                        fetchCurrentLocationLabel(result)
                    }
                    "openLocationSettings" -> {
                        val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "showTestNotification" -> {
                        val title = call.argument<String>("title") ?: "Expense & Split"
                        val body = call.argument<String>("body") ?: "Push notifications are working!"
                        showLocalNotification(title, body)
                        result.success(true)
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        val chooser = Intent.createChooser(sendIntent, "Invite to Expense & Split")
                        startActivity(chooser)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    UpiNotificationListenerService.onPaymentNotification = { payload ->
                        mainHandler.post {
                            eventSink?.success(payload)
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    UpiNotificationListenerService.onPaymentNotification = null
                }
            })
    }

    private fun createAlertChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                "veloce_alerts",
                "Expense & Budget Alerts",
                NotificationManager.IMPORTANCE_HIGH,
            )
            channel.description = "Spending alerts, split reminders, and bill notifications"
            nm.createNotificationChannel(channel)
        }
    }

    private fun showLocalNotification(title: String, body: String) {
        createAlertChannel()
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val notification = NotificationCompat.Builder(this, "veloce_alerts")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build()
        nm.notify((System.currentTimeMillis() % 100000).toInt(), notification)
    }

    @Suppress("MissingPermission")
    private fun fetchCurrentLocationLabel(result: MethodChannel.Result) {
        thread {
            try {
                val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && !lm.isLocationEnabled) {
                    mainHandler.post { result.success("LOCATION_DISABLED") }
                    return@thread
                }

                val providers = mutableListOf(
                    LocationManager.NETWORK_PROVIDER,
                    LocationManager.GPS_PROVIDER,
                    LocationManager.PASSIVE_PROVIDER,
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    providers.add(0, LocationManager.FUSED_PROVIDER)
                }

                var best: Location? = null
                for (p in providers) {
                    val loc = runCatching { lm.getLastKnownLocation(p) }.getOrNull()
                    if (loc != null && (best == null || loc.accuracy < best.accuracy)) {
                        best = loc
                    }
                }

                if (best == null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val enabled = providers.filter { p ->
                        p != LocationManager.PASSIVE_PROVIDER &&
                            runCatching { lm.isProviderEnabled(p) }.getOrDefault(false)
                    }
                    if (enabled.isNotEmpty()) {
                        val latch = CountDownLatch(1)
                        val lock = Any()
                        for (p in enabled) {
                            runCatching {
                                lm.getCurrentLocation(
                                    p,
                                    null,
                                    mainExecutor,
                                    Consumer { loc ->
                                        if (loc != null) {
                                            synchronized(lock) {
                                                if (best == null) best = loc
                                            }
                                            latch.countDown()
                                        }
                                    },
                                )
                            }
                        }
                        latch.await(8, TimeUnit.SECONDS)
                    }
                }
                if (best == null) {
                    mainHandler.post { result.success(null) }
                    return@thread
                }
                val resolved = best!!
                val lat = resolved.latitude
                val lon = resolved.longitude
                var label = "${"%.4f".format(Locale.US, lat)}, ${"%.4f".format(Locale.US, lon)}"
                runCatching {
                    @Suppress("DEPRECATION")
                    val addresses = Geocoder(this, Locale.getDefault()).getFromLocation(lat, lon, 1)
                    val addr = addresses?.firstOrNull()
                    if (addr != null) {
                        val parts = listOfNotNull(
                            addr.subLocality?.takeIf { it.isNotBlank() },
                            addr.locality?.takeIf { it.isNotBlank() },
                        )
                        if (parts.isNotEmpty()) {
                            label = parts.joinToString(", ")
                        } else if (!addr.featureName.isNullOrBlank()) {
                            label = addr.featureName
                        }
                    }
                }
                mainHandler.post { result.success(label) }
            } catch (_: Exception) {
                mainHandler.post { result.success(null) }
            }
        }
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val pkgName = packageName
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
        if (!TextUtils.isEmpty(flat)) {
            val names = flat.split(":")
            for (name in names) {
                val cn = ComponentName.unflattenFromString(name)
                if (cn != null && TextUtils.equals(pkgName, cn.packageName)) {
                    return true
                }
            }
        }
        return false
    }

    private fun extractShareIntent(intent: Intent?): Map<String, String>? {
        if (intent == null) return null

        when (intent.action) {
            "com.example.expense_split_app.ACTION_ADD_EXPENSE" ->
                return mapOf("type" to "shortcut", "action" to "add_expense")
            "com.example.expense_split_app.ACTION_SPLIT_BILL" ->
                return mapOf("type" to "shortcut", "action" to "split_bill")
            "com.example.expense_split_app.ACTION_SCAN_RECEIPT" ->
                return mapOf("type" to "shortcut", "action" to "scan_receipt")
            "com.example.expense_split_app.ACTION_AI_COACH" ->
                return mapOf("type" to "shortcut", "action" to "ai_coach")
        }

        if (intent.action != Intent.ACTION_SEND) return null
        val mime = intent.type ?: return null

        if (mime.startsWith("image/")) {
            val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
            if (uri != null) {
                val cachedPath = copyUriToCache(uri)
                if (cachedPath != null) {
                    return mapOf(
                        "type" to "share_image",
                        "path" to cachedPath,
                    )
                }
            }
        } else if (mime == "text/plain") {
            val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
            if (!sharedText.isNullOrEmpty()) {
                return mapOf(
                    "type" to "share_text",
                    "text" to sharedText,
                )
            }
        }
        return null
    }

    private fun copyUriToCache(uri: Uri): String? {
        return try {
            val target = File(cacheDir, "shared_receipt_${System.currentTimeMillis()}.jpg")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(target).use { output ->
                    input.copyTo(output)
                }
            }
            target.absolutePath
        } catch (_: Exception) {
            null
        }
    }
}
