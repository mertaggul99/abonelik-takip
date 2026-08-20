import 'package:abonelik_takip/data/subscription_store.dart';
import 'package:abonelik_takip/main.dart';
import 'package:abonelik_takip/models/subscription.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('farklı para birimleri birbirinden ayrı hesaplanır', () {
    final totals = sumPaymentsByCurrency([
      PaymentRecord(id: '1', amount: 100, paidAt: DateTime(2026)),
      PaymentRecord(
        id: '2',
        amount: 9.99,
        paidAt: DateTime(2026),
        currencyCode: 'USD',
      ),
    ]);

    expect(totals['TRY'], 100);
    expect(totals['USD'], 9.99);
    expect(formatCurrency(9.99, 'USD'), r'$9,99');
  });

  testWidgets('kullanıcı yeni bir abonelik ekleyebilir', (tester) async {
    SharedPreferences.setMockInitialValues({'subscriptions_v1': '[]'});
    final store = SubscriptionStore();

    await tester.pumpWidget(AbonelikApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Aboneliklerim'), findsOneWidget);
    expect(store.subscriptions, isEmpty);

    await tester.tap(find.text('Abonelik ekle'));
    await tester.pumpAndSettle();

    expect(find.text('Yeni abonelik'), findsOneWidget);
    await tester.tap(find.text('Netflix').first);
    await tester.enterText(find.byType(TextFormField).at(1), '249,99');
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();

    expect(store.subscriptions, hasLength(1));
    expect(store.subscriptions.single.name, 'Netflix');
    expect(store.subscriptions.single.amount, 249.99);
  });
}
