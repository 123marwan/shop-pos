import '../util/format.dart';

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String _asString(Object? value) => value == null ? '' : value.toString();

DateTime? _asDate(Object? value) {
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

/// صنف في المحل: بيض سوبر، عسل نحل، زبدة...
class Product {
  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.price,
    required this.quantity,
    this.imageFileName,
    bool? wholeUnitsOnly,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : wholeUnitsOnly = wholeUnitsOnly ?? !unitAllowsFractions(unit),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  String name;
  String category;
  String unit;
  double price;
  double quantity;
  String? imageFileName;

  /// الصنف بيتباع بالقطعة الكاملة بس (بيضة، علبة) مفيش كسور في الكمية.
  bool wholeUnitsOnly;
  final DateTime createdAt;
  DateTime updatedAt;

  static int _sequence = 0;

  static String newId() {
    _sequence += 1;
    return 'p${DateTime.now().microsecondsSinceEpoch}$_sequence';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'category': category,
        'unit': unit,
        'price': price,
        'quantity': quantity,
        'imageFileName': imageFileName,
        'wholeUnitsOnly': wholeUnitsOnly,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: _asString(json['id']),
        name: _asString(json['name']),
        category: _asString(json['category']),
        unit: _asString(json['unit']),
        price: _asDouble(json['price']),
        quantity: _asDouble(json['quantity']),
        imageFileName: (json['imageFileName'] == null || json['imageFileName'].toString().isEmpty)
            ? null
            : json['imageFileName'].toString(),
        wholeUnitsOnly: json['wholeUnitsOnly'] is bool ? json['wholeUnitsOnly'] as bool : null,
        createdAt: _asDate(json['createdAt']),
        updatedAt: _asDate(json['updatedAt']),
      );
}
