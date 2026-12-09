import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../util/format.dart';
import 'common.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key, required this.store});

  final ShopStore store;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final List<SaleDraftLine> _cart = <SaleDraftLine>[];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _category;
  bool _saving = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double get _cartTotal =>
      _cart.fold<double>(0, (double sum, SaleDraftLine line) => sum + line.total);

  double get _cartCount =>
      _cart.fold<double>(0, (double sum, SaleDraftLine line) => sum + line.quantity);

  List<Product> get _filtered {
    final String query = _query.trim();
    return widget.store.products.where((Product product) {
      if (_category != null && product.category != _category) return false;
      if (query.isEmpty) return true;
      return product.name.contains(query) || product.category.contains(query);
    }).toList();
  }

  void _addToCart(Product product) {
    setState(() {
      for (final SaleDraftLine line in _cart) {
        if (line.product.id == product.id) {
          line.quantity += 1;
          return;
        }
      }
      _cart.add(SaleDraftLine(product: product));
    });
  }

  void _changeQuantity(SaleDraftLine line, double delta) {
    setState(() {
      line.quantity += delta;
      if (line.quantity <= 0) _cart.remove(line);
    });
  }

  void _clearCart() {
    setState(_cart.clear);
  }

  Future<void> _completeSale() async {
    final double total = _cartTotal;
    final List<SaleDraftLine> overStock = _cart
        .where((SaleDraftLine line) => line.quantity > line.product.quantity)
        .toList();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('تأكيد البيع'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('الإجمالي: ${formatMoney(total)}'),
            const SizedBox(height: 8),
            Text('عدد الأصناف: ${_cart.length} • عدد الوحدات: ${formatQuantity(_cartCount)}'),
            if (overStock.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'تنبيه: الكمية المتاحة أقل من المطلوب في: ${overStock.map((SaleDraftLine l) => l.product.name).join('، ')}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تأكيد البيع'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _saving = true);
    try {
      await widget.store.recordSale(_cart);
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تسجيل البيع: ${formatMoney(total)}')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تسجيل البيع: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (BuildContext context, Widget? child) {
        return Column(
          children: <Widget>[
            PageHeader(
              title: 'البيع',
              subtitle: formatFullDate(DateTime.now()),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'مبيعات اليوم: ${formatMoney(widget.store.totalOn(DateTime.now()))}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildCartPanel(context),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: _buildPicker(context)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCartPanel(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: 380,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  'الفاتورة',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                if (_cart.isNotEmpty)
                  Text(
                    '${_cart.length} صنف',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const Spacer(),
                if (_cart.isNotEmpty)
                  TextButton.icon(
                    onPressed: _saving ? null : _clearCart,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: const Text('تفريغ'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: _cart.isEmpty
                    ? const EmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: 'الفاتورة فاضية',
                        message: 'دوس على أي صنف من القائمة عشان تضيفه للفاتورة.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(8),
                        itemCount: _cart.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (BuildContext context, int index) =>
                            _buildCartLine(context, _cart[index]),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text('الإجمالي', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      Text(
                        formatMoney(_cartTotal),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _cart.isEmpty || _saving ? null : _completeSale,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(_saving ? 'جارٍ التسجيل...' : 'إتمام البيع'),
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

  Widget _buildCartLine(BuildContext context, SaleDraftLine line) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  line.product.name,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatMoney(line.product.price)} / ${line.product.unit}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          _StepperButton(
            icon: Icons.remove,
            onPressed: () => _changeQuantity(line, -1),
            tooltip: 'تقليل',
          ),
          SizedBox(
            width: 36,
            child: Text(
              formatQuantity(line.quantity),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          _StepperButton(
            icon: Icons.add,
            onPressed: () => _changeQuantity(line, 1),
            tooltip: 'زيادة',
          ),
          SizedBox(
            width: 84,
            child: Text(
              formatMoney(line.total),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPicker(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Product> products = _filtered;
    final List<String> categories = widget.store.categories;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (String value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'ابحث عن صنف لإضافته',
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
          const SizedBox(height: 12),
          Expanded(
            child: widget.store.products.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'مفيش أصناف',
                    message: 'روح لصفحة "الأصناف" وأضف أصنافك وأسعارها الأول.',
                  )
                : products.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: 'لا يوجد صنف مطابق',
                        message: 'جرّب كلمة بحث أخرى.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.only(bottom: 8),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisExtent: 132,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: products.length,
                        itemBuilder: (BuildContext context, int index) =>
                            _buildProductCard(context, products[index], theme),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Product product, ThemeData theme) {
    final bool outOfStock = product.quantity <= 0;
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _addToCart(product),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.category,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      formatMoney(product.price),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Text(
                    outOfStock ? 'خلص' : '${formatQuantity(product.quantity)} ${product.unit}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: outOfStock ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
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

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onPressed, required this.tooltip});

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      padding: EdgeInsets.zero,
      icon: Icon(icon),
    );
  }
}
