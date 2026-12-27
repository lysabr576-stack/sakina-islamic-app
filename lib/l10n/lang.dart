import 'package:flutter/material.dart' as m;
import 'package:flutter/material.dart' hide Text;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

import 'en_content.dart';
import 'en_ui.dart';

/// لغة التطبيق (ar / en). الافتراضي: لغة الجهاز أول مرة.
class AppLang {
  AppLang._();

  static const _key = 'sakina_lang';
  static final ValueNotifier<String> code = ValueNotifier<String>('ar');

  static bool get isEn => code.value == 'en';
  static TextDirection get dir => isEn ? TextDirection.ltr : TextDirection.rtl;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'ar' || saved == 'en') {
      code.value = saved!;
      return;
    }
    final device =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    code.value = device == 'ar' ? 'ar' : 'en';
  }

  static Future<void> set(String value) async {
    code.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }
}

final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');
final Map<String, String> _cache = <String, String>{};

String _esc(String s) => RegExp.escape(s);

final RegExp _dictRegex = () {
  final keys = kEnUi.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final parts = keys.map((k) {
    final first = k.codeUnitAt(0);
    final last = k.codeUnitAt(k.length - 1);
    bool isAr(int c) => c >= 0x0600 && c <= 0x06FF;
    final pre = isAr(first) ? r'(?<![\u0600-\u06FF])' : '';
    final post = isAr(last) ? r'(?![\u0600-\u06FF])' : '';
    return '$pre${_esc(k)}$post';
  });
  return RegExp(parts.join('|'));
}();

final List<(RegExp, String Function(Match))> _rules = [
  (RegExp(r'مكتبة الأصوات \((\d+)\)'), (m) => 'Audio library (${m[1]})'),
  (
    RegExp(r'الأذان والإقامة \((\d+) أذان · (\d+) إقامة\)'),
    (m) => 'Adhan & Iqama (${m[1]} adhans · ${m[2]} iqamas)'
  ),
  (
    RegExp(r'المؤذن الأساسي للأذان \(من (\d+) أذان\)'),
    (m) => 'Main adhan muezzin (of ${m[1]})'
  ),
  (
    RegExp(r'المتبقي تقريباً (\d+) س و (\d+) د'),
    (m) => 'About ${m[1]}h ${m[2]}m left'
  ),
  (RegExp(r'المتبقي تقريباً (\d+) دقيقة'), (m) => 'About ${m[1]} min left'),
  (
    RegExp(r'أديت (\d+) من 5 صلوات اليوم'),
    (m) => 'You prayed ${m[1]} of 5 prayers today'
  ),
  (RegExp(r'(\d+) كم'), (m) => '${m[1]} km'),
  (RegExp(r'الآية (\d+) من (\d+)'), (m) => 'Ayah ${m[1]} of ${m[2]}'),
  (RegExp(r'(?:الآية|آية) (\d+)'), (m) => 'Ayah ${m[1]}'),
  (RegExp(r'(\d+) آية'), (m) => '${m[1]} ayahs'),
  (RegExp(r'الحزبان (\d+) و (\d+)'), (m) => 'Hizb ${m[1]} & ${m[2]}'),
  (RegExp(r'الجزء (\d+)'), (m) => 'Juz ${m[1]}'),
  (RegExp(r'الحزب (\d+)'), (m) => 'Hizb ${m[1]}'),
  (RegExp(r'من سورة '), (m) => 'From Surah '),
  (RegExp(r'تلاوة سورة '), (m) => 'Recitation of Surah '),
  (RegExp(r'سورة '), (m) => 'Surah '),
  (RegExp(r'صلاة '), (m) => 'Prayer '),
  (RegExp(r'اليوم (\d+) من رمضان'), (m) => 'Day ${m[1]} of Ramadan'),
  (RegExp(r'رمضان (\d+) هـ'), (m) => 'Ramadan ${m[1]} AH'),
  (RegExp(r'يبدأ رمضان بعد (\d+) يوم'), (m) => 'Ramadan starts in ${m[1]} days'),
  (
    RegExp(r'در (يميناً|يساراً) (\d+)°'),
    (m) => 'Turn ${m[1] == 'يميناً' ? 'right' : 'left'} ${m[2]}°'
  ),
  (RegExp(r'القبلة (\d+)° من الشمال'), (m) => 'Qibla ${m[1]}° from north'),
  (RegExp(r'(\d+) دقيقة'), (m) => '${m[1]} min'),
  (RegExp(r'الوقت: '), (m) => 'Time: '),
  (RegExp(r'(\+?-?\d+) يوم(?![\u0600-\u06FF])'), (m) => '${m[1]} day(s)'),
  (RegExp(r'(\d{4}) م(?![\u0600-\u06FF])'), (m) => '${m[1]}'),
];

/// يترجم نصاً عربياً إلى الإنجليزية عند اختيار الإنجليزية، وإلا يعيده كما هو.
String tr(String ar) {
  if (!AppLang.isEn || !_arabic.hasMatch(ar)) return ar;
  final cached = _cache[ar];
  if (cached != null) return cached;
  final exact = kEnUi[ar];
  if (exact != null) return _cache[ar] = exact;
  var out = ar;
  for (final rule in _rules) {
    out = out.replaceAllMapped(rule.$1, rule.$2);
  }
  out = out.replaceAllMapped(_dictRegex, (mt) => kEnUi[mt[0]!] ?? mt[0]!);
  if (_cache.length > 4000) _cache.clear();
  return _cache[ar] = out;
}

/// اسم السورة حسب اللغة.
String surahNameOf(int n) =>
    AppLang.isEn ? quran.getSurahName(n) : quran.getSurahNameArabic(n);

/// نص الآية مترجماً عند اختيار الإنجليزية (null بالعربية).
String? verseTranslationOf(int surah, int verse) {
  if (!AppLang.isEn) return null;
  try {
    return quran.getVerseTranslation(surah, verse);
  } catch (_) {
    return null;
  }
}

/// بديل `Text` يترجم تلقائياً عند اختيار الإنجليزية.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;

  @override
  Widget build(BuildContext context) {
    return m.Text(
      tr(data),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }
}

/// معنى الدعاء بالإنجليزية (null بالعربية أو إن لم يوجد).
String? duaMeaningOf(String id) => AppLang.isEn ? kEnDuaMeaning[id] : null;

/// نطق اسم من أسماء الله الحسنى بحروف لاتينية (null بالعربية).
String? asmaTranslitOf(int number) {
  if (!AppLang.isEn || number < 1 || number > kEnAsmaTranslit.length) {
    return null;
  }
  return kEnAsmaTranslit[number - 1];
}
