import 'dart:convert';
import 'package:http/http.dart' as http;

class PrayerTimes {
  const PrayerTimes({required this.date, required this.times});
  final String date;
  final Map<String, String> times;
}

class PrayerService {
  static const names = <String, String>{
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };

  Future<PrayerTimes> byCity({
    required String city,
    String country = 'Egypt',
    int method = 5,
  }) async {
    final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': city,
      'country': country,
      'method': '$method',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('تعذر تحميل مواقيت الصلاة (${response.statusCode})');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (decoded['code'] != 200) throw Exception('خدمة المواقيت لم تُرجع بيانات صحيحة');
    final data = decoded['data'] as Map<String, dynamic>;
    final raw = data['timings'] as Map<String, dynamic>;
    final times = <String, String>{};
    for (final key in names.keys) {
      final value = (raw[key] ?? '').toString().split(' ').first;
      if (value.isNotEmpty) times[key] = value;
    }
    return PrayerTimes(date: data['date']['readable'].toString(), times: times);
  }
}
