import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/sale.dart';
import '../util/format.dart';
import 'common.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.store});

  final ShopStore store;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ProductTotal {
  double quantity = 0;
  double amount = 0;
  String unit = '';
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime _day = startOfDay(DateTime.now());

  bool get _isToday => isSameDay(_day, DateTime.now());

  void _shiftDay(int days) {
    setState(() => _day = startOfDay(_day.add(Duration(days: days))));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (BuildContext context, Widget? child) {
        final List<Sale> daySales = widget.store.salesOn(_day);
        final double dayTotal = daySales.fold<double>(0, (double sum, Sale sale) => sum + sale.total);
        final double dayItems = daySales.fold<double>(0, (double sum, Sale sale) => sum + sale.itemCount);
        final Map<String, _ProductTotal> perProduct = <String, _ProductTotal>{};
        for (final Sale sale in daySales) {
          for (final SaleLine line in sale.lines) {
            final _ProductTotal total = perProduct.putIfAbsent(line.productName, () => _ProductTotal());
            total.quantity += line.quantity;
            total.amount += line.total;
            total.unit = line.unit;
          }
        }
        final List<MapEntry<String, _ProductTotal>> productRows = perProduct.entries.toList()
          ..sort((MapEntry<String, _ProductTotal> a, MapEntry<String, _ProductTotal> b) =>
              b.value.amount.compareTo(a.value.amount));

        return Column(
          children: <Widget>[
            PageHeader(
              title: 'التقارير',
              subtitle: formatFullDate(_day),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: 'اليوم السابق',
                    onPressed: () => _shiftDay(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  TextButton(
                    onPressed: _isToday ? null : () => setState(() => _day = startOfDay(DateTime.now())),
                    child: const Text('اليوم'),
                  ),
                  IconButton(
                    tooltip: 'اليوم التالي',
                    onPressed: _isToday ? null : () => _shiftDay(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: StatCard(
                          label: 'إجمالي مبيعات اليوم',
                          value: formatMoney(dayTotal),
                          icon: Icons.payments_outlined,
                          highlight: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'عدد الفواتير',
                          value: '${daySales.length}',
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'عدد الوحدات المباعة',
                          value: formatQuantity(dayItems),
                          icon: Icons.scale_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          label: 'متوسط الفاتورة',
                          value: formatMoney(daySales.isEmpty ? 0 : dayTotal / daySales.length),
                          icon: Icons.trending_up,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'مبيعات آخر 7 أيام',
                    child: _WeeklyBars(store: widget.store, selectedDay: _day),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'تفاصيل اليوم حسب الصنف',
                    child: productRows.isEmpty
                        ? Text(
                            'لا توجد مبيعات مسجلة في هذا اليوم.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          )
                        : Column(
                            children: <Widget>[
                              for (final MapEntry<String, _ProductTotal> row in productRows)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          row.key,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 120,
                                        child: Text(
                                          '${formatQuantity(row.value.quantity)} ${row.value.unit}',
                                          textAlign: TextAlign.end,
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 120,
                                        child: Text(
                                          formatMoney(row.value.amount),
                                          textAlign: TextAlign.end,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'فواتير اليوم',
                    child: daySales.isEmpty
                        ? Text(
                            'لسه مفيش فواتير في اليوم ده.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          )
                        : Column(
                            children: <Widget>[
                              for (final Sale sale in daySales) _SaleTile(sale: sale),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline,
                        size: 14,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'سجل المبيعات محفوظ على الجهاز ومفيش طريقة لحذفه من البرنامج.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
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
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.store, required this.selectedDay});

  final ShopStore store;
  final DateTime selectedDay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime today = startOfDay(DateTime.now());
    final List<DateTime> days = <DateTime>[
      for (int i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final List<double> totals = <double>[
      for (final DateTime day in days) store.totalOn(day),
    ];
    final double maxTotal = totals.fold<double>(0, (double best, double value) => value > best ? value : best);
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int i = 0; i < days.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      totals[i] == 0 ? '-' : formatQuantity(totals[i]),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: maxTotal == 0 ? 6 : (totals[i] / maxTotal) * 96 + 6,
                      decoration: BoxDecoration(
                        color: isSameDay(days[i], selectedDay)
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatShortDate(days[i]),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isSameDay(days[i], selectedDay)
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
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
        childrenPadding: const EdgeInsets.only(bottom: 8),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.receipt_outlined, size: 18, color: theme.colorScheme.primary),
        ),
        title: Text(
          'فاتورة ${formatTime(sale.createdAt)}',
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${sale.lines.length} صنف • ${formatQuantity(sale.itemCount)} وحدة',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        trailing: Text(
          formatMoney(sale.total),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        children: <Widget>[
          for (final SaleLine line in sale.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(line.productName, style: theme.textTheme.bodySmall)),
                  SizedBox(
                    width: 110,
                    child: Text(
                      '${formatQuantity(line.quantity)} ${line.unit} × ${formatMoney(line.unitPrice)}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: Text(
                      formatMoney(line.total),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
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
