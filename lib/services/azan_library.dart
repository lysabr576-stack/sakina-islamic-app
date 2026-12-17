import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// يقرأ قائمة الأذانات من موقع islamweb.net مباشرةً من هاتف المستخدم.
/// لا نخمّن أي رابط: نأخذ فقط العناصر التي تحمل في صفحتها رابط ملف صوتي
/// مباشر (mp3/m4a/ogg/aac)، وما عداها يُتجاهل.
const String _pageUrl = 'https://www.islamweb.net/en/adhan?page=';

String _decode(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .trim();

/// يحلل صفحة واحدة. كل عنصر: {id, title, url}.
List<Map<String, dynamic>> parseIslamwebAdhanPage(String html) {
  final out = <Map<String, dynamic>>[];
  final urlRe = RegExp(
    r'''https?://[^\s'\"<>]+?\.(?:mp3|m4a|ogg|aac)''',
    caseSensitive: false,
  );
  final idRe = RegExp(r'audioid=(\d+)');
  final labelRe = RegExp(r'''event_label['\"]?\s*:\s*['\"]\d+:([^'\"]*)['\"]''');
  final titleDataRe = RegExp(r'''title_data=["']([^"']*)["']''');

  for (final chunk in html.split('</li>')) {
    final idm = idRe.firstMatch(chunk);
    final urlm = urlRe.firstMatch(chunk);
    if (idm == null || urlm == null) continue;
    final id = int.parse(idm.group(1)!);
    var url = urlm.group(0)!;
    if (url.startsWith('http://')) url = 'https://${url.substring(7)}';

    var title = labelRe.firstMatch(chunk)?.group(1) ??
        titleDataRe.firstMatch(chunk)?.group(1) ??
        '';
    title = _decode(title);
    if (title.isEmpty) title = 'Adhan $id';

    out.add({'id': id, 'title': title, 'url': url});
  }
  return out;
}

/// يجلب كل الصفحات (حتى 10) ويدمجها بلا تكرار.
Future<List<Map<String, dynamic>>> fetchIslamwebAdhans() async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.plain,
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
      },
    ),
  );

  final byId = <int, Map<String, dynamic>>{};
  final seenUrls = <String>{};
  for (var page = 1; page <= 10; page++) {
    try {
      final res = await dio.get<String>('$_pageUrl$page');
      final items = parseIslamwebAdhanPage(res.data ?? '');
      var added = 0;
      for (final item in items) {
        final id = item['id'] as int;
        final url = item['url'] as String;
        if (byId.containsKey(id) || seenUrls.contains(url)) continue;
        byId[id] = item;
        seenUrls.add(url);
        added++;
      }
      if (items.isEmpty || added == 0) break;
    } catch (e) {
      debugPrint('Adhan library page $page failed: $e');
      break;
    }
  }
  return byId.values.toList();
}
