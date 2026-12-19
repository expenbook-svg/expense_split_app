package com.example.expense_split_app

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class UpiNotificationListenerService : NotificationListenerService() {

    companion object {
        private const val PREFS_NAME = "upi_capture_prefs"
        private const val KEY_PENDING = "pending_payments"

        private val UPI_PACKAGES = setOf(
            "com.phonepe.app",
            "com.google.android.apps.nbu.paisa.user",
            "net.one97.paytm",
            "in.org.npci.upiapp",
            "in.amazon.mShop.android.shopping",
        )

        var onPaymentNotification: ((Map<String, String>) -> Unit)? = null

        fun enqueuePending(context: Context, payload: Map<String, String>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existing = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            val array = try {
                JSONArray(existing)
            } catch (_: Exception) {
                JSONArray()
            }
            val obj = JSONObject()
            payload.forEach { (k, v) -> obj.put(k, v) }
            array.put(obj)
            prefs.edit().putString(KEY_PENDING, array.toString()).apply()
        }

        fun drainPending(context: Context): List<Map<String, String>> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existing = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            prefs.edit().remove(KEY_PENDING).apply()

            val result = mutableListOf<Map<String, String>>()
            val array = try {
                JSONArray(existing)
            } catch (_: Exception) {
                return result
            }
            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                val map = mutableMapOf<String, String>()
                obj.keys().forEach { key ->
                    map[key] = obj.optString(key, "")
                }
                result.add(map)
            }
            return result
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim() ?: ""
        val body = if (bigText.length > text.length) bigText else text
        if (title.isEmpty() && body.isEmpty()) return

        val combinedLower = "$title $body".lowercase()
        val isKnownUpiApp = UPI_PACKAGES.contains(pkg)
        val hasPaymentSignal = combinedLower.contains("paid") ||
            combinedLower.contains("debited") ||
            combinedLower.contains("sent") ||
            combinedLower.contains("upi") ||
            combinedLower.contains("₹") ||
            combinedLower.contains("rs.")

        if (!isKnownUpiApp && !hasPaymentSignal) return

        val payload = mapOf(
            "type" to "notification",
            "package" to pkg,
            "title" to title,
            "text" to body,
        )

        val callback = onPaymentNotification
        if (callback != null) {
            callback(payload)
        } else {
            enqueuePending(applicationContext, payload)
        }
    }
}
