/// تحويل ميلادي ← هجري (حساب جدولي) مع تصحيح بالأيام يضبطه المستخدم.
class HijriDate {
  final int day;
  final int month;
  final int year;
  const HijriDate(this.day, this.month, this.year);

  static const List<String> monthNames = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName => monthNames[(month - 1).clamp(0, 11)];

  static HijriDate from(DateTime original, {int adjust = 0}) {
    final g = DateTime(original.year, original.month, original.day + adjust);
    final year = g.year, month = g.month, day = g.day;
    final jd = ((1461 * (year + 4800 + (month - 14) ~/ 12)) ~/ 4) +
        ((367 * (month - 2 - 12 * ((month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((year + 4900 + (month - 14) ~/ 12) ~/ 100)) ~/ 4) +
        day -
        32075;
    final l0 = jd - 1948440 + 10632;
    final n = (l0 - 1) ~/ 10631;
    final l1 = l0 - 10631 * n + 354;
    final j = ((10985 - l1) ~/ 5316) * ((50 * l1) ~/ 17719) +
        (l1 ~/ 5670) * ((43 * l1) ~/ 15238);
    final l2 = l1 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = ((24 * l2) ~/ 709).clamp(1, 12);
    final d = (l2 - (709 * m) ~/ 24).clamp(1, 30);
    return HijriDate(d, m, 30 * n + j - 30);
  }
}
