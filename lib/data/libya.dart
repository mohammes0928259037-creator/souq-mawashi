/// بيانات خاصة بليبيا: المدن والعملة وأرقام الهواتف.
library;

const String currency = 'د.ل';

const List<String> libyanCities = [
  'طرابلس',
  'بنغازي',
  'مصراتة',
  'الزاوية',
  'البيضاء',
  'سبها',
  'زليتن',
  'الخمس',
  'طبرق',
  'سرت',
  'غريان',
  'درنة',
  'أجدابيا',
  'صبراتة',
  'صرمان',
  'ترهونة',
  'بني وليد',
  'المرج',
  'الكفرة',
  'يفرن',
  'نالوت',
  'غدامس',
  'هون',
  'ودان',
  'أوباري',
  'غات',
  'مرزق',
  'الجميل',
  'زوارة',
  'العجيلات',
  'مسلاتة',
  'القره بوللي',
  'شحات',
  'القبة',
  'جالو',
  'براك الشاطئ',
];

/// يحوّل الأرقام العربية-الهندية (٠-٩) والفارسية (۰-۹) إلى أرقام لاتينية.
String toWesternDigits(String input) {
  final buf = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buf.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buf.writeCharCode(0x30 + rune - 0x06F0);
    } else {
      buf.writeCharCode(rune);
    }
  }
  return buf.toString();
}

/// يتحقق من رقم هاتف ليبي محمول ويعيده بصيغة 09XXXXXXXX، أو null إن كان غير صالح.
/// يقبل: 0912345678 / 912345678 / +218912345678 / 00218912345678 / 218912345678
String? normalizeLibyanPhone(String input) {
  var p = toWesternDigits(input).replaceAll(RegExp(r'[\s\-()]'), '');
  if (p.startsWith('+218')) {
    p = '0${p.substring(4)}';
  } else if (p.startsWith('00218')) {
    p = '0${p.substring(5)}';
  } else if (p.startsWith('218') && p.length == 12) {
    p = '0${p.substring(3)}';
  } else if (!p.startsWith('0') && p.length == 9) {
    p = '0$p';
  }
  return RegExp(r'^09[1-6]\d{7}$').hasMatch(p) ? p : null;
}

/// 0912345678 -> 218912345678 (للاستخدام مع واتساب)
String toInternationalPhone(String localPhone) =>
    '218${localPhone.substring(1)}';
