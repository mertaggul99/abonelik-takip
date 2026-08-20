import 'package:flutter/material.dart';

import '../data/subscription_store.dart';
import '../models/subscription.dart';
import '../theme/app_theme.dart';
import '../widgets/service_logo.dart';
import 'add_subscription_screen.dart';

class SubscriptionDetailScreen extends StatelessWidget {
  const SubscriptionDetailScreen({
    super.key,
    required this.subscriptionId,
    required this.store,
  });

  final String subscriptionId;
  final SubscriptionStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final subscription = store.findById(subscriptionId);
        if (subscription == null) return const SizedBox.shrink();

        final payments = [...subscription.payments]
          ..sort((a, b) => b.paidAt.compareTo(a.paidAt));

        return Scaffold(
          appBar: AppBar(
            title: const Text('Abonelik detayı'),
            actions: [
              IconButton(
                tooltip: 'Düzenle',
                onPressed: () => _edit(context, subscription),
                icon: const Icon(Icons.edit_outlined),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') _delete(context, subscription);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppColors.danger),
                        SizedBox(width: 10),
                        Text(
                          'Aboneliği sil',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              _DetailHero(subscription: subscription),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: subscription.isActive
                    ? () => _recordPayment(context, subscription)
                    : null,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Ödendi olarak işaretle'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: AppColors.success,
                  disabledBackgroundColor: const Color(0xFFD0D5DD),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Card(
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: 'Sonraki ödeme',
                      value: formatDate(subscription.nextPayment),
                    ),
                    const Divider(height: 1, indent: 64),
                    _InfoRow(
                      icon: Icons.repeat_rounded,
                      label: 'Ödeme dönemi',
                      value: subscription.billingCycle.label,
                    ),
                    const Divider(height: 1, indent: 64),
                    _InfoRow(
                      icon: Icons.category_outlined,
                      label: 'Kategori',
                      value: subscription.category,
                    ),
                    const Divider(height: 1, indent: 64),
                    SwitchListTile.adaptive(
                      value: subscription.isActive,
                      onChanged: (_) => store.toggleActive(subscription.id),
                      title: Text(
                        'Abonelik aktif',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        subscription.isActive
                            ? 'Aylık toplama dahil ediliyor.'
                            : 'Aylık toplama dahil edilmiyor.',
                      ),
                      secondary: const Icon(
                        Icons.power_settings_new_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ödeme geçmişi',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    'Toplam ${formatCurrencyTotals(subscription.totalPaidByCurrency, emptyCurrencyCode: subscription.currencyCode)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (payments.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Henüz ödeme kaydı yok.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: payments.asMap().entries.map((entry) {
                      return Column(
                        children: [
                          _PaymentHistoryRow(payment: entry.value),
                          if (entry.key < payments.length - 1)
                            const Divider(height: 1, indent: 64),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _recordPayment(
    BuildContext context,
    Subscription subscription,
  ) async {
    await store.recordPayment(subscription.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${formatCurrency(subscription.amount, subscription.currencyCode)} ödeme kaydı eklendi.',
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, Subscription subscription) async {
    final result = await Navigator.of(context).push<Subscription>(
      MaterialPageRoute(
        builder: (_) => AddSubscriptionScreen(
          initial: subscription,
          defaultCurrencyCode: store.defaultCurrencyCode,
        ),
      ),
    );
    if (result != null) await store.update(result);
  }

  Future<void> _delete(BuildContext context, Subscription subscription) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abonelik silinsin mi?'),
        content: Text(
          '${subscription.name} ve ödeme geçmişi kalıcı olarak silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Navigator.of(context).pop();
    await store.delete(subscription.id);
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.subscription});

  final Subscription subscription;

  @override
  Widget build(BuildContext context) {
    final color = Color(subscription.colorValue);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.13),
            Theme.of(context).colorScheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        children: [
          Hero(
            tag: 'logo-${subscription.id}',
            child: ServiceLogo(
              logoKey: subscription.logoKey,
              name: subscription.name,
              color: color,
              size: 78,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            subscription.name,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            '${formatCurrency(subscription.amount, subscription.currencyCode)} / ${subscription.billingCycle == BillingCycle.monthly ? 'ay' : 'yıl'}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: subscription.daysUntilPayment <= 3
                  ? AppColors.warning.withValues(alpha: 0.12)
                  : AppColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              paymentStatus(subscription.daysUntilPayment),
              style: TextStyle(
                color: subscription.daysUntilPayment <= 3
                    ? const Color(0xFFB54708)
                    : AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 15),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryRow extends StatelessWidget {
  const _PaymentHistoryRow({required this.payment});

  final PaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ödeme tamamlandı',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatDate(payment.paidAt),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Text(
            formatCurrency(payment.amount, payment.currencyCode),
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
