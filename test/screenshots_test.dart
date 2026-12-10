import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_pos/data/shop_store.dart';
import 'package:shop_pos/models/product.dart';
import 'package:shop_pos/ui/app_theme.dart';
import 'package:shop_pos/ui/home_shell.dart';
import 'package:shop_pos/ui/product_form_dialog.dart';
import 'package:shop_pos/ui/products_page.dart';
import 'package:shop_pos/ui/reports_page.dart';
import 'package:shop_pos/ui/sales_page.dart';

const String _honeyPng = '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';

Future<void> _loadFonts() async {
  final FontLoader loader = FontLoader('Almarai');
  loader.addFont(rootBundle.load('assets/fonts/Almarai-Regular.ttf'));
  loader.addFont(rootBundle.load('assets/fonts/Almarai-Bold.ttf'));
  loader.addFont(rootBundle.load('assets/fonts/Almarai-Light.ttf'));
  await loader.load();
}

Widget _app(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const <Locale>[Locale('ar', 'EG')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );

Map<String, dynamic> _line(Product product, double quantity) => <String, dynamic>{
      'productId': product.id,
      'productName': product.name,
      'category': product.category,
      'unit': product.unit,
      'unitPrice': product.price,
      'quantity': quantity,
    };

Map<String, dynamic> _sale(String id, DateTime at, List<Map<String, dynamic>> lines) =>
    <String, dynamic>{'id': id, 'createdAt': at.toIso8601String(), 'lines': lines};

Future<void> _shoot(WidgetTester tester, Widget page, String golden) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(_app(page));
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$golden'));
}

void main() {
  testWidgets(
    'screenshot of every screen',
    (WidgetTester tester) async {
      await _loadFonts();
      late final ShopStore store;
      late final Product honey;
      await tester.runAsync(() async {
        final Directory dir = await Directory.systemTemp.createTemp('shots3');
        store = ShopStore(directory: dir);
        await store.load();
        final Product eggs = await store.addProduct(
            name: 'بيض سوبر', category: 'بيض', unit: 'كرتونة', price: 165, quantity: 24);
        honey = await store.addProduct(
            name: 'عسل سدر', category: 'عسل', unit: 'برطمان', price: 550, quantity: 3);
        final Product butter = await store.addProduct(
            name: 'زبدة بلدي', category: 'زبدة', unit: 'كيلو', price: 480, quantity: 5);
        await store.addProduct(
            name: 'بيض أحمر', category: 'بيض', unit: 'دستة', price: 95, quantity: 12);
        await store.addProduct(
            name: 'سمنة بلدي', category: 'زبدة', unit: 'كيلو', price: 390, quantity: 0);
        await store.addProduct(
            name: 'بيض بلدي', category: 'بيض', unit: 'بيضة', price: 4, quantity: 60);

        final File source = File('${dir.path}${Platform.pathSeparator}honey.png');
        await source.writeAsBytes(base64Decode(_honeyPng));
        await store.setProductImage(honey, source);

        final DateTime now = DateTime.now();
        final List<Map<String, dynamic>> sales = <Map<String, dynamic>>[
          _sale('s1', DateTime(now.year, now.month, now.day, 9, 15),
              <Map<String, dynamic>>[_line(eggs, 3), _line(honey, 1)]),
          _sale('s2', DateTime(now.year, now.month, now.day, 12, 40),
              <Map<String, dynamic>>[_line(butter, 2)]),
          _sale('s3', DateTime(now.year, now.month, now.day, 17, 5),
              <Map<String, dynamic>>[_line(eggs, 1), _line(butter, 1)]),
          _sale('s4', DateTime(now.year, now.month, now.day - 1, 11, 20),
              <Map<String, dynamic>>[_line(eggs, 2), _line(honey, 2)]),
        ];
        await File('${dir.path}${Platform.pathSeparator}sales.json')
            .writeAsString(jsonEncode(sales));
        await store.load();
      });

      tester.view.physicalSize = const Size(1360, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _shoot(tester, HomeShell(store: store), '00_home.png');

      // البيع: فاتورة فيها صنف بالكمية، وبعدين نفس الصنف بالمبلغ
      await tester.runAsync(() async {
        await tester.pumpWidget(_app(SalesPage(store: store)));
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.tap(find.text('زبدة بلدي'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cart-quantity')), '0.5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/01_sales.png'));

      await tester.tap(find.text('مبلغ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cart-quantity')), '240');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/01b_sales_amount.png'));

      // صنف بالقطعة: 15 ج.م من البيض بسعر 4 ج.م للبيضة = 3 بيضات والباقي 3 ج.م
      await tester.runAsync(() async {
        await tester.pumpWidget(_app(SalesPage(store: store)));
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.tap(find.text('بيض بلدي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مبلغ').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cart-quantity')).last, '15');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/01c_sales_eggs_amount.png'));

      await _shoot(tester, ProductsPage(store: store), '02_products.png');
      await _shoot(tester, ReportsPage(store: store), '03_reports.png');

      tester.view.physicalSize = const Size(1100, 940);
      await tester.runAsync(() async {
        await tester.pumpWidget(_app(ProductsPage(store: store)));
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.tap(find.text('صنف جديد'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('عسل')));
      await tester.pump();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('علبة')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/form.png'));

      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('إلغاء')));
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        await tester.pumpWidget(_app(Builder(
          builder: (BuildContext context) => Center(
            child: ElevatedButton(
              onPressed: () => showProductFormDialog(context, store, product: honey),
              child: const Text('فتح'),
            ),
          ),
        )));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.tap(find.text('فتح'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/form_edit.png'));
    },
    skip: Platform.environment['SHOP_POS_GOLDENS'] != '1',
  );
}
