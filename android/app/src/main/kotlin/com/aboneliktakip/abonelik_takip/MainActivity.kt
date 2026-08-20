package com.aboneliktakip.abonelik_takip

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.aboneliktakip/notifications"
        private const val PREFS = "payment_reminder_alarms"
        private const val IDS_KEY = "scheduled_ids"
        private const val DATA_KEY = "scheduled_reminders"
        private const val PERMISSION_REQUEST = 1207
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        requestNotificationPermission()
                        result.success(null)
                    }
                    "scheduleReminders" -> {
                        val reminders =
                            call.argument<List<Map<String, Any?>>>("reminders").orEmpty()
                        scheduleReminders(reminders)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestNotificationPermission() {
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                PERMISSION_REQUEST,
            )
        }
    }

    private fun scheduleReminders(reminders: List<Map<String, Any?>>) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        cancelScheduledReminders(alarmManager)
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancelAll()

        val scheduledIds = mutableSetOf<String>()
        val scheduledData = JSONArray()
        for (reminder in reminders) {
            val id = reminder["id"] as? String ?: continue
            val name = reminder["name"] as? String ?: continue
            val amountLabel = reminder["amountLabel"] as? String ?: continue
            val triggerMillis = (reminder["triggerMillis"] as? Number)?.toLong() ?: continue
            val reminderDays = (reminder["reminderDays"] as? Number)?.toInt() ?: 0
            if (triggerMillis <= System.currentTimeMillis()) continue

            val intent = reminderIntent(id).apply {
                putExtra("id", id)
                putExtra("name", name)
                putExtra("amountLabel", amountLabel)
                putExtra("reminderDays", reminderDays)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                id.hashCode(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerMillis,
                pendingIntent,
            )
            scheduledIds.add(id)
            scheduledData.put(
                JSONObject()
                    .put("id", id)
                    .put("name", name)
                    .put("amountLabel", amountLabel)
                    .put("triggerMillis", triggerMillis)
                    .put("reminderDays", reminderDays),
            )
        }

        getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putStringSet(IDS_KEY, scheduledIds)
            .putString(DATA_KEY, scheduledData.toString())
            .apply()
    }

    private fun cancelScheduledReminders(alarmManager: AlarmManager) {
        val preferences = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val ids = preferences.getStringSet(IDS_KEY, emptySet()).orEmpty().toSet()
        for (id in ids) {
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                id.hashCode(),
                reminderIntent(id),
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        }
        preferences.edit().remove(IDS_KEY).apply()
    }

    private fun reminderIntent(id: String): Intent {
        return Intent(this, PaymentReminderReceiver::class.java).apply {
            action = "$CHANNEL.reminder.$id"
            data = Uri.parse("aboneliktakip://reminder/${Uri.encode(id)}")
        }
    }
}
