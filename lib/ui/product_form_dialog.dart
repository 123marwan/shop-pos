import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../data/shop_store.dart';
import '../models/product.dart';
import '../util/format.dart';
import 'common.dart';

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
  File? _pickedImage;
  bool _saving = false;
  bool _wholeOnly = false;
  bool _wholeTouched = false;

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
    _wholeOnly = product?.wholeUnitsOnly ?? !unitAllowsFractions(_unitController.text);
    _unitController.addListener(_followUnit);
  }

  /// لو المستخدم مالمسش الاختيار، بنخمّنه من الوحدة: كيلو/لتر فيها كسور، بيضة/علبة لأ.
  void _followUnit() {
    if (_wholeTouched) return;
    final bool next = !unitAllowsFractions(_unitController.text);
    if (next != _wholeOnly) setState(() => _wholeOnly = next);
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

  Future<void> _pickImage() async {
    const XTypeGroup images = XTypeGroup(
      label: 'صور',
      extensions: <String>['jpg', 'jpeg', 'png', 'webp', 'bmp'],
    );
    final XFile? picked = await openFile(acceptedTypeGroups: <XTypeGroup>[images]);
    if (picked == null) return;
    setState(() => _pickedImage = File(picked.path));
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final double price = roundMoney(parseNumber(_priceController.text) ?? 0);
    final double quantity = roundQuantity(parseNumber(_quantityController.text) ?? 0);
    try {
      final Product? existing = widget.product;
      late final Product saved;
      if (existing == null) {
        saved = await widget.store.addProduct(
          name: _nameController.text,
          category: _categoryController.text,
          unit: _unitController.text,
          price: price,
          quantity: quantity,
          wholeUnitsOnly: _wholeOnly,
        );
      } else {
        await widget.store.updateProduct(
          existing,
          name: _nameController.text,
          category: _categoryController.text,
          unit: _unitController.text,
          price: price,
          quantity: quantity,
          wholeUnitsOnly: _wholeOnly,
        );
        saved = existing;
      }
      final File? image = _pickedImage;
      if (image != null) {
        await widget.store.setProductImage(saved, image);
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
    final Product? product = widget.product;
    final File? preview =
        _pickedImage ?? (product == null ? null : widget.store.imageFileSync(product));
    return AlertDialog(
      title: Text(_isEditing ? 'تعديل صنف' : 'صنف جديد'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ProductThumb(file: preview, size: 64, radius: 12),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'صورة الصنف',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'اختيارية. بتظهر في قائمة الأصناف وعلى شبكة البيع.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(preview == null ? 'اختيار صورة' : 'تغيير الصورة'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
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
                    labelText: 'نوع الصنف',
                    hintText: 'مثال: بيض، عسل، زبدة',
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().isEmpty) ? 'اكتب نوع الصنف' : null,
                ),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: _categoryController,
                  builder: (BuildContext context, Widget? child) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final String category in categories)
                        _ChoiceTile(
                          label: category,
                          selected: _categoryController.text.trim() == category,
                          onTap: () => setState(() => _categoryController.text = category),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _unitController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'وحدة البيع',
                    hintText: 'كيلو / علبة / كرتونة',
                  ),
                  validator: (String? value) =>
                      (value == null || value.trim().isEmpty) ? 'اكتب الوحدة' : null,
                ),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: _unitController,
                  builder: (BuildContext context, Widget? child) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final String unit in kSuggestedUnits)
                        _ChoiceTile(
                          label: unit,
                          selected: _unitController.text.trim() == unit,
                          onTap: () => setState(() => _unitController.text = unit),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  key: const Key('whole-units-only'),
                  value: _wholeOnly,
                  onChanged: (bool value) => setState(() {
                    _wholeTouched = true;
                    _wholeOnly = value;
                  }),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('يتباع بالقطعة بس'),
                  subtitle: const Text('الكمية تبقى عدد قطع كامل (3 بيضات مش 3.75)، ومفيش كسور في الفاتورة.'),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'سعر الوحدة ($kCurrencySuffix)',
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
                          labelText: 'المتوفر في المخزن',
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.info_outline,
                      size: 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'المتوفر في المخزن = عدد الوحدات اللي عندك دلوقتي. بيقل تلقائياً مع كل عملية بيع.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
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

/// زر اختيار واضح: المختار بلون العلامة ونص أبيض وعلامة صح، وغير المختار بحد رمادي ونص باهت.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color background = selected ? theme.colorScheme.primary : theme.colorScheme.surface;
    final Color foreground =
        selected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant;
    return Material(
      color: background,
      elevation: selected ? 2 : 0,
      shadowColor: theme.colorScheme.primary.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? theme.colorScheme.primary : theme.colorScheme.outline,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        focusColor: theme.colorScheme.primary.withValues(alpha: 0.10),
        hoverColor: theme.colorScheme.primary.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (selected) ...<Widget>[
                Icon(Icons.check_circle, size: 16, color: foreground),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
