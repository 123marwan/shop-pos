import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/product.dart';
import '../util/format.dart';
import 'common.dart';
import 'product_form_dialog.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.store});

  final ShopStore store;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> get _filtered {
    final String query = _query.trim();
    return widget.store.products.where((Product product) {
      if (_category != null && product.category != _category) return false;
      if (query.isEmpty) return true;
      return product.name.contains(query) ||
          product.category.contains(query) ||
          product.unit.contains(query);
    }).toList();
  }

  Map<String, List<Product>> get _grouped {
    final Map<String, List<Product>> groups = <String, List<Product>>{};
    for (final Product product in _filtered) {
      final String key = product.category.trim().isEmpty ? 'بدون نوع' : product.category.trim();
      groups.putIfAbsent(key, () => <Product>[]).add(product);
    }
    final List<String> keys = groups.keys.toList()..sort();
    return <String, List<Product>>{
      for (final String key in keys) key: groups[key]!,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (BuildContext context, Widget? child) {
        final Map<String, List<Product>> groups = _grouped;
        final List<String> categories = widget.store.categories;
        return Column(
          children: <Widget>[
            PageHeader(
              title: 'الأصناف',
              subtitle: '${widget.store.products.length} صنف محفوظ على هذا الجهاز',
              trailing: FilledButton.icon(
                onPressed: () => showProductFormDialog(context, widget.store),
                icon: const Icon(Icons.add),
                label: const Text('صنف جديد'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: <Widget>[
                  TextField(
                    controller: _searchController,
                    onChanged: (String value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو النوع أو الوحدة',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'مسح البحث',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('كل الأنواع'),
                          selected: _category == null,
                          onSelected: (_) => setState(() => _category = null),
                        ),
                        for (final String category in categories)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 8),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: _category == category,
                              onSelected: (_) => setState(
                                () => _category = _category == category ? null : category,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildList(context, groups)),
          ],
        );
      },
    );
  }

  Widget _buildList(BuildContext context, Map<String, List<Product>> groups) {
    if (widget.store.products.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'لا توجد أصناف بعد',
        message: 'أضف أول صنف: الاسم، النوع، الوحدة، السعر والكمية المتاحة.',
        action: FilledButton.icon(
          onPressed: () => showProductFormDialog(context, widget.store),
          icon: const Icon(Icons.add),
          label: const Text('إضافة صنف'),
        ),
      );
    }
    if (groups.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off,
        title: 'لا يوجد صنف مطابق',
        message: 'جرّب كلمة بحث أخرى أو اختر نوعاً مختلفاً.',
      );
    }
    final List<Object> entries = <Object>[];
    groups.forEach((String category, List<Product> items) {
      entries.add(category);
      entries.addAll(items);
    });
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      itemCount: entries.length,
      itemBuilder: (BuildContext context, int index) {
        final Object entry = entries[index];
        if (entry is String) {
          final int count = groups[entry]?.length ?? 0;
          return Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Row(
              children: <Widget>[
                Text(
                  entry,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Text(
                  '$count صنف',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          );
        }
        return _ProductTile(product: entry as Product, store: widget.store);
      },
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product, required this.store});

  final Product product;
  final ShopStore store;

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('حذف الصنف'),
        content: Text('هل تريد حذف "${product.name}"؟ الفواتير المسجلة لن تتأثر.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed == true) {
      await store.deleteProduct(product.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.inventory_2_outlined, size: 20, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    product.name,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${product.unit} • ${formatMoney(product.price)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (product.category.trim().isNotEmpty) ...<Widget>[
              CategoryBadge(label: product.category),
              const SizedBox(width: 12),
            ],
            _QuantityPill(quantity: product.quantity, unit: product.unit),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'تعديل',
              onPressed: () => showProductFormDialog(context, store, product: product),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              tooltip: 'حذف',
              onPressed: () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityPill extends StatelessWidget {
  const _QuantityPill({required this.quantity, required this.unit});

  final double quantity;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isEmpty = quantity <= 0;
    final Color color = isEmpty ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isEmpty ? 'خلص' : 'متاح ${formatQuantity(quantity)} $unit',
        style: theme.textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
