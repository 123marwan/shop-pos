import '../util/format.dart';
import 'product.dart';

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String _asString(Object? value) => value == null ? '' : value.toString();

/// سطر داخل الفاتورة. السعر والاسم محفوظان وقت البيع حتى لو تغيّر الصنف بعدها.
class SaleLine {
  SaleLine({
    required this.productId,
    required this.productName,
    required this.category,
    required this.unit,
    required this.unitPrice,
    required this.quantity,
    double? amount,
  }) : amount = amount ?? roundMoney(unitPrice * quantity);

  final String productId;
  final String productName;
  final String category;
  final String unit;
  final double unitPrice;
  final double quantity;

  /// المبلغ المسجّل للفاتورة. بيكون السعر × الكمية، أو المبلغ اللي كتبه صاحب المحل
  /// لو باع بالمبلغ (مثلاً 20 جنيه عسل).
  final double amount;

  double get total => amount;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'productId': productId,
        'productName': productName,
        'category': category,
        'unit': unit,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'amount': amount,
      };

  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        productId: _asString(json['productId']),
        productName: _asString(json['productName']),
        category: _asString(json['category']),
        unit: _asString(json['unit']),
        unitPrice: _asDouble(json['unitPrice']),
        quantity: _asDouble(json['quantity']),
        amount: json.containsKey('amount') ? _asDouble(json['amount']) : null,
      );
}

/// فاتورة بيع مسجلة. تُحفظ للأبد ولا تُحذف من الواجهة.
class Sale {
  Sale({required this.id, required this.createdAt, required this.lines});

  final String id;
  final DateTime createdAt;
  final List<SaleLine> lines;

  static int _sequence = 0;

  static String newId() {
    _sequence += 1;
    return 's${DateTime.now().microsecondsSinceEpoch}$_sequence';
  }

  double get total => lines.fold<double>(0, (double sum, SaleLine line) => sum + line.total);

  double get itemCount => lines.fold<double>(0, (double sum, SaleLine line) => sum + line.quantity);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'lines': lines.map((SaleLine line) => line.toJson()).toList(),
      };

  factory Sale.fromJson(Map<String, dynamic> json) {
    final List<SaleLine> lines = <SaleLine>[];
    final Object? rawLines = json['lines'];
    if (rawLines is List) {
      for (final Object? entry in rawLines) {
        if (entry is Map<String, dynamic>) lines.add(SaleLine.fromJson(entry));
      }
    }
    return Sale(
      id: _asString(json['id']),
      createdAt: DateTime.tryParse(_asString(json['createdAt'])) ?? DateTime.now(),
      lines: lines,
    );
  }
}

/// سطر في السلة قبل تسجيل البيع.
class SaleDraftLine {
  SaleDraftLine({required this.product, double quantity = 1})
      : _quantity = roundQuantity(quantity);

  final Product product;
  double _quantity;
  double? _amount;

  double get quantity => _quantity;

  /// الكمية ممكن تكون كسر من الوحدة (نص كيلو، 15 بيضة من كرتونة)، وبتتقرّب لرقمين عشريين.
  set quantity(double value) {
    _amount = null;
    _quantity = roundQuantity(value);
  }

  /// لو باع بالمبلغ: المبلغ بيتسجل زي ما هو، والكمية بتتحسب من سعر الوحدة.
  double? get amount => _amount;

  set amount(double? value) {
    if (value == null) {
      _amount = null;
      return;
    }
    _amount = roundMoney(value);
    if (product.price > 0) _quantity = roundQuantity(_amount! / product.price);
  }

  double get total => _amount ?? roundMoney(product.price * _quantity);
}
