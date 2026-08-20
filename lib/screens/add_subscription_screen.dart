import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/subscription.dart';
import '../theme/app_theme.dart';
import '../widgets/service_logo.dart';

class ServicePreset {
  const ServicePreset({
    required this.name,
    required this.logoKey,
    required this.color,
    required this.category,
  });

  final String name;
  final String logoKey;
  final Color color;
  final String category;
}

const servicePresets = [
  ServicePreset(
    name: 'Netflix',
    logoKey: 'netflix',
    color: Color(0xFFE50914),
    category: 'Eğlence',
  ),
  ServicePreset(
    name: 'Spotify',
    logoKey: 'spotify',
    color: Color(0xFF1DB954),
    category: 'Müzik',
  ),
  ServicePreset(
    name: 'YouTube',
    logoKey: 'youtube',
    color: Color(0xFFFF0033),
    category: 'Eğlence',
  ),
  ServicePreset(
    name: 'iCloud+',
    logoKey: 'icloud',
    color: Color(0xFF50A9F7),
    category: 'Bulut',
  ),
  ServicePreset(
    name: 'Prime',
    logoKey: 'prime',
    color: Color(0xFF00A8E1),
    category: 'Eğlence',
  ),
  ServicePreset(
    name: 'Disney+',
    logoKey: 'disney',
    color: Color(0xFF143A72),
    category: 'Eğlence',
  ),
  ServicePreset(
    name: 'Canva',
    logoKey: 'canva',
    color: Color(0xFF7D2AE8),
    category: 'İş',
  ),
  ServicePreset(
    name: 'Exxen',
    logoKey: 'exxen',
    color: Color(0xFFFFD500),
    category: 'Eğlence',
  ),
];

class AddSubscriptionScreen extends StatefulWidget {
  const AddSubscriptionScreen({
    super.key,
    this.initial,
    this.defaultCurrencyCode = 'TRY',
  });

  final Subscription? initial;
  final String defaultCurrencyCode;

  @override
  State<AddSubscriptionScreen> createState() => _AddSubscriptionScreenState();
}

