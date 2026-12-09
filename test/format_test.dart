import 'package:flutter_test/flutter_test.dart';
import 'package:shop_pos/util/format.dart';

void main() {
  test('formats money with the Egyptian pound suffix', () {
    expect(formatMoney(1200), '1,200.00 ج.م');
    expect(formatMoney(5.5), '5.50 ج.م');
    expect(formatMoney(0), '0.00 ج.م');
  });

  test('formats quantities without trailing zeros', () {
    expect(formatQuantity(12), '12');
    expect(formatQuantity(2.5), '2.5');
  });

  test('reads numbers typed with arabic digits or commas', () {
    expect(parseNumber('١٢٣'), 123);
    expect(parseNumber('۱۲۳'), 123);
    expect(parseNumber('1,250.75'), 1250.75);
    expect(parseNumber(' 12.5 '), 12.5);
    expect(parseNumber(''), isNull);
    expect(parseNumber('abc'), isNull);
  });

  test('writes dates in arabic', () {
    expect(formatFullDate(DateTime(2026, 12, 10)), 'الخميس 10 ديسمبر 2026');
    expect(formatShortDate(DateTime(2026, 1, 3)), '3 يناير');
    expect(formatTime(DateTime(2026, 12, 10, 9, 5)), '09:05');
  });
}
