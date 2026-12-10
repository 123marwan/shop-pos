import 'package:flutter_test/flutter_test.dart';
import 'package:shop_pos/models/product.dart';
import 'package:shop_pos/models/sale.dart';
import 'package:shop_pos/util/format.dart';

Product _product({
  required String name,
  required String unit,
  required double price,
  double quantity = 100,
}) =>
    Product(
      id: 'p-$name',
      name: name,
      category: 'بيض',
      unit: unit,
      price: price,
      quantity: quantity,
    );

void main() {
  test('الوحدات بالوزن بس اللي فيها كسور', () {
    expect(unitAllowsFractions('كيلو'), isTrue);
    expect(unitAllowsFractions('لتر'), isTrue);
    expect(unitAllowsFractions('بيضة'), isFalse);
    expect(unitAllowsFractions('علبة'), isFalse);
    expect(unitAllowsFractions('كرتونة'), isFalse);
  });

  test('الصنف بالقطعة بيتعلّم لوحده إنه من غير كسور', () {
    expect(_product(name: 'بيض', unit: 'بيضة', price: 4).wholeUnitsOnly, isTrue);
    expect(_product(name: 'عسل', unit: 'كيلو', price: 60).wholeUnitsOnly, isFalse);
  });

  test('15 ج.م بيض بسعر 4 ج.م للبيضة = 3 بيضات و12 ج.م', () {
    final SaleDraftLine line = SaleDraftLine(
      product: _product(name: 'بيض', unit: 'بيضة', price: 4),
    );
    line.amount = 15;
    expect(line.quantity, 3);
    expect(line.total, 12);
    expect(line.requestedAmount, 15);
  });

  test('المبلغ أقل من سعر القطعة ميعملش قطعة ناقصة', () {
    final SaleDraftLine line = SaleDraftLine(
      product: _product(name: 'بيض', unit: 'بيضة', price: 4),
    );
    line.amount = 3;
    expect(line.quantity, 0);
    expect(line.total, 0);
  });

  test('الكمية المكتوبة بالقطعة بتتقص لعدد صحيح', () {
    final SaleDraftLine line = SaleDraftLine(
      product: _product(name: 'بيض', unit: 'بيضة', price: 4),
    );
    line.quantity = 3.75;
    expect(line.quantity, 3);
    line.quantity = 0.5;
    expect(line.quantity, 0);
  });

  test('العسل بالكيلو لسه بيقبل الكسور والمبلغ زي ما هو', () {
    final SaleDraftLine line = SaleDraftLine(
      product: _product(name: 'عسل', unit: 'كيلو', price: 60),
    );
    line.amount = 20;
    expect(line.quantity, closeTo(0.33, 0.0001));
    expect(line.total, 20);
    expect(line.requestedAmount, isNull);

    line.quantity = 0.5;
    expect(line.quantity, 0.5);
    expect(line.total, 30);
  });
}
