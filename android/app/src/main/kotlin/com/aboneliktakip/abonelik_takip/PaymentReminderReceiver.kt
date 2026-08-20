package com.aboneliktakip.abonelik_takip

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Build

class PaymentReminderReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL_ID = "payment_reminders"
        private const val CHANNEL_NAME = "Ödeme hatırlatmaları"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) return

        val id = intent.getStringExtra("id") ?: return
        val name = intent.getStringExtra("name") ?: return
        val amountLabel = intent.getStringExtra("amountLabel") ?: return
        val reminderDays = intent.getIntExtra("reminderDays", 0)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Yaklaşan abonelik ödemelerini hatırlatır."
                enableVibration(true)
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
            ?.apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP }
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                id.hashCode(),
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        val timing = when (reminderDays) {
            0 -> "Ödeme bugün"
            1 -> "Ödemeye 1 gün kaldı"
            else -> "Ödemeye $reminderDays gün kaldı"
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(Color.rgb(97, 87, 232))
            .setContentTitle("$name ödemesi yaklaşıyor")
            .setContentText("$timing • $amountLabel")
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        manager.notify(id.hashCode(), notification)
    }
}
