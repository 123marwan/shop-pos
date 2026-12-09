import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/sale.dart';
import '../util/format.dart';
import 'common.dart';

class _Totals {
  double quantity = 0;
  double amount = 0;
  int invoices = 0;
  String unit = '';
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime _from = startOfDay(DateTime.now());
  DateTime _to = startOfDay(DateTime.now());
  String _preset = 'اليوم';

  void _applyPreset(String preset) {
    final DateTime today = startOfDay(DateTime.now());
    setState(() {
      _preset = preset;
      _to = today;
      switch (preset) {
        case 'اليوم':
          _from = today;
        case 'آخر ٧ أيام':
          _from = today.subtract(const Duration(days: 6));
        case 'آخر ٣٠ يوم':
          _from = today.subtract(const Duration(days: 29));
        default:
          break;
      }
    });
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final DateTime today = startOfDay(DateTime.now());
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: today,
      locale: const Locale('ar', 'EG'),
    );
    if (picked == null) return;
    setState(() {
      _preset = 'مخصص';
      if (isFrom) {
        _from = startOfDay(picked);
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = startOfDay(picked);
        if (_to.isBefore(_from)) _from = _to;
      }
    });
  }

  String get _rangeLabel {
    if (isSameDay(_from, _to)) return formatFullDate(_from);
    return '${formatShortDate(_from)} - ${formatShortDate(_to)} ${_to.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final DateTime rangeEnd = _to.add(const Duration(days: 1));
        final List<Sale> sales = widget.store.sales
            .where((Sale sale) =>
                !sale.createdAt.isBefore(_from) && sale.createdAt.isBefore(rangeEnd))
            .toList()
          ..sort((Sale a, Sale b) => b.createdAt.compareTo(a.createdAt));

        double total = 0;
        double units = 0;
        final Map<String, _Totals> byProduct = <String, _Totals>{};
        final Map<String, _Totals> byCategory = <String, _Totals>{};
        final Map<DateTime, _Totals> byDay = <DateTime, _Totals>{};

        for (final Sale sale in sales) {
          total += sale.total;
          units += sale.itemCount;
          final DateTime day = startOfDay(sale.createdAt);
          final _Totals dayTotals = byDay.putIfAbsent(day, () => _Totals());
          dayTotals.amount += sale.total;
          dayTotals.invoices += 1;
          for (final SaleLine line in sale.lines) {
            final _Totals product = byProduct.putIfAbsent(line.productName, () => _Totals());
            product.quantity += line.quantity;
            product.amount += line.total;
            product.unit = line.unit;
            final String category = line.category.trim().isEmpty ? 'بدون نوع' : line.category.trim();
            final _Totals type = byCategory.putIfAbsent(category, () => _Totals());
            type.quantity += line.quantity;
            type.amount += line.total;
            type.unit = line.unit;
          }
        }

        final List<MapEntry<String, _Totals>> productRows = byProduct.entries.toList()
          ..sort((MapEntry<String, _Totals> a, MapEntry<String, _Totals> b) =>
              b.value.amount.compareTo(a.value.amount));
        final List<MapEntry<String, _Totals>> categoryRows = byCategory.entries.toList()
          ..sort((MapEntry<String, _Totals> a, MapEntry<String, _Totals> b) =>
              b.value.amount.compareTo(a.value.amount));
        final List<MapEntry<DateTime, _Totals>> dayRows = byDay.entries.toList()
          ..sort((MapEntry<DateTime, _Totals> a, MapEntry<DateTime, _Totals> b) =>
              b.key.compareTo(a.key));

        return Column(
          children: <Widget>[
            PageHeader(
              title: 'التقارير',
              subtitle: _rangeLabel,
              trailing: Text(
                '${sales.length} فاتورة في الفترة',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: <Widget>[
                  _RangeBar(
                    preset: _preset,
                    from: _from,
                    to: _to,
                    onPreset: _applyPreset,
                    onPickFrom: () => _pickDate(isFrom: true),
                    onPickTo: () => _pickDate(isFrom: false),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: StatCard(
                          label: 'إجمالي المبيعات',
                          value: formatMoney(total),
                          icon: Icons.payments_outlined,
                          highlight: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'عدد الفواتير',
                          value: '${sales.length}',
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'الوحدات المباعة',
                          value: formatQuantity(units),
                          icon: Icons.scale_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'متوسط الفاتورة',
                          value: formatMoney(sales.isEmpty ? 0 : total / sales.length),
                          icon: Icons.trending_up,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'الإجمالي حسب اليوم',
                    child: dayRows.isEmpty
                        ? _emptyLine(context, 'مفيش مبيعات في الفترة دي.')
                        : Column(
                            children: <Widget>[
                              for (final MapEntry<DateTime, _Totals> row in dayRows)
                                _ReportRow(
                                  label: formatFullDate(row.key),
                                  middle: '${row.value.invoices} فاتورة',
                                  amount: formatMoney(row.value.amount),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'الإجمالي حسب النوع',
                    child: categoryRows.isEmpty
                        ? _emptyLine(context, 'مفيش مبيعات في الفترة دي.')
                        : Column(
                            children: <Widget>[
                              for (final MapEntry<String, _Totals> row in categoryRows)
                                _ReportRow(
                                  label: row.key,
                                  middle: formatQuantity(row.value.quantity),
                                  amount: formatMoney(row.value.amount),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'الإجمالي حسب الصنف',
                    child: productRows.isEmpty
                        ? _emptyLine(context, 'مفيش مبيعات في الفترة دي.')
                        : Column(
                            children: <Widget>[
                              for (final MapEntry<String, _Totals> row in productRows)
                                _ReportRow(
                                  label: row.key,
                                  middle:
                                      '${formatQuantity(row.value.quantity)} ${row.value.unit}',
                                  amount: formatMoney(row.value.amount),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'الفواتير',
                    child: sales.isEmpty
                        ? _emptyLine(context, 'مفيش فواتير في الفترة دي.')
                        : Column(
                            children: <Widget>[
                              for (final Sale sale in sales.take(200)) _SaleTile(sale: sale),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Icon(Icons.lock_outline, size: 14, color: theme.colorScheme.outline),
                      const SizedBox(width: 6),
                      Text(
                        'سجل المبيعات محفوظ على الجهاز ومفيش طريقة لحذفه من البرنامج.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptyLine(BuildContext context, String text) => Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.store});

  final ShopStore store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _RangeBar extends StatelessWidget {
  const _RangeBar({
    required this.preset,
    required this.from,
    required this.to,
    required this.onPreset,
    required this.onPickFrom,
    required this.onPickTo,
  });

  final String preset;
  final DateTime from;
  final DateTime to;
  final ValueChanged<String> onPreset;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    const List<String> presets = <String>['اليوم', 'آخر ٧ أيام', 'آخر ٣٠ يوم', 'مخصص'];
    return SectionCard(
      title: 'الفترة',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String option in presets)
                ChoiceChip(
                  label: Text(option),
                  selected: preset == option,
                  onSelected: (_) => onPreset(option),
                  showCheckmark: false,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickFrom,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text('من: ${formatFullDate(from)}', textAlign: TextAlign.start),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickTo,
                  icon: const Icon(Icons.event_available_outlined, size: 18),
                  label: Text('إلى: ${formatFullDate(to)}', textAlign: TextAlign.start),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'اختار الفترة اللي عايز تشوف مبيعاتها، أو دوس على التاريخين لتغييرهم.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.label, required this.middle, required this.amount});

  final String label;
  final String middle;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            middle,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 110,
            child: Text(
              amount,
              textAlign: TextAlign.left,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
        title: Text(
          formatMoney(sale.total),
          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${formatDateTime(sale.createdAt)} · ${formatQuantity(sale.itemCount)} وحدة',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        children: <Widget>[
          for (final SaleLine line in sale.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text('${line.productName} (${line.category})')),
                  Text(
                    '${formatQuantity(line.quantity)} ${line.unit} × ${formatMoney(line.unitPrice)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 18),
                  SizedBox(
                    width: 100,
                    child: Text(
                      formatMoney(line.total),
                      textAlign: TextAlign.left,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
