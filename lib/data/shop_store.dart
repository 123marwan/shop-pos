import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/product.dart';
import '../models/sale.dart';
import '../util/format.dart';

/// كل بيانات المحل محفوظة في ملفات على الجهاز نفسه (بدون إنترنت وبدون سيرفر).
///
/// - products.json : الأصناف والأسعار والكميات
/// - sales.json    : سجل المبيعات، يُضاف إليه فقط ولا يُحذف منه
class ShopStore extends ChangeNotifier {
  ShopStore({Directory? directory}) : _directory = directory;

  Directory? _directory;
  final List<Product> _products = <Product>[];
  final List<Sale> _sales = <Sale>[];
  bool _isLoading = true;
  String? _loadError;

  List<Product> get products => List<Product>.unmodifiable(_products);
  List<Sale> get sales => List<Sale>.unmodifiable(_sales);
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  List<String> get categories {
    final Set<String> names = <String>{};
    for (final Product product in _products) {
      final String category = product.category.trim();
      if (category.isNotEmpty) names.add(category);
    }
    final List<String> sorted = names.toList()..sort();
    return sorted;
  }

  Future<Directory> _dataDirectory() async {
    final Directory? existing = _directory;
    if (existing != null) {
      if (!await existing.exists()) await existing.create(recursive: true);
      return existing;
    }
    final Directory directory = await getApplicationSupportDirectory();
    if (!await directory.exists()) await directory.create(recursive: true);
    _directory = directory;
    return directory;
  }

  File _file(Directory directory, String name) =>
      File('${directory.path}${Platform.pathSeparator}$name');

  Future<Directory> _imagesDirectory() async {
    final Directory base = await _dataDirectory();
    final Directory images = Directory('${base.path}${Platform.pathSeparator}images');
    if (!await images.exists()) await images.create(recursive: true);
    return images;
  }

  /// ملف صورة الصنف بشكل متزامن للرسم المباشر في الواجهة.
  File? imageFileSync(Product product) {
    final String? name = product.imageFileName;
    final Directory? base = _directory;
    if (name == null || name.isEmpty || base == null) return null;
    final File file = File(
      '${base.path}${Platform.pathSeparator}images${Platform.pathSeparator}$name',
    );
    return file.existsSync() ? file : null;
  }

  /// ملف صورة الصنف على القرص، أو null لو مفيش صورة.
  Future<File?> productImageFile(Product product) async {
    final String? name = product.imageFileName;
    if (name == null || name.isEmpty) return null;
    final Directory images = await _imagesDirectory();
    final File file = File('${images.path}${Platform.pathSeparator}$name');
    return await file.exists() ? file : null;
  }

  /// ينسخ الصورة المختارة جوه مجلد بيانات البرنامج ويربطها بالصنف.
  Future<void> setProductImage(Product product, File source) async {
    final Directory images = await _imagesDirectory();
    final String extension = _extensionOf(source.path);
    final String name = '${product.id}$extension';
    final File target = File('${images.path}${Platform.pathSeparator}$name');
    await source.copy(target.path);
    final String? previous = product.imageFileName;
    product
      ..imageFileName = name
      ..updatedAt = DateTime.now();
    if (previous != null && previous.isNotEmpty && previous != name) {
      final File old = File('${images.path}${Platform.pathSeparator}$previous');
      if (await old.exists()) await old.delete();
    }
    await _saveProducts();
    notifyListeners();
  }

  String _extensionOf(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '.jpg';
    final String extension = path.substring(dot).toLowerCase();
    const List<String> allowed = <String>['.jpg', '.jpeg', '.png', '.webp', '.bmp'];
    return allowed.contains(extension) ? extension : '.jpg';
  }

  Future<dynamic> _readJson(File file) async {
    if (!await file.exists()) return null;
    final String raw = await file.readAsString();
    if (raw.trim().isEmpty) return null;
    return jsonDecode(raw);
  }

  Future<void> _writeJson(File file, Object data) async {
    final String text = const JsonEncoder.withIndent('  ').convert(data);
    final File temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    try {
      if (await file.exists()) await file.delete();
      await temp.rename(file.path);
    } catch (_) {
      await file.writeAsString(text, flush: true);
      if (await temp.exists()) await temp.delete();
    }
  }

  List<Product> _parseProducts(dynamic data) {
    final List<Object?> entries = <Object?>[];
    if (data is List) {
      entries.addAll(data);
    } else if (data is Map<String, dynamic> && data['products'] is List) {
      entries.addAll(data['products'] as List<dynamic>);
    }
    final List<Product> items = <Product>[];
    for (final Object? entry in entries) {
      if (entry is Map<String, dynamic>) items.add(Product.fromJson(entry));
    }
    return items;
  }

