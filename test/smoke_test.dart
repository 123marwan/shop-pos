import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_pos/data/shop_store.dart';
import 'package:shop_pos/models/product.dart';
import 'package:shop_pos/models/sale.dart';
import 'package:shop_pos/ui/app_theme.dart';
import 'package:shop_pos/ui/home_shell.dart';

void main() {
  testWidgets('the three tabs build without layout errors', (WidgetTester tester) async {
    late final ShopStore store;
    await tester.runAsync(() async {
      final Directory dir = await Directory.systemTemp.createTemp('smoke');
      store = ShopStore(directory: dir);
      await store.load();
        final Product eggs = await store.addProduct(
        name: 'بيض سوبر', category: 'بيض', unit: 'كرتونة', price: 165, quantity: 24);
      await store.addProduct(
        name: 'عسل سدر', category: 'عسل', unit: 'برطمان', price: 550, quantity: 3);
      await store.recordSale(<SaleDraftLine>[SaleDraftLine(product: eggs, quantity: 2)]);
    });

    tester.view.physicalSize = const Size(1360, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const <Locale>[Locale('ar', 'EG')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeShell(store: store),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('البيع'), findsWidgets);

    await tester.tap(find.descendant(
        of: find.byType(NavigationRail), matching: find.text('الأصناف')));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.descendant(
        of: find.byType(NavigationRail), matching: find.text('التقارير')));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.descendant(
        of: find.byType(NavigationRail), matching: find.text('البيع')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