class _AddSubscriptionScreenState extends State<AddSubscriptionScreen> {
  static const _categories = [
    'Eğlence',
    'Müzik',
    'Bulut',
    'İş',
    'Eğitim',
    'Sağlık',
    'Diğer',
  ];
  static const _colors = [
    Color(0xFF6157E8),
    Color(0xFFE5484D),
    Color(0xFF12A779),
    Color(0xFF1570EF),
    Color(0xFFF79009),
    Color(0xFF7D2AE8),
    Color(0xFF16152D),
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late BillingCycle _cycle;
  late String _currencyCode;
  late DateTime _nextPayment;
  late String _category;
  late String _logoKey;
  late Color _selectedColor;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _amountController = TextEditingController(
      text: initial == null
          ? ''
          : initial.amount.toStringAsFixed(2).replaceAll('.', ','),
    );
    _cycle = initial?.billingCycle ?? BillingCycle.monthly;
    _currencyCode = initial?.currencyCode ?? widget.defaultCurrencyCode;
    _nextPayment =
        initial?.nextPayment ?? DateTime.now().add(const Duration(days: 7));
    _category = initial?.category ?? _categories.first;
    _logoKey = initial?.logoKey ?? 'custom';
    _selectedColor = Color(initial?.colorValue ?? AppColors.primary.toARGB32());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Aboneliği düzenle' : 'Yeni abonelik'),
        actions: [
          TextButton(
            onPressed: _submit,
            child: Text(
              _isEditing ? 'Kaydet' : 'Ekle',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              if (!_isEditing) ...[
                const _SectionTitle(
                  title: 'Popüler servisler',
                  subtitle: 'Logoyu otomatik seçmek için bir servise dokun.',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: servicePresets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final preset = servicePresets[index];
                      final selected = _logoKey == preset.logoKey;
                      return _PresetButton(
                        preset: preset,
                        selected: selected,
                        onTap: () => _selectPreset(preset),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 26),
              ],
              const _SectionTitle(
                title: 'Abonelik bilgileri',
                subtitle: 'Tutar ve ödeme dönemini ekle.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Servis adı',
                  hintText: 'Örn. Netflix',
                  prefixIcon: Icon(Icons.apps_rounded),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Servis adını yazmalısın.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Ödeme tutarı',
                  hintText: '0,00',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  suffixText: currencyOption(_currencyCode).symbol,
                ),
                validator: (value) {
                  final amount = _parseAmount(value ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Geçerli bir tutar gir.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _currencyCode,
                decoration: const InputDecoration(
                  labelText: 'Para birimi',
                  prefixIcon: Icon(Icons.currency_exchange_rounded),
                ),
                items: supportedCurrencies
                    .map(
                      (currency) => DropdownMenuItem(
                        value: currency.code,
                        child: Text(
                          '${currency.symbol}  ${currency.name} (${currency.code})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _currencyCode = value);
                },
              ),
              const SizedBox(height: 14),
              SegmentedButton<BillingCycle>(
                segments: BillingCycle.values
                    .map(
                      (cycle) => ButtonSegment(
                        value: cycle,
                        label: Text(cycle.label),
                        icon: Icon(
                          cycle == BillingCycle.monthly
                              ? Icons.calendar_view_month_rounded
                              : Icons.calendar_today_rounded,
                        ),
                      ),
                    )
                    .toList(),
                selected: {_cycle},
                onSelectionChanged: (selection) {
                  setState(() => _cycle = selection.first);
                },
                style: const ButtonStyle(
                  visualDensity: VisualDensity(vertical: 2),
                ),
              ),
              const SizedBox(height: 14),
              _DateField(date: _nextPayment, onTap: _pickDate),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 26),
              const _SectionTitle(
                title: 'Logo rengi',
                subtitle: 'Özel aboneliklerin için bir vurgu rengi seç.',
              ),
              const SizedBox(height: 14),
              Row(
                children: _colors.map((color) {
                  final selected =
                      color.toARGB32() == _selectedColor.toARGB32();
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedColor = color;
                        if (_logoKey != 'custom') _logoKey = 'custom';
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 42,
                        margin: const EdgeInsets.only(right: 7),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: selected ? 3 : 0,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.35),
                                    blurRadius: 0,
                                    spreadRadius: 3,
                                  ),
                                ]
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _submit,
                icon: Icon(
                  _isEditing ? Icons.check_rounded : Icons.add_rounded,
                ),
                label: Text(
                  _isEditing ? 'Değişiklikleri kaydet' : 'Aboneliği ekle',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectPreset(ServicePreset preset) {
    setState(() {
      _nameController.text = preset.name;
      _logoKey = preset.logoKey;
      _selectedColor = preset.color;
      _category = preset.category;
    });
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _nextPayment,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'SONRAKİ ÖDEME TARİHİ',
      cancelText: 'VAZGEÇ',
      confirmText: 'SEÇ',
    );
    if (selected != null && mounted) {
      setState(() => _nextPayment = selected);
    }
  }

  double? _parseAmount(String input) {
    return double.tryParse(input.trim().replaceAll(',', '.'));
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final initial = widget.initial;
    final subscription = Subscription(
      id: initial?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      amount: _parseAmount(_amountController.text)!,
      billingCycle: _cycle,
      nextPayment: DateTime(
        _nextPayment.year,
        _nextPayment.month,
        _nextPayment.day,
      ),
      category: _category,
      logoKey: _logoKey,
      colorValue: _selectedColor.toARGB32(),
      isActive: initial?.isActive ?? true,
      payments: initial?.payments ?? const [],
      currencyCode: _currencyCode,
    );
    Navigator.of(context).pop(subscription);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final ServicePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: preset.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ServiceLogo(
                logoKey: preset.logoKey,
                name: preset.name,
                color: preset.color,
                size: 48,
              ),
              const SizedBox(height: 8),
              Text(
                preset.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Sonraki ödeme tarihi',
          prefixIcon: Icon(Icons.event_outlined),
          suffixIcon: Icon(Icons.expand_more_rounded),
        ),
        child: Text(
          formatDate(date),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
