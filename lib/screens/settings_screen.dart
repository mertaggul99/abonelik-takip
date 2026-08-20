import 'package:flutter/material.dart';

import '../data/subscription_store.dart';
import '../models/subscription.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});

  final SubscriptionStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Ayarlar')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              const _SectionLabel('GÖRÜNÜM'),
              Card(
                child: SwitchListTile.adaptive(
                  value: store.darkMode,
                  onChanged: store.setDarkMode,
                  secondary: const _SettingsIcon(
                    icon: Icons.dark_mode_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Koyu mod'),
                  subtitle: Text(
                    store.darkMode
                        ? 'Koyu görünüm kullanılıyor.'
                        : 'Açık görünüm kullanılıyor.',
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('ÖDEME HATIRLATMALARI'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      value: store.notificationsEnabled,
                      onChanged: store.setNotificationsEnabled,
                      secondary: const _SettingsIcon(
                        icon: Icons.notifications_active_outlined,
                        color: AppColors.warning,
                      ),
                      title: const Text('Bildirimleri aç'),
                      subtitle: const Text(
                        'Yaklaşan abonelik ödemelerini hatırlatır.',
                      ),
                    ),
                    const Divider(height: 1, indent: 72),
                    ListTile(
                      enabled: store.notificationsEnabled,
                      leading: const _SettingsIcon(
                        icon: Icons.schedule_rounded,
                        color: AppColors.success,
                      ),
                      title: const Text('Ne zaman hatırlatılsın?'),
                      subtitle: Text(_reminderLabel(store.reminderDays)),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: store.reminderDays,
                          borderRadius: BorderRadius.circular(14),
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('Aynı gün')),
                            DropdownMenuItem(value: 1, child: Text('1 gün')),
                            DropdownMenuItem(value: 3, child: Text('3 gün')),
                            DropdownMenuItem(value: 7, child: Text('7 gün')),
                            DropdownMenuItem(value: 14, child: Text('14 gün')),
                          ],
                          onChanged: store.notificationsEnabled
                              ? (value) {
                                  if (value != null)
                                    store.setReminderDays(value);
                                }
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('PARA BİRİMİ'),
              Card(
                child: ListTile(
                  leading: const _SettingsIcon(
                    icon: Icons.currency_exchange_rounded,
                    color: Color(0xFF1570EF),
                  ),
                  title: const Text('Varsayılan para birimi'),
                  subtitle: const Text('Yeni aboneliklerde otomatik seçilir.'),
                  trailing: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: store.defaultCurrencyCode,
                      borderRadius: BorderRadius.circular(14),
                      items: supportedCurrencies
                          .map(
                            (currency) => DropdownMenuItem(
                              value: currency.code,
                              child: Text(
                                '${currency.symbol} ${currency.code}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          store.setDefaultCurrencyCode(value);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('VERİLER'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const _SettingsIcon(
                        icon: Icons.storage_rounded,
                        color: AppColors.success,
                      ),
                      title: const Text('Cihazda saklanıyor'),
                      subtitle: Text(
                        '${store.subscriptions.length} abonelik ve ödeme geçmişi',
                      ),
                    ),
                    const Divider(height: 1, indent: 72),
                    ListTile(
                      onTap: () => _confirmClear(context),
                      leading: const _SettingsIcon(
                        icon: Icons.delete_sweep_outlined,
                        color: AppColors.danger,
                      ),
                      title: const Text(
                        'Tüm verileri sil',
                        style: TextStyle(color: AppColors.danger),
                      ),
                      subtitle: const Text(
                        'Abonelikler ve ödeme geçmişi silinir.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('HAKKINDA'),
              Card(
                child: ListTile(
                  onTap: () => _showAbout(context),
                  leading: const _SettingsIcon(
                    icon: Icons.info_outline_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Aboneliklerim'),
                  subtitle: const Text(
                    'Sürüm 1.0.0 • Gizlilik ve uygulama bilgisi',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _reminderLabel(int days) {
    if (days == 0) return 'Ödeme günü saat 10.00’da';
    return 'Ödemeden $days gün önce saat 10.00’da';
  }

  Future<void> _confirmClear(BuildContext context) async {
    if (store.subscriptions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silinecek abonelik verisi bulunmuyor.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.danger,
          size: 34,
        ),
        title: const Text('Tüm veriler silinsin mi?'),
        content: const Text(
          'Aboneliklerin, ödeme geçmişin ve ayarların kalıcı olarak silinecek. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Tümünü sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.clearAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tüm uygulama verileri silindi.')),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Aboneliklerim',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.account_balance_wallet_rounded,
          color: Colors.white,
          size: 29,
        ),
      ),
      children: const [
        Text(
          'Aboneliklerini, ödeme tarihlerini ve harcamalarını tek yerde takip etmeni sağlar. Verilerin bu cihazda saklanır ve başka bir sunucuya gönderilmez.',
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 9),
      child: Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 21),
    );
  }
}
