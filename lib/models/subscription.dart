import 'dart:math' as math;

enum BillingCycle {
  monthly('Aylık'),
  yearly('Yıllık');

  const BillingCycle(this.label);
  final String label;
}

class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;
}

const supportedCurrencies = [
  CurrencyOption(code: 'TRY', symbol: '₺', name: 'Türk Lirası'),
  CurrencyOption(code: 'USD', symbol: r'$', name: 'ABD Doları'),
  CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
  CurrencyOption(code: 'GBP', symbol: '£', name: 'İngiliz Sterlini'),
];

CurrencyOption currencyOption(String code) {
  return supportedCurrencies.firstWhere(
    (item) => item.code == code,
    orElse: () => supportedCurrencies.first,
  );
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.amount,
    required this.paidAt,
    this.currencyCode = 'TRY',
  });

  final String id;
  final double amount;
  final DateTime paidAt;
  final String currencyCode;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'paidAt': paidAt.toIso8601String(),
    'currencyCode': currencyCode,
  };

  factory PaymentRecord.fromJson(
    Map<String, dynamic> json, {
    String fallbackCurrencyCode = 'TRY',
  }) => PaymentRecord(
    id: json['id'] as String,
    amount: (json['amount'] as num).toDouble(),
    paidAt: DateTime.parse(json['paidAt'] as String),
    currencyCode: json['currencyCode'] as String? ?? fallbackCurrencyCode,
  );
}

class Subscription {
  const Subscription({
    required this.id,
    required this.name,
    required this.amount,
    required this.billingCycle,
    required this.nextPayment,
    required this.category,
    required this.logoKey,
    required this.colorValue,
    required this.isActive,
    required this.payments,
    this.currencyCode = 'TRY',
  });

  final String id;
  final String name;
  final double amount;
  final BillingCycle billingCycle;
  final DateTime nextPayment;
  final String category;
  final String logoKey;
  final int colorValue;
  final bool isActive;
  final List<PaymentRecord> payments;
  final String currencyCode;

  double get monthlyCost =>
      billingCycle == BillingCycle.monthly ? amount : amount / 12;

  Map<String, double> get totalPaidByCurrency =>
      sumPaymentsByCurrency(payments);

  int get daysUntilPayment {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final target = DateTime(
      nextPayment.year,
      nextPayment.month,
      nextPayment.day,
    );
    return target.difference(start).inDays;
  }

  Subscription copyWith({
    String? name,
    double? amount,
    BillingCycle? billingCycle,
    DateTime? nextPayment,
    String? category,
    String? logoKey,
    int? colorValue,
    bool? isActive,
    List<PaymentRecord>? payments,
    String? currencyCode,
  }) {
    return Subscription(
      id: id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      billingCycle: billingCycle ?? this.billingCycle,
      nextPayment: nextPayment ?? this.nextPayment,
      category: category ?? this.category,
      logoKey: logoKey ?? this.logoKey,
      colorValue: colorValue ?? this.colorValue,
      isActive: isActive ?? this.isActive,
      payments: payments ?? this.payments,
      currencyCode: currencyCode ?? this.currencyCode,
    );
  }

  Subscription recordCurrentPayment() {
    final record = PaymentRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      amount: amount,
      paidAt: DateTime.now(),
      currencyCode: currencyCode,
    );
    return copyWith(
      nextPayment: _advanceDate(nextPayment, billingCycle),
      payments: [...payments, record],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'billingCycle': billingCycle.name,
    'nextPayment': nextPayment.toIso8601String(),
    'category': category,
    'logoKey': logoKey,
    'colorValue': colorValue,
    'isActive': isActive,
    'payments': payments.map((payment) => payment.toJson()).toList(),
    'currencyCode': currencyCode,
  };

  factory Subscription.fromJson(Map<String, dynamic> json) {
    final currencyCode = json['currencyCode'] as String? ?? 'TRY';
    return Subscription(
      id: json['id'] as String,
      name: json['name'] as String,
      amount: (json['amount'] as num).toDouble(),
      billingCycle: BillingCycle.values.byName(json['billingCycle'] as String),
      nextPayment: DateTime.parse(json['nextPayment'] as String),
      category: json['category'] as String,
      logoKey: json['logoKey'] as String,
      colorValue: json['colorValue'] as int,
      isActive: json['isActive'] as bool,
      currencyCode: currencyCode,
      payments: (json['payments'] as List<dynamic>)
          .map(
            (item) => PaymentRecord.fromJson(
              item as Map<String, dynamic>,
              fallbackCurrencyCode: currencyCode,
            ),
          )
          .toList(),
    );
  }
}

DateTime _advanceDate(DateTime date, BillingCycle cycle) {
  if (cycle == BillingCycle.yearly) {
    final lastDay = DateTime(date.year + 1, date.month + 1, 0).day;
    return DateTime(date.year + 1, date.month, math.min(date.day, lastDay));
  }

  final targetMonth = date.month == 12 ? 1 : date.month + 1;
  final targetYear = date.month == 12 ? date.year + 1 : date.year;
  final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
  return DateTime(targetYear, targetMonth, math.min(date.day, lastDay));
}

String formatCurrency(double value, [String currencyCode = 'TRY']) {
  final parts = value.toStringAsFixed(2).split('.');
  final digits = parts.first;
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[index]);
  }
  final number = '${buffer.toString()},${parts.last}';
  final currency = currencyOption(currencyCode);
  return currencyCode == 'TRY'
      ? '$number ${currency.symbol}'
      : '${currency.symbol}$number';
}

Map<String, double> sumPaymentsByCurrency(Iterable<PaymentRecord> payments) {
  final totals = <String, double>{};
  for (final payment in payments) {
    totals.update(
      payment.currencyCode,
      (value) => value + payment.amount,
      ifAbsent: () => payment.amount,
    );
  }
  return totals;
}

String formatCurrencyTotals(
  Map<String, double> totals, {
  double multiplier = 1,
  String emptyCurrencyCode = 'TRY',
}) {
  if (totals.isEmpty) return formatCurrency(0, emptyCurrencyCode);
  final entries = totals.entries.toList()
    ..sort((a, b) {
      if (a.key == 'TRY') return -1;
      if (b.key == 'TRY') return 1;
      return a.key.compareTo(b.key);
    });
  return entries
      .map((entry) => formatCurrency(entry.value * multiplier, entry.key))
      .join(' + ');
}

const _monthNames = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

String formatDate(DateTime date, {bool includeYear = true}) {
  final result = '${date.day} ${_monthNames[date.month - 1]}';
  return includeYear ? '$result ${date.year}' : result;
}

String paymentStatus(int days) {
  if (days < 0) return '${days.abs()} gün gecikti';
  if (days == 0) return 'Bugün ödenecek';
  if (days == 1) return 'Yarın ödenecek';
  return '$days gün kaldı';
}
