import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/subscription.dart';
import '../services/notification_service.dart';

class SubscriptionStore extends ChangeNotifier {
  static const _storageKey = 'subscriptions_v1';
  static const _settingsKey = 'app_settings_v1';

  SubscriptionStore({NotificationService? notificationService})
    : _notificationService = notificationService ?? NotificationService();

  final NotificationService _notificationService;
  final List<Subscription> _subscriptions = [];
  bool _isReady = false;
  bool _darkMode = false;
  String _defaultCurrencyCode = 'TRY';
  bool _notificationsEnabled = false;
  int _reminderDays = 3;

  bool get isReady => _isReady;
  bool get darkMode => _darkMode;
  String get defaultCurrencyCode => _defaultCurrencyCode;
  bool get notificationsEnabled => _notificationsEnabled;
  int get reminderDays => _reminderDays;
  List<Subscription> get subscriptions => List.unmodifiable(_subscriptions);

  List<Subscription> get activeSubscriptions =>
      _subscriptions.where((item) => item.isActive).toList();

  Map<String, double> get monthlyTotals {
    final totals = <String, double>{};
    for (final item in activeSubscriptions) {
      totals.update(
        item.currencyCode,
        (value) => value + item.monthlyCost,
        ifAbsent: () => item.monthlyCost,
      );
    }
    return totals;
  }

  Map<String, double> get paidTotals {
    return sumPaymentsByCurrency(
      _subscriptions.expand((item) => item.payments),
    );
  }

  Subscription? findById(String id) {
    for (final item in _subscriptions) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    if (_isReady) return;
    final preferences = await SharedPreferences.getInstance();
    _loadSettings(preferences.getString(_settingsKey));

    final raw = preferences.getString(_storageKey);
    if (raw == null) {
      _subscriptions.addAll(_demoSubscriptions());
      await _saveSubscriptions();
    } else {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _subscriptions.addAll(
          decoded.map(
            (item) => Subscription.fromJson(item as Map<String, dynamic>),
          ),
        );
      } on Object {
        _subscriptions.clear();
      }
    }
    _isReady = true;
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> add(Subscription subscription) async {
    _subscriptions.add(subscription);
    notifyListeners();
    await _persistSubscriptionsAndReminders();
  }

  Future<void> update(Subscription subscription) async {
    final index = _subscriptions.indexWhere(
      (item) => item.id == subscription.id,
    );
    if (index == -1) return;
    _subscriptions[index] = subscription;
    notifyListeners();
    await _persistSubscriptionsAndReminders();
  }

  Future<void> delete(String id) async {
    _subscriptions.removeWhere((item) => item.id == id);
    notifyListeners();
    await _persistSubscriptionsAndReminders();
  }

  Future<void> toggleActive(String id) async {
    final subscription = findById(id);
    if (subscription == null) return;
    await update(subscription.copyWith(isActive: !subscription.isActive));
  }

  Future<void> recordPayment(String id) async {
    final subscription = findById(id);
    if (subscription == null) return;
    await update(subscription.recordCurrentPayment());
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setDefaultCurrencyCode(String value) async {
    if (!supportedCurrencies.any((item) => item.code == value)) return;
    _defaultCurrencyCode = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    await _saveSettings();
    if (value) await _notificationService.requestPermission();
    await _syncNotifications();
  }

  Future<void> setReminderDays(int value) async {
    _reminderDays = value;
    notifyListeners();
    await _saveSettings();
    await _syncNotifications();
  }

  Future<void> clearAllData() async {
    _subscriptions.clear();
    _darkMode = false;
    _defaultCurrencyCode = 'TRY';
    _notificationsEnabled = false;
    _reminderDays = 3;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, '[]');
    await preferences.remove(_settingsKey);
    await _syncNotifications();
  }

  void _loadSettings(String? raw) {
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _darkMode = json['darkMode'] as bool? ?? false;
      _defaultCurrencyCode = json['defaultCurrencyCode'] as String? ?? 'TRY';
      _notificationsEnabled = json['notificationsEnabled'] as bool? ?? false;
      _reminderDays = json['reminderDays'] as int? ?? 3;
    } on Object {
      _darkMode = false;
      _defaultCurrencyCode = 'TRY';
      _notificationsEnabled = false;
      _reminderDays = 3;
    }
  }

  Future<void> _persistSubscriptionsAndReminders() async {
    await _saveSubscriptions();
    await _syncNotifications();
  }

  Future<void> _saveSubscriptions() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _subscriptions.map((item) => item.toJson()).toList(),
    );
    await preferences.setString(_storageKey, encoded);
  }

  Future<void> _saveSettings() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _settingsKey,
      jsonEncode({
        'darkMode': _darkMode,
        'defaultCurrencyCode': _defaultCurrencyCode,
        'notificationsEnabled': _notificationsEnabled,
        'reminderDays': _reminderDays,
      }),
    );
  }

  Future<void> _syncNotifications() {
    return _notificationService.syncReminders(
      subscriptions: _subscriptions,
      enabled: _notificationsEnabled,
      reminderDays: _reminderDays,
    );
  }

  List<Subscription> _demoSubscriptions() {
    final now = DateTime.now();
    DateTime futureDate(int days) =>
        DateTime(now.year, now.month, now.day).add(Duration(days: days));

    PaymentRecord payment(String id, double amount, int daysAgo) =>
        PaymentRecord(
          id: id,
          amount: amount,
          paidAt: now.subtract(Duration(days: daysAgo)),
        );

    return [
      Subscription(
        id: 'demo-netflix',
        name: 'Netflix',
        amount: 229.99,
        billingCycle: BillingCycle.monthly,
        nextPayment: futureDate(3),
        category: 'Eğlence',
        logoKey: 'netflix',
        colorValue: 0xFFE50914,
        isActive: true,
        payments: [payment('n-1', 229.99, 27), payment('n-2', 229.99, 57)],
      ),
      Subscription(
        id: 'demo-spotify',
        name: 'Spotify',
        amount: 99.00,
        billingCycle: BillingCycle.monthly,
        nextPayment: futureDate(8),
        category: 'Müzik',
        logoKey: 'spotify',
        colorValue: 0xFF1DB954,
        isActive: true,
        payments: [payment('s-1', 99, 22), payment('s-2', 99, 52)],
      ),
      Subscription(
        id: 'demo-icloud',
        name: 'iCloud+',
        amount: 39.99,
        billingCycle: BillingCycle.monthly,
        nextPayment: futureDate(14),
        category: 'Bulut',
        logoKey: 'icloud',
        colorValue: 0xFF4AA8F7,
        isActive: true,
        payments: [payment('i-1', 39.99, 16)],
      ),
    ];
  }
}
