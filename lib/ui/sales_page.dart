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
          line.quantity = line.quantity + 1;
          return;
        }
      }
      _cart.add(SaleDraftLine(product: product));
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
                'تنبيه: الكمية في المخزن أقل من المطلوب في: ${overStock.map((SaleDraftLine l) => l.product.name).join('، ')}. بعد إتمام البيع هتكون الكمية صفر.',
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
    return _CartLineTile(
      key: ValueKey<String>(line.product.id),
      line: line,
      onRemove: () => setState(() => _cart.remove(line)),
      onChanged: () => setState(() {}),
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ProductThumb(
                    file: widget.store.imageFileSync(product),
                    size: 36,
                    radius: 8,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          product.category,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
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

/// سطر في الفاتورة: يبيع بالكمية (نص كيلو) أو بالمبلغ (٢٠ جنيه).
class _CartLineTile extends StatefulWidget {
  const _CartLineTile({
    super.key,
    required this.line,
    required this.onRemove,
    required this.onChanged,
  });

  final SaleDraftLine line;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  State<_CartLineTile> createState() => _CartLineTileState();
}

class _CartLineTileState extends State<_CartLineTile> {
  late final TextEditingController _controller =
      TextEditingController(text: formatQuantity(widget.line.quantity));
  late final FocusNode _focusNode = FocusNode();
  bool _byAmount = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) _commit();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _syncText() {
    _controller.text = formatQuantity(_byAmount ? widget.line.total : widget.line.quantity);
  }

  void _commit() {
    final double? parsed = parseNumber(_controller.text);
    if (parsed == null) {
      _syncText();
      return;
    }
    if (parsed <= 0) {
      widget.onRemove();
      return;
    }
    setState(() {
      if (_byAmount) {
        widget.line.amount = parsed;
      } else {
        widget.line.quantity = parsed;
      }
      // للأصناف بالقطعة بنسيب المبلغ اللي اتكتب زي ما هو، والسطر اللي تحته
      // بيوضّح الكام قطعة اتحسبت والباقي كام.
      if (!(_byAmount && widget.line.product.wholeUnitsOnly)) _syncText();
    });
    if (widget.line.quantity <= 0) {
      widget.onRemove();
      return;
    }
    widget.onChanged();
  }

  void _step(double delta) {
    if (_byAmount) {
      widget.line.amount = widget.line.total + delta;
      if ((widget.line.amount ?? 0) <= 0) {
        widget.onRemove();
        return;
      }
    } else {
      widget.line.quantity = widget.line.quantity + delta;
      if (widget.line.quantity <= 0) {
        widget.onRemove();
        return;
      }
    }
    setState(_syncText);
    widget.onChanged();
  }

  void _setMode(bool byAmount) {
    if (byAmount && widget.line.product.price <= 0) return;
    setState(() {
      _byAmount = byAmount;
      widget.line.amount = byAmount ? widget.line.total : null;
      _syncText();
    });
    widget.onChanged();
  }

  /// سطر توضيحي تحت خانة المبلغ: كام قطعة، وبكام، والباقي من المبلغ لو الصنف بالقطعة.
  String _amountHint(SaleDraftLine line) {
    final String base =
        '= ${formatQuantity(line.quantity)} ${line.product.unit} بـ ${formatMoney(line.total)}';
    final double? requested = line.requestedAmount;
    if (line.product.wholeUnitsOnly && requested != null) {
      final double rest = roundMoney(requested - line.total);
      if (rest > 0.004) return '$base · الباقي ${formatMoney(rest)}';
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SaleDraftLine line = widget.line;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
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
              Text(
                formatMoney(line.total),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              _SaleModeToggle(byAmount: _byAmount, onChanged: _setMode),
              const SizedBox(width: 6),
              _StepperButton(
                icon: Icons.remove,
                onPressed: () => _step(-1),
                tooltip: 'تقليل',
              ),
              SizedBox(
                width: 78,
                child: TextField(
                  key: const Key('cart-quantity'),
                  controller: _controller,
                  focusNode: _focusNode,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    border: const OutlineInputBorder(),
                    suffixText: _byAmount ? kCurrencySuffix : line.product.unit,
                    suffixStyle: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onSubmitted: (_) => _commit(),
                ),
              ),
              _StepperButton(
                icon: Icons.add,
                onPressed: () => _step(1),
                tooltip: 'زيادة',
              ),
            ],
          ),
          if (_byAmount)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 4),
              child: Text(
                _amountHint(line),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// اختيار سريع بين البيع بالكمية والبيع بالمبلغ.
class _SaleModeToggle extends StatelessWidget {
  const _SaleModeToggle({required this.byAmount, required this.onChanged});

  final bool byAmount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    Widget option(String label, bool value) {
      final bool selected = byAmount == value;
      return InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[option('كمية', false), option('مبلغ', true)],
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