  List<Sale> _parseSales(dynamic data) {
    final List<Object?> entries = <Object?>[];
    if (data is List) {
      entries.addAll(data);
    } else if (data is Map<String, dynamic> && data['sales'] is List) {
      entries.addAll(data['sales'] as List<dynamic>);
    }
    final List<Sale> items = <Sale>[];
    for (final Object? entry in entries) {
      if (entry is Map<String, dynamic>) items.add(Sale.fromJson(entry));
    }
    return items;
  }

  Future<void> load() async {
    _isLoading = true;
    _loadError = null;
    try {
      final Directory directory = await _dataDirectory();
      final dynamic productsJson = await _readJson(_file(directory, 'products.json'));
      final dynamic salesJson = await _readJson(_file(directory, 'sales.json'));
      _products
        ..clear()
        ..addAll(_parseProducts(productsJson));
      _sales
        ..clear()
        ..addAll(_parseSales(salesJson));
      _sales.sort((Sale a, Sale b) => a.createdAt.compareTo(b.createdAt));
    } catch (error) {
      _loadError = 'تعذر قراءة البيانات المحفوظة: $error';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveProducts() async {
    final Directory directory = await _dataDirectory();
    await _writeJson(
      _file(directory, 'products.json'),
      _products.map((Product product) => product.toJson()).toList(),
    );
  }

  Future<void> _saveSales() async {
    final Directory directory = await _dataDirectory();
    await _writeJson(
      _file(directory, 'sales.json'),
      _sales.map((Sale sale) => sale.toJson()).toList(),
    );
  }

  Future<Product> addProduct({
    required String name,
    required String category,
    required String unit,
    required double price,
    required double quantity,
    bool? wholeUnitsOnly,
  }) async {
    final Product product = Product(
      id: Product.newId(),
      name: name.trim(),
      category: category.trim(),
      unit: unit.trim(),
      price: price,
      quantity: quantity,
      wholeUnitsOnly: wholeUnitsOnly,
    );
    _products.add(product);
    await _saveProducts();
    notifyListeners();
    return product;
  }

  Future<void> updateProduct(
    Product product, {
    required String name,
    required String category,
    required String unit,
    required double price,
    required double quantity,
    bool? wholeUnitsOnly,
  }) async {
    product
      ..name = name.trim()
      ..category = category.trim()
      ..unit = unit.trim()
      ..price = price
      ..quantity = quantity
      ..wholeUnitsOnly = wholeUnitsOnly ?? product.wholeUnitsOnly
      ..updatedAt = DateTime.now();
    await _saveProducts();
    notifyListeners();
  }

  Future<void> deleteProduct(String productId) async {
    for (final Product product in _products) {
      if (product.id == productId) {
        final String? name = product.imageFileName;
        if (name != null && name.isNotEmpty) {
          final Directory images = await _imagesDirectory();
          final File file = File('${images.path}${Platform.pathSeparator}$name');
          if (await file.exists()) await file.delete();
        }
      }
    }
    _products.removeWhere((Product product) => product.id == productId);
    await _saveProducts();
    notifyListeners();
  }

  /// يسجل فاتورة بيع جديدة وينقص الكميات المتاحة. سجل المبيعات يُضاف إليه فقط.
  Future<Sale> recordSale(List<SaleDraftLine> draft) async {
    final List<SaleLine> lines = <SaleLine>[];
    for (final SaleDraftLine line in draft) {
      if (line.quantity <= 0) continue;
      lines.add(
        SaleLine(
          productId: line.product.id,
          productName: line.product.name,
          category: line.product.category,
          unit: line.product.unit,
          unitPrice: line.product.price,
          quantity: line.quantity,
          amount: line.amount,
        ),
      );
    }
    if (lines.isEmpty) {
      throw StateError('لا توجد أصناف في الفاتورة');
    }
    final Sale sale = Sale(id: Sale.newId(), createdAt: DateTime.now(), lines: lines);
    _sales.add(sale);
    for (final SaleLine line in lines) {
      for (final Product product in _products) {
        if (product.id == line.productId) {
          final double remaining = roundQuantity(product.quantity - line.quantity);
          product
            ..quantity = remaining < 0 ? 0 : remaining
            ..updatedAt = DateTime.now();
          break;
        }
      }
    }
    await _saveSales();
    await _saveProducts();
    notifyListeners();
    return sale;
  }

  List<Sale> salesOn(DateTime day) {
    final List<Sale> result = _sales.where((Sale sale) => isSameDay(sale.createdAt, day)).toList()
      ..sort((Sale a, Sale b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  double totalOn(DateTime day) =>
      salesOn(day).fold<double>(0, (double sum, Sale sale) => sum + sale.total);
}
