import 'package:intl/intl.dart';

const String kCurrencySuffix = 'ج.م';

final NumberFormat _moneyFormat = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _quantityFormat = NumberFormat('#,##0.##', 'en_US');

/// Formats a money amount the Egyptian way: 1,234.50 ج.م
String formatMoney(double value) => '${_moneyFormat.format(value)} $kCurrencySuffix';

/// Formats a quantity without trailing zeros: 2.5 / 12
String formatQuantity(double value) => _quantityFormat.format(value);

const List<String> kWeekdayNames = <String>[
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> kMonthNames = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String formatFullDate(DateTime date) =>
    '${kWeekdayNames[date.weekday - 1]} ${date.day} ${kMonthNames[date.month - 1]} ${date.year}';

String formatShortDate(DateTime date) => '${date.day} ${kMonthNames[date.month - 1]}';

String formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Reads a number typed by a person. Accepts Arabic-Indic digits and commas.
double? parseNumber(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  const String arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const String easternArabic = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(arabicIndic[i], '$i');
    text = text.replaceAll(easternArabic[i], '$i');
  }
  text = text.replaceAll(',', '').replaceAll('٫', '.').replaceAll(' ', '');
  return double.tryParse(text);
}

String formatDateTime(DateTime date) => '${formatFullDate(date)} · ${formatTime(date)}';

/// يقرّب الكمية لرقمين عشريين علشان الحساب يفضل نضيف (0.5 و 0.25 مش 0.4999999).
double roundQuantity(double value) => (value * 100).roundToDouble() / 100;

/// يقرّب الفلوس لرقمين عشريين.
double roundMoney(double value) => (value * 100).roundToDouble() / 100;

/// الوحدات اللي بتتباع بالوزن أو بالحجم بس هي اللي بتنفع تتقسم (نص كيلو، ربع لتر).
/// أي وحدة تانية (بيضة، علبة، كرتونة) بتتباع بالقطعة الكاملة.
bool unitAllowsFractions(String unit) {
  final String text = unit.trim();
  if (text.isEmpty) return false;
  const List<String> fractionUnits = <String>[
    'كيلو',
    'كجم',
    'كيلوجرام',
    'جرام',
    'لتر',
    'مل',
    'مليلتر',
  ];
  return fractionUnits.any(text.contains);
}
