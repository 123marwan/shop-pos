/// اسم المحل وعلامته.
///
/// لتغيير اسم المحل: عدّل [kShopName] هنا فقط، وبعدها شغّل
/// `python tool/set_shop_name.py` علشان الاسم يتحدّث في عنوان نافذة ويندوز
/// (windows/runner/main.cpp). الأيقونة نفسها في assets/icon/app_icon.png
/// و windows/runner/resources/app_icon.ico، وتتولّد من assets/icon/logo_source.jpg
/// بالأمر `python tool/make_icon.py`.
library;

/// اسم المحل كما يظهر في عنوان النافذة وفي رأس البرنامج.
const String kShopName = 'الدار';

/// السطر الصغير اللي تحت الاسم في اللوجو.
const String kShopTagline = 'بيض نباتي 100%';

/// مسار صورة اللوجو المستخدمة في رأس البرنامج.
const String kLogoAsset = 'assets/icon/app_icon.png';
