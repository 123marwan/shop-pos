import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'branding.dart';
import 'data/shop_store.dart';
import 'ui/app_theme.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ShopStore store = ShopStore();
  await store.load();
  runApp(ShopApp(store: store));
}

class ShopApp extends StatelessWidget {
  const ShopApp({super.key, required this.store});

  final ShopStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kShopName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const <Locale>[Locale('ar', 'EG')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeShell(store: store),
    );
  }
}
