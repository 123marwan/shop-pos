import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/product.dart';
import '../util/format.dart';

const List<String> kSuggestedCategories = <String>['بيض', 'عسل', 'زبدة'];
const List<String> kSuggestedUnits = <String>['كيلو', 'علبة', 'كرتونة', 'برطمان', 'دستة'];

Future<void> showProductFormDialog(
  BuildContext context,
  ShopStore store, {
  Product? product,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) => _ProductFormDialog(store: store, product: product),
  );
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({required this.store, this.product});

  final ShopStore store;
  final Product? product;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final Product? product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _categoryController = TextEditingController(text: product?.category ?? '');
    _unitController = TextEditingController(text: product?.unit ?? 'كيلو');
    _priceController = TextEditingController(
      text: product == null ? '' : formatQuantity(product.price),
    );
    _quantityController = TextEditingController(
      text: product == null ? '' : formatQuantity(product.quantity),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final double price = parseNumber(_priceController.text) ?? 0;
    final double quantity = parseNumber(_quantityController.text) ?? 0;
    try {
      final Product? existing = widget.product;
      if (existing == null) {
        await widget.store.addProduct(
          name: _nameController.text,
          category: _categoryController.text,
          unit: _unitController.text,
          price: price,
          quantity: quantity,
        );
      } else {
        await widget.store.updateProduct(
          existing,
          name: _nameController.text,
          category: _categoryController.text,
          unit: _unitController.text,
          price: price,
          quantity: quantity,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الحفظ: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> categories = <String>{
      ...widget.store.categories,
      ...kSuggestedCategories,
    }.toList();
    return AlertDialog(
      title: Text(_isEditing ? 'تعديل صنف' : 'صنف جديد'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'اسم الصنف',
                    hintText: 'مثال: بيض سوبر',
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().isEmpty) ? 'اكتب اسم الصنف' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _categoryController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'النوع',
                    hintText: 'مثال: بيض، عسل، زبدة',
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().isEmpty) ? 'اكتب نوع الصنف' : null,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String category in categories)
                      ActionChip(
                        label: Text(category),
                        onPressed: () => setState(() => _categoryController.text = category),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _unitController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'الوحدة',
                    hintText: 'كيلو / علبة / كرتونة',
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().isEmpty) ? 'اكتب الوحدة' : null,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String unit in kSuggestedUnits)
                      ActionChip(
                        label: Text(unit),
                        onPressed: () => setState(() => _unitController.text = unit),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'السعر ($kCurrencySuffix)',
                          hintText: '0.00',
                        ),
                        validator: (String? value) {
                          final double? parsed = parseNumber(value ?? '');
                          if (parsed == null) return 'اكتب سعراً صحيحاً';
                          if (parsed <= 0) return 'السعر لازم يكون أكبر من صفر';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'الكمية المتاحة',
                          hintText: '0',
                        ),
                        onFieldSubmitted: (_) => _save(),
                        validator: (String? value) {
                          final String text = (value ?? '').trim();
                          if (text.isEmpty) return null;
                          final double? parsed = parseNumber(text);
                          if (parsed == null) return 'اكتب رقماً صحيحاً';
                          if (parsed < 0) return 'الكمية لا تكون سالبة';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'الكمية اختيارية وتنقص تلقائياً مع كل عملية بيع.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ'),
        ),
      ],
    );
  }
}
