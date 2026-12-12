import '../data/libya.dart';

/// 12500 -> 12,500
String formatNumber(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

String formatPrice(num n) => '${formatNumber(n)} $currency';

String _monthsText(int m) {
  if (m == 1) return 'شهر';
  if (m == 2) return 'شهران';
  if (m <= 10) return '$m أشهر';
  return '$m شهراً';
}

String _yearsText(int y) {
  if (y == 1) return 'سنة';
  if (y == 2) return 'سنتان';
  if (y <= 10) return '$y سنوات';
  return '$y سنة';
}

/// يحوّل العمر بالأشهر إلى نص عربي مقروء.
String ageLabel(int months) {
  if (months <= 0) return 'أقل من شهر';
  if (months < 12) return _monthsText(months);
  final years = months ~/ 12;
  final rem = months % 12;
  if (rem == 0) return _yearsText(years);
  if (rem == 6) return '${_yearsText(years)} ونصف';
  return '${_yearsText(years)} و${_monthsText(rem)}';
}

String timeAgo(DateTime t, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'منذ ${d.inMinutes} دقيقة';
  if (d.inHours < 24) return 'منذ ${d.inHours} ساعة';
  if (d.inDays == 1) return 'منذ يوم';
  if (d.inDays == 2) return 'منذ يومين';
  if (d.inDays < 30) return 'منذ ${d.inDays} أيام';
  final months = d.inDays ~/ 30;
  if (months < 12) return 'منذ ${_monthsText(months)}';
  return 'منذ ${_yearsText(d.inDays ~/ 365)}';
}
