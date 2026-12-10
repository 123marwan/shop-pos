<img src="assets/icon/app_icon.png" width="88" align="right" alt="الدار">

# الدار — برنامج بيع المحل

برنامج كاشير للمحل على ويندوز: تسجيل الأصناف والأسعار والكميات، تسجيل كل بيعة، وتقارير يومية.
عربي بالكامل (من اليمين للشمال)، وكل البيانات بتتحفظ على الجهاز نفسه بدون إنترنت وبدون حساب.

[تحميل آخر إصدار](https://github.com/123marwan/shop-pos/releases/latest) — نزّل `الدار-windows.zip`، فك الضغط، وشغّل `الدار.exe`.

![شاشة البيع](docs/screenshot-sales.png)

## المميزات

- أصناف بأنواع ووحدات (كيلو، بيضة، علبة) وسعر للوحدة وكمية متاحة، ومعاها صورة لكل صنف.
- شاشة بيع بضغطة واحدة، تعديل الكمية أو البيع بمبلغ (مثلاً 20 ج.م عسل بسعر 60 ج.م/كجم = 0.333 كجم).
- تقارير بالفترة اللي تختارها: إجمالي المبيعات، ولكل يوم ولكل نوع ولكل صنف.
- سجل المبيعات للإضافة فقط، مفيش حذف من داخل البرنامج.

![شاشة الأصناف](docs/screenshot-products.png)

## English

Al Dar is a Windows point-of-sale app for a small shop. It keeps products with types, units, prices
and stock, records every sale locally, and shows daily reports. Arabic-first (right to left), fully offline.

**Download:** [latest release](https://github.com/123marwan/shop-pos/releases/latest) — unzip `الدار-windows.zip`
and run `الدار.exe`. Data is stored in `%LOCALAPPDATA%\dev.marwankhaled\shop_pos`.

The build is not code-signed, so Windows SmartScreen may warn the first time: choose "More info", then "Run anyway".

## Development

Flutter desktop app. `flutter run -d windows` to run it, `flutter test` for the tests.
The shop name lives in one place: `lib/branding.dart` (`kShopName`).
Windows builds are produced by GitHub Actions (`.github/workflows/build-windows.yml`) on every push to `main`.
