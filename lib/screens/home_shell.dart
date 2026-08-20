import 'package:flutter/material.dart';

import '../data/subscription_store.dart';
import '../models/subscription.dart';
import '../theme/app_theme.dart';
import '../widgets/service_logo.dart';
import 'add_subscription_screen.dart';
import 'settings_screen.dart';
import 'subscription_detail_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final SubscriptionStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.store.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.isReady) {
          return const _LoadingScreen();
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: [
              DashboardScreen(
                store: widget.store,
                onOpenSubscription: _openSubscription,
                onOpenSettings: _openSettings,
              ),
              PaymentsScreen(
                store: widget.store,
                onOpenSubscription: _openSubscription,
              ),
              InsightsScreen(store: widget.store),
            ],
          ),
          floatingActionButton: _selectedIndex == 0
              ? FloatingActionButton.extended(
                  onPressed: _openAddSubscription,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Abonelik ekle',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                selectedIcon: Icon(Icons.space_dashboard_rounded),
                label: 'Genel bakış',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Ödemeler',
              ),
              NavigationDestination(
                icon: Icon(Icons.donut_large_outlined),
                selectedIcon: Icon(Icons.donut_large_rounded),
                label: 'Analiz',
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openAddSubscription() async {
    final result = await Navigator.of(context).push<Subscription>(
      MaterialPageRoute(
        builder: (_) => AddSubscriptionScreen(
          defaultCurrencyCode: widget.store.defaultCurrencyCode,
        ),
      ),
    );
    if (result == null) return;
    await widget.store.add(result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.name} aboneliklerine eklendi.')),
    );
  }

  void _openSubscription(Subscription subscription) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SubscriptionDetailScreen(
          subscriptionId: subscription.id,
          store: widget.store,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SettingsScreen(store: widget.store)),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onOpenSubscription,
    required this.onOpenSettings,
  });

  final SubscriptionStore store;
  final ValueChanged<Subscription> onOpenSubscription;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final subscriptions = [...store.subscriptions]
      ..sort((a, b) => a.nextPayment.compareTo(b.nextPayment));
    final active = subscriptions.where((item) => item.isActive).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            sliver: SliverList.list(
              children: [
                _DashboardHeader(onOpenSettings: onOpenSettings),
                const SizedBox(height: 24),
                _SummaryCard(store: store),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.account_balance_wallet_outlined,
                        iconColor: AppColors.success,
                        label: 'Toplam ödenen',
                        value: formatCurrencyTotals(
                          store.paidTotals,
                          emptyCurrencyCode: store.defaultCurrencyCode,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.layers_outlined,
                        iconColor: AppColors.warning,
                        label: 'Aktif abonelik',
                        value: '${active.length}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                _SectionHeader(
                  title: 'Yaklaşan ödemeler',
                  trailing: active.isEmpty ? null : '${active.length} Aktif',
                ),
                const SizedBox(height: 14),
                if (active.isEmpty)
                  const _EmptySubscriptions()
                else
                  ...active.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SubscriptionCard(
                        subscription: item,
                        onTap: () => onOpenSubscription(item),
                      ),
                    ),
                  ),
                if (subscriptions.any((item) => !item.isActive)) ...[
                  const SizedBox(height: 16),
                  _SectionHeader(
                    title: 'Durdurulanlar',
                    trailing:
                        '${subscriptions.where((item) => !item.isActive).length}',
                  ),
                  const SizedBox(height: 14),
                  ...subscriptions
                      .where((item) => !item.isActive)
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Opacity(
                            opacity: 0.58,
                            child: SubscriptionCard(
                              subscription: item,
                              onTap: () => onOpenSubscription(item),
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({
    super.key,
    required this.store,
    required this.onOpenSubscription,
  });

  final SubscriptionStore store;
  final ValueChanged<Subscription> onOpenSubscription;

  @override
  Widget build(BuildContext context) {
    final upcoming = [...store.activeSubscriptions]
      ..sort((a, b) => a.nextPayment.compareTo(b.nextPayment));
    final nextThirtyDays = <String, double>{};
    for (final item in upcoming.where(
      (subscription) => subscription.daysUntilPayment <= 30,
    )) {
      nextThirtyDays.update(
        item.currencyCode,
        (value) => value + item.amount,
        ifAbsent: () => item.amount,
      );
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Text(
            'Ödeme takvimi',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 7),
          Text(
            'Yaklaşan yenilemeleri tek ekranda takip et.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.16
                    : 0.1,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Icon(
                    Icons.upcoming_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Önümüzdeki 30 gün',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatCurrencyTotals(
                          nextThirtyDays,
                          emptyCurrencyCode: store.defaultCurrencyCode,
                        ),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const _SectionHeader(title: 'Sıradaki ödemeler'),
          const SizedBox(height: 14),
          if (upcoming.isEmpty)
            const _EmptySubscriptions()
          else
            ...upcoming.map(
              (item) => _TimelineItem(
                subscription: item,
                isLast: item == upcoming.last,
                onTap: () => onOpenSubscription(item),
              ),
            ),
        ],
      ),
    );
  }
}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key, required this.store});

  final SubscriptionStore store;

  @override
  Widget build(BuildContext context) {
    final byCategory = <String, Map<String, double>>{};
    for (final item in store.activeSubscriptions) {
      final currencyTotals = byCategory.putIfAbsent(
        item.category,
        () => <String, double>{},
      );
      currencyTotals.update(
        item.currencyCode,
        (value) => value + item.monthlyCost,
        ifAbsent: () => item.monthlyCost,
      );
    }
    final categories = <({String name, String currencyCode, double value})>[];
    for (final category in byCategory.entries) {
      for (final total in category.value.entries) {
        categories.add((
          name: category.key,
          currencyCode: total.key,
          value: total.value,
        ));
      }
    }
    categories.sort((a, b) {
      final currencyOrder = a.currencyCode.compareTo(b.currencyCode);
      return currencyOrder != 0 ? currencyOrder : b.value.compareTo(a.value);
    });

    final payments = <({Subscription subscription, PaymentRecord payment})>[];
    for (final subscription in store.subscriptions) {
      for (final payment in subscription.payments) {
        payments.add((subscription: subscription, payment: payment));
      }
    }
    payments.sort((a, b) => b.payment.paidAt.compareTo(a.payment.paidAt));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Text(
            'Harcama analizi',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 7),
          Text(
            'Abonelik bütçenin nereye gittiğini gör.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _InsightAmountCard(
                  label: 'Yıllık tahmin',
                  value: formatCurrencyTotals(
                    store.monthlyTotals,
                    multiplier: 12,
                    emptyCurrencyCode: store.defaultCurrencyCode,
                  ),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InsightAmountCard(
                  label: 'Tüm ödemeler',
                  value: formatCurrencyTotals(
                    store.paidTotals,
                    emptyCurrencyCode: store.defaultCurrencyCode,
                  ),
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionHeader(title: 'Kategori dağılımı'),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: categories.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text('Analiz için aktif abonelik bulunmuyor.'),
                    )
                  : Column(
                      children: categories.asMap().entries.map((entry) {
                        final category = entry.value;
                        final currencyTotal =
                            store.monthlyTotals[category.currencyCode] ?? 0;
                        final ratio = currencyTotal == 0
                            ? 0.0
                            : category.value / currencyTotal;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: entry.key == categories.length - 1 ? 0 : 20,
                          ),
                          child: _CategoryBar(
                            name: '${category.name} • ${category.currencyCode}',
                            valueLabel: formatCurrency(
                              category.value,
                              category.currencyCode,
                            ),
                            ratio: ratio,
                            color: _categoryColor(entry.key),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),
          const SizedBox(height: 28),
          _SectionHeader(
            title: 'Son ödemeler',
            trailing: payments.isEmpty ? null : '${payments.length} işlem',
          ),
          const SizedBox(height: 14),
          if (payments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Henüz kaydedilmiş ödeme yok.'),
              ),
            )
          else
            Card(
              child: Column(
                children: payments.take(6).toList().asMap().entries.map((
                  entry,
                ) {
                  final row = entry.value;
                  return Column(
                    children: [
                      _RecentPaymentRow(
                        subscription: row.subscription,
                        payment: row.payment,
                      ),
                      if (entry.key < payments.take(6).length - 1)
                        const Divider(height: 1, indent: 78),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Color _categoryColor(int index) {
    const colors = [
      AppColors.primary,
      AppColors.success,
      AppColors.warning,
      Color(0xFF1570EF),
      Color(0xFFE5484D),
      Color(0xFF7D2AE8),
    ];
    return colors[index % colors.length];
  }
}

class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({
    super.key,
    required this.subscription,
    required this.onTap,
  });

  final Subscription subscription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final days = subscription.daysUntilPayment;
    final isUrgent = days <= 3;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Hero(
                tag: 'logo-${subscription.id}',
                child: ServiceLogo(
                  logoKey: subscription.logoKey,
                  name: subscription.name,
                  color: Color(subscription.colorValue),
                  size: 54,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${formatDate(subscription.nextPayment, includeYear: false)} • ${subscription.billingCycle.label}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 7),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color:
                            (isUrgent ? AppColors.warning : AppColors.primary)
                                .withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          paymentStatus(days),
                          style: TextStyle(
                            color: isUrgent
                                ? const Color(0xFFB54708)
                                : AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCurrency(
                      subscription.amount,
                      subscription.currencyCode,
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF98A2B3),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bütçen kontrol altında',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Aboneliklerim',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onOpenSettings,
          tooltip: 'Ayarlar',
          style: IconButton.styleFrom(
            minimumSize: const Size(46, 46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.store});

  final SubscriptionStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 205,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF19172F), Color(0xFF4A3FC0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -45,
            top: -55,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: 15,
            bottom: -85,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.14),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFF83F3C7),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'AYLIK TOPLAM',
                    style: TextStyle(
                      color: Color(0xFFC8C4F3),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatCurrencyTotals(
                    store.monthlyTotals,
                    emptyCurrencyCode: store.defaultCurrencyCode,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.2,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Text(
                  'Yıllık tahmin  ${formatCurrencyTotals(store.monthlyTotals, multiplier: 12, emptyCurrencyCode: store.defaultCurrencyCode)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(height: 15),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.subscription,
    required this.isLast,
    required this.onTap,
  });

  final Subscription subscription;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final days = subscription.daysUntilPayment;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 50,
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: days <= 3
                        ? AppColors.warning.withValues(alpha: 0.13)
                        : AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${subscription.nextPayment.day}',
                    style: TextStyle(
                      color: days <= 3
                          ? const Color(0xFFB54708)
                          : AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        ServiceLogo(
                          logoKey: subscription.logoKey,
                          name: subscription.name,
                          color: Color(subscription.colorValue),
                          size: 47,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subscription.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                formatDate(subscription.nextPayment),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatCurrency(
                            subscription.amount,
                            subscription.currencyCode,
                          ),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightAmountCard extends StatelessWidget {
  const _InsightAmountCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withValues(alpha: 0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.name,
    required this.valueLabel,
    required this.ratio,
    required this.color,
  });

  final String name;
  final String valueLabel;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: 0.1),
          ),
        ),
      ],
    );
  }
}

class _RecentPaymentRow extends StatelessWidget {
  const _RecentPaymentRow({required this.subscription, required this.payment});

  final Subscription subscription;
  final PaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ServiceLogo(
            logoKey: subscription.logoKey,
            name: subscription.name,
            color: Color(subscription.colorValue),
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subscription.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  formatDate(payment.paidAt),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Text(
            '-${formatCurrency(payment.amount, payment.currencyCode)}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySubscriptions extends StatelessWidget {
  const _EmptySubscriptions();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 34),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_card_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz aktif abonelik yok',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(
              'İlk aboneliğini ekleyerek ödeme tarihlerini takip etmeye başla.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 16),
            Text(
              'Aboneliklerin hazırlanıyor...',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
