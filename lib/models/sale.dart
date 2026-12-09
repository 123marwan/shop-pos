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
  });

  final String productId;
  final String productName;
  final String category;
  final String unit;
  final double unitPrice;
  final double quantity;

  double get total => unitPrice * quantity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'productId': productId,
        'productName': productName,
        'category': category,
        'unit': unit,
        'unitPrice': unitPrice,
        'quantity': quantity,
      };

  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        productId: _asString(json['productId']),
        productName: _asString(json['productName']),
        category: _asString(json['category']),
        unit: _asString(json['unit']),
        unitPrice: _asDouble(json['unitPrice']),
        quantity: _asDouble(json['quantity']),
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
  SaleDraftLine({required this.product, this.quantity = 1});

  final Product product;
  double quantity;

  double get total => product.price * quantity;
}
