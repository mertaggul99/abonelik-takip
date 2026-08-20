package com.aboneliktakip.abonelik_takip

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import org.json.JSONArray

class PaymentReminderBootReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL = "com.aboneliktakip/notifications"
        private const val PREFS = "payment_reminder_alarms"
        private const val IDS_KEY = "scheduled_ids"
        private const val DATA_KEY = "scheduled_reminders"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return

        val preferences = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = preferences.getString(DATA_KEY, "[]") ?: "[]"
        val reminders = runCatching { JSONArray(raw) }.getOrElse { JSONArray() }
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val scheduledIds = mutableSetOf<String>()

        for (index in 0 until reminders.length()) {
            val reminder = reminders.optJSONObject(index) ?: continue
            val id = reminder.optString("id")
            val name = reminder.optString("name")
            val amountLabel = reminder.optString("amountLabel")
            val triggerMillis = reminder.optLong("triggerMillis")
            val reminderDays = reminder.optInt("reminderDays")
            if (id.isEmpty() || triggerMillis <= System.currentTimeMillis()) continue

            val reminderIntent = Intent(context, PaymentReminderReceiver::class.java).apply {
                action = "$CHANNEL.reminder.$id"
                data = Uri.parse("aboneliktakip://reminder/${Uri.encode(id)}")
                putExtra("id", id)
                putExtra("name", name)
                putExtra("amountLabel", amountLabel)
                putExtra("reminderDays", reminderDays)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                id.hashCode(),
                reminderIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerMillis,
                pendingIntent,
            )
            scheduledIds.add(id)
        }

        preferences.edit().putStringSet(IDS_KEY, scheduledIds).apply()
    }
}
