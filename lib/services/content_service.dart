import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// خطأ مفهوم للمستخدم عند فشل تحميل محتوى من الإنترنت.
class ContentException implements Exception {
  final String message;
  ContentException(this.message);
  @override
  String toString() => message;
}

/// تخزين محلي للمحتوى بعد تحميله مرة واحدة (للقراءة بدون إنترنت).
class ContentCache {
  ContentCache._();

  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/sakina_content');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<File> _file(String name) async =>
      File('${(await _dir()).path}/$name');

  static Future<bool> exists(String name) async {
    try {
      final f = await _file(name);
      return await f.exists() && await f.length() > 0;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> read(String name) async {
    try {
      final f = await _file(name);
      if (!await f.exists()) return null;
      final s = await f.readAsString();
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String name, String content) async {
    try {
      final f = await _file(name);
      await f.writeAsString(content, flush: true);
    } catch (_) {}
  }

  static Future<void> delete(String name) async {
    try {
      final f = await _file(name);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}

class ContentNet {
  ContentNet._();

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 3),
      responseType: ResponseType.plain,
      headers: const {'User-Agent': 'SakinaApp/1.0 (Islamic app)'},
    ),
  );

  /// يجرّب الروابط بالترتيب ويعيد أول استجابة ناجحة.
  static Future<String> getFirst(
    List<String> urls, {
    void Function(double progress)? onProgress,
  }) async {
    Object? last;
    for (final u in urls) {
      try {
        final r = await _dio.get<String>(
          u,
          onReceiveProgress: (received, total) {
            if (onProgress != null && total > 0) {
              onProgress((received / total).clamp(0.0, 1.0));
            }
          },
        );
        final body = r.data;
        if (r.statusCode == 200 && body != null && body.isNotEmpty) {
          return body;
        }
      } catch (e) {
        last = e;
      }
    }
    throw ContentException(
      'تعذّر التحميل. تأكد من اتصال الإنترنت ثم أعد المحاولة.'
      '${kDebugMode ? '\n$last' : ''}',
    );
  }
}

/// إزالة التشكيل وتوحيد الحروف للبحث.
final RegExp _diacritics = RegExp('[\u064B-\u065F\u0670\u0640]');
String normalizeArabic(String s) {
  return s
      .replaceAll(_diacritics, '')
      .replaceAll(RegExp('[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .toLowerCase();
}

// ───────────────────────── الأحاديث ─────────────────────────

class HadithBook {
  final String id;
  final String title;
  final String subtitle;
  final List<String> editions;
  const HadithBook(this.id, this.title, this.subtitle, this.editions);
}

class HadithItem {
  final int number;
  final String text;
  final String? grade;
  final int section;
  const HadithItem(this.number, this.text, this.grade, this.section);
}

class HadithBookData {
  final Map<int, String> sectionNames;
  final List<HadithItem> hadiths;
  List<String>? _normalized;
  HadithBookData(this.sectionNames, this.hadiths);

  List<int> get sectionIds {
    final ids = <int>{...sectionNames.keys, ...hadiths.map((h) => h.section)};
    final list = ids.toList()..sort();
    return list;
  }

  String sectionName(int id) {
    final n = sectionNames[id]?.trim() ?? '';
    return n.isEmpty ? 'الباب $id' : n;
  }

  List<HadithItem> inSection(int id) =>
      hadiths.where((h) => h.section == id).toList();

  List<HadithItem> search(String query, {int limit = 100}) {
    final q = normalizeArabic(query.trim());
    if (q.length < 2) return const [];
    final norm = _normalized ??= [
      for (final h in hadiths) normalizeArabic(h.text),
    ];
    final out = <HadithItem>[];
    for (var i = 0; i < norm.length; i++) {
      if (norm[i].contains(q)) {
        out.add(hadiths[i]);
        if (out.length >= limit) break;
      }
    }
    return out;
  }
}

String? _gradeArabic(dynamic grades) {
  if (grades is! List || grades.isEmpty) return null;
  final first = grades.first;
  if (first is! Map) return null;
  final g = (first['grade'] ?? '').toString().trim();
  if (g.isEmpty) return null;
  final l = g.toLowerCase();
  if (l.contains('sahih') || g.contains('صحيح')) return 'صحيح';
  if (l.contains('hasan') || g.contains('حسن')) return 'حسن';
  if (l.contains('daif') || l.contains('da\'if') || g.contains('ضعيف')) {
    return 'ضعيف';
  }
  if (l.contains('maudu') || g.contains('موضوع')) return 'موضوع';
  return g;
}

int _asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

/// دالة مستقلة لتُشغَّل في isolate عبر compute.
HadithBookData parseHadithBook(String raw) {
  final j = jsonDecode(raw);
  if (j is! Map) throw ContentException('صيغة الكتاب غير صالحة');
  final meta = j['metadata'];
  final names = <int, String>{};
  final ranges = <int, List<int>>{};
  if (meta is Map) {
    final sec = meta['section'];
    if (sec is Map) {
      sec.forEach((k, v) {
        final id = int.tryParse(k.toString());
        if (id != null) names[id] = (v ?? '').toString();
      });
    } else if (sec is List) {
      for (var i = 0; i < sec.length; i++) {
        names[i] = (sec[i] ?? '').toString();
      }
    }
    final det = meta['section_detail'];
    if (det is Map) {
      det.forEach((k, v) {
        final id = int.tryParse(k.toString());
        if (id != null && v is Map) {
          ranges[id] = [
            _asInt(v['hadithnumber_first'], -1),
            _asInt(v['hadithnumber_last'], -1),
          ];
        }
      });
    }
  }
  final list = j['hadiths'];
  if (list is! List || list.isEmpty) {
    throw ContentException('لا توجد أحاديث في هذا الكتاب');
  }
  final items = <HadithItem>[];
  for (final e in list) {
    if (e is! Map) continue;
    final text = (e['text'] ?? '').toString().trim();
    if (text.isEmpty) continue;
    final number = _asInt(e['hadithnumber'], _asInt(e['arabicnumber']));
    var section = -1;
    final ref = e['reference'];
    if (ref is Map && ref['book'] != null) section = _asInt(ref['book'], -1);
    if (section < 0) {
      for (final en in ranges.entries) {
        if (number >= en.value[0] && number <= en.value[1]) {
          section = en.key;
          break;
        }
      }
    }
    if (section < 0) section = 0;
    items.add(HadithItem(number, text, _gradeArabic(e['grades']), section));
  }
  if (items.isEmpty) throw ContentException('لا توجد أحاديث في هذا الكتاب');
  return HadithBookData(names, items);
}

class HadithRepo {
  HadithRepo._();

  static const List<HadithBook> books = [
    HadithBook('bukhari', 'صحيح البخاري', 'الإمام البخاري',
        ['ara-bukhari', 'ara-bukhari1']),
    HadithBook('muslim', 'صحيح مسلم', 'الإمام مسلم', ['ara-muslim']),
    HadithBook('abudawud', 'سنن أبي داود', 'الإمام أبو داود',
        ['ara-abudawud']),
    HadithBook('tirmidhi', 'جامع الترمذي', 'الإمام الترمذي',
        ['ara-tirmidhi']),
    HadithBook('nasai', 'سنن النسائي', 'الإمام النسائي',
        ['ara-nasai', 'ara-nasai1']),
    HadithBook('ibnmajah', 'سنن ابن ماجه', 'الإمام ابن ماجه',
        ['ara-ibnmajah']),
    HadithBook('malik', 'موطأ الإمام مالك', 'الإمام مالك', ['ara-malik']),
    HadithBook('nawawi', 'الأربعون النووية', 'الإمام النووي',
        ['ara-nawawi']),
    HadithBook('qudsi', 'الأحاديث القدسية', 'أحاديث قدسية مختارة',
        ['ara-qudsi']),
  ];

  static final Map<String, HadithBookData> _mem = {};

  static String _cacheName(HadithBook b) => 'hadith_${b.id}.json';

  static Future<bool> isDownloaded(HadithBook b) async =>
      _mem.containsKey(b.id) || await ContentCache.exists(_cacheName(b));

  static Future<void> remove(HadithBook b) async {
    _mem.remove(b.id);
    await ContentCache.delete(_cacheName(b));
  }

  static Future<HadithBookData> load(
    HadithBook b, {
    void Function(double progress)? onProgress,
  }) async {
    final cached = _mem[b.id];
    if (cached != null) return cached;

    final local = await ContentCache.read(_cacheName(b));
    if (local != null) {
      try {
        final data = await compute(parseHadithBook, local);
        _mem[b.id] = data;
        return data;
      } catch (_) {
        await ContentCache.delete(_cacheName(b));
      }
    }

    Object? lastError;
    for (final ed in b.editions) {
      final urls = [
        'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/$ed.min.json',
        'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/$ed.json',
        'https://raw.githubusercontent.com/fawazahmed0/hadith-api/1/editions/$ed.min.json',
      ];
      try {
        final raw = await ContentNet.getFirst(urls, onProgress: onProgress);
        final data = await compute(parseHadithBook, raw);
        await ContentCache.write(_cacheName(b), raw);
        _mem[b.id] = data;
        return data;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError is ContentException) throw lastError;
    throw ContentException('تعذّر تحميل ${b.title}. أعد المحاولة لاحقاً.');
  }
}

// ───────────────────────── التفسير ─────────────────────────

class TafsirEdition {
  final String slug;
  final String title;
  final String author;
  const TafsirEdition(this.slug, this.title, this.author);
}

class TafsirRepo {
  TafsirRepo._();

  static const List<TafsirEdition> editions = [
    TafsirEdition('ar-tafsir-muyassar', 'التفسير الميسر', 'مجمع الملك فهد'),
    TafsirEdition('ar-tafsir-al-jalalayn', 'تفسير الجلالين',
        'المحلي والسيوطي'),
    TafsirEdition('ar-tafsir-ibn-kathir', 'تفسير ابن كثير', 'ابن كثير'),
    TafsirEdition('ar-tafsir-as-saadi', 'تفسير السعدي', 'عبدالرحمن السعدي'),
    TafsirEdition('ar-tafsir-al-tabari', 'تفسير الطبري', 'ابن جرير الطبري'),
    TafsirEdition('ar-tafseer-al-qurtubi', 'تفسير القرطبي', 'القرطبي'),
    TafsirEdition('ar-tafsir-al-baghawi', 'تفسير البغوي', 'البغوي'),
    TafsirEdition('ar-tafsir-al-wasit', 'التفسير الوسيط', 'طنطاوي'),
  ];

  static final Map<String, Map<int, String>> _mem = {};

  static String _cacheName(String slug, int surah) => 'tafsir_${slug}_$surah.json';

  static List<dynamic>? _findAyahList(dynamic j) {
    if (j is List) return j;
    if (j is Map) {
      for (final key in const ['ayahs', 'verses', 'data', 'tafsir']) {
        final v = j[key];
        if (v is List) return v;
      }
      for (final v in j.values) {
        if (v is List && v.isNotEmpty && v.first is Map) return v;
      }
    }
    return null;
  }

  static Map<int, String> _parse(String raw) {
    final list = _findAyahList(jsonDecode(raw));
    final out = <int, String>{};
    if (list != null) {
      for (final e in list) {
        if (e is! Map) continue;
        final n = _asInt(e['ayah'] ?? e['verse'] ?? e['ayah_number'] ?? e['number']);
        final text = (e['text'] ?? '').toString().trim();
        if (n > 0 && text.isNotEmpty) out[n] = text;
      }
    }
    if (out.isEmpty) throw ContentException('لا يوجد تفسير لهذه السورة');
    return out;
  }

  static Future<bool> isCached(String slug, int surah) async =>
      _mem.containsKey('$slug/$surah') ||
      await ContentCache.exists(_cacheName(slug, surah));

  /// تفسير سورة كاملة: رقم الآية ← نص التفسير.
  static Future<Map<int, String>> loadSurah(String slug, int surah) async {
    final key = '$slug/$surah';
    final cached = _mem[key];
    if (cached != null) return cached;

    final local = await ContentCache.read(_cacheName(slug, surah));
    if (local != null) {
      try {
        return _mem[key] = _parse(local);
      } catch (_) {
        await ContentCache.delete(_cacheName(slug, surah));
      }
    }
    final urls = [
      'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/$slug/$surah.json',
      'https://raw.githubusercontent.com/spa5k/tafsir_api/main/tafsir/$slug/$surah.json',
      'https://cdn.statically.io/gh/spa5k/tafsir_api/main/tafsir/$slug/$surah.json',
    ];
    final raw = await ContentNet.getFirst(urls);
    final parsed = _parse(raw);
    await ContentCache.write(_cacheName(slug, surah), raw);
    return _mem[key] = parsed;
  }
}

// ───────────────────────── السيرة ─────────────────────────

class SeerahTopic {
  final String title;
  final String query;
  final String era;
  const SeerahTopic(this.title, this.query, this.era);
}

class SeerahArticle {
  final String title;
  final String text;
  const SeerahArticle(this.title, this.text);
}

class SeerahRepo {
  SeerahRepo._();

  static const String eraBefore = 'قبل البعثة';
  static const String eraMakkah = 'العهد المكي';
  static const String eraMadinah = 'العهد المدني';
  static const String eraAfter = 'الصحابة والخلفاء';
  static const String eraSahaba = 'من أعلام الصحابة';
  static const String eraTabiun = 'من أعلام التابعين';

  static const List<SeerahTopic> topics = [
    SeerahTopic('السيرة النبوية (نظرة شاملة)', 'السيرة النبوية', eraBefore),
    SeerahTopic('مولد النبي ﷺ ونسبه', 'مولد محمد', eraBefore),
    SeerahTopic('عام الفيل', 'عام الفيل', eraBefore),
    SeerahTopic('حلف الفضول', 'حلف الفضول', eraBefore),
    SeerahTopic('خديجة بنت خويلد', 'خديجة بنت خويلد', eraBefore),
    SeerahTopic('غار حراء وبدء الوحي', 'غار حراء', eraMakkah),
    SeerahTopic('الهجرة إلى الحبشة', 'الهجرة إلى الحبشة', eraMakkah),
    SeerahTopic('عام الحزن', 'عام الحزن', eraMakkah),
    SeerahTopic('الإسراء والمعراج', 'الإسراء والمعراج', eraMakkah),
    SeerahTopic('بيعة العقبة', 'بيعة العقبة', eraMakkah),
    SeerahTopic('الهجرة النبوية', 'الهجرة النبوية', eraMakkah),
    SeerahTopic('غزوة بدر', 'غزوة بدر', eraMadinah),
    SeerahTopic('غزوة أحد', 'غزوة أحد', eraMadinah),
    SeerahTopic('غزوة الخندق', 'غزوة الخندق', eraMadinah),
    SeerahTopic('صلح الحديبية', 'صلح الحديبية', eraMadinah),
    SeerahTopic('غزوة خيبر', 'غزوة خيبر', eraMadinah),
    SeerahTopic('غزوة مؤتة', 'غزوة مؤتة', eraMadinah),
    SeerahTopic('فتح مكة', 'فتح مكة', eraMadinah),
    SeerahTopic('غزوة حنين', 'غزوة حنين', eraMadinah),
    SeerahTopic('غزوة تبوك', 'غزوة تبوك', eraMadinah),
    SeerahTopic('حجة الوداع', 'حجة الوداع', eraMadinah),
    SeerahTopic('وفاة النبي ﷺ', 'وفاة محمد', eraMadinah),
    SeerahTopic('أبو بكر الصديق', 'أبو بكر الصديق', eraAfter),
    SeerahTopic('عمر بن الخطاب', 'عمر بن الخطاب', eraAfter),
    SeerahTopic('عثمان بن عفان', 'عثمان بن عفان', eraAfter),
    SeerahTopic('علي بن أبي طالب', 'علي بن أبي طالب', eraAfter),
    SeerahTopic('الخلفاء الراشدون', 'الخلفاء الراشدون', eraAfter),
    SeerahTopic('بلال بن رباح', 'بلال بن رباح', eraSahaba),
    SeerahTopic('خالد بن الوليد', 'خالد بن الوليد', eraSahaba),
    SeerahTopic('سعد بن أبي وقاص', 'سعد بن أبي وقاص', eraSahaba),
    SeerahTopic('الزبير بن العوام', 'الزبير بن العوام', eraSahaba),
    SeerahTopic('طلحة بن عبيد الله', 'طلحة بن عبيد الله', eraSahaba),
    SeerahTopic('عبد الرحمن بن عوف', 'عبد الرحمن بن عوف', eraSahaba),
    SeerahTopic('أبو عبيدة بن الجراح', 'أبو عبيدة بن الجراح', eraSahaba),
    SeerahTopic('حمزة بن عبد المطلب', 'حمزة بن عبد المطلب', eraSahaba),
    SeerahTopic('مصعب بن عمير', 'مصعب بن عمير', eraSahaba),
    SeerahTopic('عمار بن ياسر', 'عمار بن ياسر', eraSahaba),
    SeerahTopic('سلمان الفارسي', 'سلمان الفارسي', eraSahaba),
    SeerahTopic('أبو ذر الغفاري', 'أبو ذر الغفاري', eraSahaba),
    SeerahTopic('أبو هريرة', 'أبو هريرة', eraSahaba),
    SeerahTopic('عبد الله بن مسعود', 'عبد الله بن مسعود', eraSahaba),
    SeerahTopic('عبد الله بن عباس', 'عبد الله بن عباس', eraSahaba),
    SeerahTopic('عبد الله بن عمر', 'عبد الله بن عمر', eraSahaba),
    SeerahTopic('أنس بن مالك', 'أنس بن مالك', eraSahaba),
    SeerahTopic('معاذ بن جبل', 'معاذ بن جبل', eraSahaba),
    SeerahTopic('أبي بن كعب', 'أبي بن كعب', eraSahaba),
    SeerahTopic('زيد بن ثابت', 'زيد بن ثابت', eraSahaba),
    SeerahTopic('أبو أيوب الأنصاري', 'أبو أيوب الأنصاري', eraSahaba),
    SeerahTopic('سعد بن معاذ', 'سعد بن معاذ', eraSahaba),
    SeerahTopic('جعفر بن أبي طالب', 'جعفر بن أبي طالب', eraSahaba),
    SeerahTopic('زيد بن حارثة', 'زيد بن حارثة', eraSahaba),
    SeerahTopic('عمرو بن العاص', 'عمرو بن العاص', eraSahaba),
    SeerahTopic('أسامة بن زيد', 'أسامة بن زيد', eraSahaba),
    SeerahTopic('حسان بن ثابت', 'حسان بن ثابت', eraSahaba),
    SeerahTopic('عائشة بنت أبي بكر', 'عائشة بنت أبي بكر', eraSahaba),
    SeerahTopic('فاطمة الزهراء', 'فاطمة الزهراء', eraSahaba),
    SeerahTopic('أسماء بنت أبي بكر', 'أسماء بنت أبي بكر', eraSahaba),
    SeerahTopic('الخنساء', 'الخنساء', eraSahaba),
    SeerahTopic('خباب بن الأرت', 'خباب بن الأرت', eraSahaba),
    SeerahTopic('صهيب الرومي', 'صهيب الرومي', eraSahaba),
    SeerahTopic('عكرمة بن أبي جهل', 'عكرمة بن أبي جهل', eraSahaba),
    SeerahTopic('أبو سفيان بن حرب', 'أبو سفيان بن حرب', eraSahaba),
    SeerahTopic('عثمان بن مظعون', 'عثمان بن مظعون', eraSahaba),
    SeerahTopic('حذيفة بن اليمان', 'حذيفة بن اليمان', eraSahaba),
    SeerahTopic('سعيد بن زيد', 'سعيد بن زيد', eraSahaba),
    SeerahTopic('المقداد بن عمرو', 'المقداد بن عمرو', eraSahaba),
    SeerahTopic('عدي بن حاتم', 'عدي بن حاتم', eraSahaba),
    SeerahTopic('سعيد بن المسيب', 'سعيد بن المسيب', eraTabiun),
    SeerahTopic('الحسن البصري', 'الحسن البصري', eraTabiun),
    SeerahTopic('محمد بن سيرين', 'محمد بن سيرين', eraTabiun),
    SeerahTopic('عمر بن عبد العزيز', 'عمر بن عبد العزيز', eraTabiun),
    SeerahTopic('علي بن الحسين زين العابدين', 'علي بن الحسين', eraTabiun),
    SeerahTopic('عروة بن الزبير', 'عروة بن الزبير', eraTabiun),
    SeerahTopic('مجاهد بن جبر', 'مجاهد بن جبر', eraTabiun),
    SeerahTopic('عطاء بن أبي رباح', 'عطاء بن أبي رباح', eraTabiun),
    SeerahTopic('طاووس بن كيسان', 'طاووس بن كيسان', eraTabiun),
    SeerahTopic('سعيد بن جبير', 'سعيد بن جبير', eraTabiun),
    SeerahTopic('إبراهيم النخعي', 'إبراهيم النخعي', eraTabiun),
    SeerahTopic('الشعبي', 'عامر الشعبي', eraTabiun),
    SeerahTopic('ابن شهاب الزهري', 'ابن شهاب الزهري', eraTabiun),
    SeerahTopic('وهب بن منبه', 'وهب بن منبه', eraTabiun),
    SeerahTopic('أويس القرني', 'أويس القرني', eraTabiun),
    SeerahTopic('مسروق بن الأجدع', 'مسروق بن الأجدع', eraTabiun),
    SeerahTopic('عكرمة مولى ابن عباس', 'عكرمة مولى ابن عباس', eraTabiun),
    SeerahTopic('نافع مولى ابن عمر', 'نافع مولى ابن عمر', eraTabiun),
    SeerahTopic('ربيعة الرأي', 'ربيعة بن أبي عبد الرحمن', eraTabiun),
    SeerahTopic('مكحول الشامي', 'مكحول', eraTabiun),
    SeerahTopic('قتادة بن دعامة', 'قتادة بن دعامة', eraTabiun),
    SeerahTopic('أبو العالية الرياحي', 'أبو العالية الرياحي', eraTabiun),
    SeerahTopic('القاسم بن محمد بن أبي بكر', 'القاسم بن محمد بن أبي بكر الصديق', eraTabiun),
    SeerahTopic('سالم بن عبد الله بن عمر', 'سالم بن عبد الله بن عمر', eraTabiun),
    SeerahTopic('عبد الله بن المبارك', 'عبد الله بن المبارك', eraTabiun),
  ];

  static final Map<int, SeerahArticle> _mem = {};
  static const String _api = 'https://ar.wikipedia.org/w/api.php';

  static String _cacheName(int i) => 'seerah_$i.json';

  static String _extractUrl(String title) =>
      '$_api?action=query&prop=extracts&explaintext=1&exsectionformat=wiki'
      '&redirects=1&format=json&formatversion=2'
      '&titles=${Uri.encodeQueryComponent(title)}';

  static String _searchUrl(String q) =>
      '$_api?action=query&list=search&srlimit=1&format=json&formatversion=2'
      '&srsearch=${Uri.encodeQueryComponent(q)}';

  static SeerahArticle? _articleFrom(String raw) {
    final j = jsonDecode(raw);
    final query = j is Map ? j['query'] : null;
    final pages = query is Map ? query['pages'] : null;
    if (pages is List && pages.isNotEmpty && pages.first is Map) {
      final p = pages.first as Map;
      final extract = (p['extract'] ?? '').toString().trim();
      if (p['missing'] != true && extract.length > 200) {
        return SeerahArticle((p['title'] ?? '').toString(), extract);
      }
    }
    return null;
  }

  static Future<bool> isCached(int i) async =>
      _mem.containsKey(i) || await ContentCache.exists(_cacheName(i));

  static Future<SeerahArticle> load(int index) async {
    final cached = _mem[index];
    if (cached != null) return cached;
    final topic = topics[index];

    final local = await ContentCache.read(_cacheName(index));
    if (local != null) {
      try {
        final m = jsonDecode(local) as Map;
        return _mem[index] = SeerahArticle(
          (m['title'] ?? topic.title).toString(),
          (m['text'] ?? '').toString(),
        );
      } catch (_) {
        await ContentCache.delete(_cacheName(index));
      }
    }

    SeerahArticle? article;
    final raw = await ContentNet.getFirst([_extractUrl(topic.query)]);
    article = _articleFrom(raw);
    if (article == null) {
      // العنوان غير مطابق تماماً: نبحث عن أقرب مقال.
      final sr = await ContentNet.getFirst([_searchUrl(topic.query)]);
      final j = jsonDecode(sr);
      final query = j is Map ? j['query'] : null;
      final results = query is Map ? query['search'] : null;
      if (results is List && results.isNotEmpty && results.first is Map) {
        final found = (results.first as Map)['title']?.toString();
        if (found != null && found.isNotEmpty) {
          article = _articleFrom(await ContentNet.getFirst([_extractUrl(found)]));
        }
      }
    }
    if (article == null) {
      throw ContentException('لم يتم العثور على هذا الموضوع الآن.');
    }
    final cleaned = SeerahArticle(topic.title, _clean(article.text));
    await ContentCache.write(
      _cacheName(index),
      jsonEncode({'title': cleaned.title, 'text': cleaned.text}),
    );
    return _mem[index] = cleaned;
  }

  static const List<String> _tailHeadings = [
    'مراجع',
    'المراجع',
    'مصادر',
    'المصادر',
    'وصلات خارجية',
    'روابط خارجية',
    'انظر أيضًا',
    'انظر أيضاً',
    'انظر أيضا',
    'هوامش',
    'الهوامش',
    'معرض صور',
    'معرض الصور',
    'قراءة إضافية',
    'ملاحظات',
    'طالع أيضًا',
  ];

  /// يحذف الأقسام الختامية (مراجع…) ويرتّب الفراغات.
  static String _clean(String text) {
    final lines = text.split('\n');
    final out = <String>[];
    for (final line in lines) {
      final m = RegExp(r'^\s*=+\s*(.*?)\s*=+\s*$').firstMatch(line);
      if (m != null && _tailHeadings.contains(m.group(1)?.trim())) break;
      out.add(line.trimRight());
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }
}
