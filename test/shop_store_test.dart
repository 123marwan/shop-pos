import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shop_pos/data/shop_store.dart';
import 'package:shop_pos/models/product.dart';
import 'package:shop_pos/models/sale.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('shop_pos_test');
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('keeps products and sales on disk between runs', () async {
    final ShopStore store = ShopStore(directory: directory);
    await store.load();
    expect(store.products, isEmpty);
    expect(store.sales, isEmpty);

    final Product eggs = await store.addProduct(
      name: 'بيض سوبر',
      category: 'بيض',
      unit: 'كرتونة',
      price: 120,
      quantity: 10,
    );
    await store.addProduct(
      name: 'عسل نحل',
      category: 'عسل',
      unit: 'برطمان',
      price: 350,
      quantity: 4,
    );

    await store.recordSale(<SaleDraftLine>[SaleDraftLine(product: eggs, quantity: 3)]);

    final ShopStore reloaded = ShopStore(directory: directory);
    await reloaded.load();

    expect(reloaded.products.length, 2);
    expect(reloaded.sales.length, 1);
    expect(reloaded.sales.single.total, 360);
    expect(reloaded.sales.single.lines.single.productName, 'بيض سوبر');
    expect(reloaded.products.firstWhere((Product p) => p.id == eggs.id).quantity, 7);
    expect(reloaded.categories, <String>['بيض', 'عسل']);
    expect(reloaded.totalOn(DateTime.now()), 360);
  });

  test('deleting a product does not touch recorded sales', () async {
    final ShopStore store = ShopStore(directory: directory);
    await store.load();
    final Product butter = await store.addProduct(
      name: 'زبدة بلدي',
      category: 'زبدة',
      unit: 'كيلو',
      price: 480,
      quantity: 2,
    );
    await store.recordSale(<SaleDraftLine>[SaleDraftLine(product: butter, quantity: 1)]);

    await store.deleteProduct(butter.id);

    expect(store.products, isEmpty);
    expect(store.sales.length, 1);
    expect(store.sales.single.lines.single.productName, 'زبدة بلدي');

    final ShopStore reloaded = ShopStore(directory: directory);
    await reloaded.load();
    expect(reloaded.products, isEmpty);
    expect(reloaded.sales.length, 1);
  });

  test('updates a product without losing its id', () async {
    final ShopStore store = ShopStore(directory: directory);
    await store.load();
    final Product honey = await store.addProduct(
      name: 'عسل',
      category: 'عسل',
      unit: 'كيلو',
      price: 300,
      quantity: 5,
    );

    await store.updateProduct(
      honey,
      name: 'عسل جبلي',
      category: 'عسل',
      unit: 'كيلو',
      price: 420,
      quantity: 8,
    );

    final Product updated = store.products.single;
    expect(updated.id, honey.id);
    expect(updated.name, 'عسل جبلي');
    expect(updated.price, 420);
    expect(updated.quantity, 8);
  });

  test('sells part of a unit and keeps the stock exact', () async {
    final ShopStore store = ShopStore(directory: directory);
    await store.load();
    final Product honey = await store.addProduct(
      name: 'عسل سدر',
      category: 'عسل',
      unit: 'كيلو',
      price: 60,
      quantity: 5,
    );

    final Sale half = await store.recordSale(
      <SaleDraftLine>[SaleDraftLine(product: honey, quantity: 0.5)],
    );
    expect(half.lines.single.quantity, 0.5);
    expect(half.total, 30);
    expect(store.products.single.quantity, 4.5);

    await store.recordSale(<SaleDraftLine>[SaleDraftLine(product: honey, quantity: 0.25)]);
    expect(store.products.single.quantity, 4.25);

    // الرقم بيتخزن نضيف من غير كسور غريبة (4.25 مش 4.249999)
    final ShopStore reloaded = ShopStore(directory: directory);
    await reloaded.load();
    expect(reloaded.products.single.quantity, 4.25);
  });

  test('sells by amount: 20 pounds at 60 pounds a kilo', () async {
    final ShopStore store = ShopStore(directory: directory);
    await store.load();
    final Product honey = await store.addProduct(
      name: 'عسل سدر',
      category: 'عسل',
      unit: 'كيلو',
      price: 60,
      quantity: 5,
    );

    final SaleDraftLine line = SaleDraftLine(product: honey);
    line.amount = 20;
    expect(line.quantity, 0.33);
    expect(line.total, 20);

    final Sale sale = await store.recordSale(<SaleDraftLine>[line]);
    expect(sale.lines.single.quantity, 0.33);
    expect(sale.lines.single.amount, 20);
    expect(sale.total, 20);
    expect(store.products.single.quantity, 4.67);
    expect(store.totalOn(DateTime.now()), 20);

    final ShopStore reloaded = ShopStore(directory: directory);
    await reloaded.load();
    expect(reloaded.sales.single.total, 20);
    expect(reloaded.sales.single.lines.single.quantity, 0.33);
    expect(reloaded.products.single.quantity, 4.67);
  });
}
