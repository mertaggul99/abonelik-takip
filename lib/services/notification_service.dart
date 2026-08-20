import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/subscription.dart';

class NotificationService {
  static const _channel = MethodChannel('com.aboneliktakip/notifications');

  static bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> requestPermission() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('requestPermission');
    } on PlatformException {
      // Bildirim izni reddedilirse uygulamanın diğer özellikleri çalışmaya devam eder.
    } on MissingPluginException {
      // Widget testleri ve Android dışı hedefler platform kanalını içermez.
    }
  }

  Future<void> syncReminders({
    required Iterable<Subscription> subscriptions,
    required bool enabled,
    required int reminderDays,
  }) async {
    if (!_isSupported) return;

    final now = DateTime.now();
    final reminders = <Map<String, Object>>[];
    if (enabled) {
      for (final subscription in subscriptions.where((item) => item.isActive)) {
        final paymentDay = DateTime(
          subscription.nextPayment.year,
          subscription.nextPayment.month,
          subscription.nextPayment.day,
          10,
        );
        var trigger = paymentDay.subtract(Duration(days: reminderDays));
        if (!trigger.isAfter(now)) {
          if (!paymentDay.isAfter(now)) continue;
          trigger = now.add(const Duration(seconds: 10));
        }

        reminders.add({
          'id': subscription.id,
          'name': subscription.name,
          'amountLabel': formatCurrency(
            subscription.amount,
            subscription.currencyCode,
          ),
          'triggerMillis': trigger.millisecondsSinceEpoch,
          'reminderDays': reminderDays,
        });
      }
    }

    try {
      await _channel.invokeMethod<void>('scheduleReminders', {
        'reminders': reminders,
      });
    } on PlatformException {
      // Planlama hatası uygulamadaki kayıt işlemini engellememeli.
    } on MissingPluginException {
      // Widget testleri ve Android dışı hedefler platform kanalını içermez.
    }
  }
}
