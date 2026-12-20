import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerSchedule {
  final String cityName;
  final double latitude;
  final double longitude;
  final DateTime date;
  final Map<String, DateTime> times;
  final bool isFromGps;

  const PrayerSchedule({
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.date,
    required this.times,
    required this.isFromGps,
  });

  String formattedTime(String prayerKey) {
    final dt = times[prayerKey];
    if (dt == null) return '--:--';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m ${dt.hour < 12 ? 'ص' : 'م'}';
  }

  Map<String, dynamic> toJson() => {
        'cityName': cityName,
        'latitude': latitude,
        'longitude': longitude,
        'date': date.toIso8601String(),
        'times': times.map((k, v) => MapEntry(k, v.toIso8601String())),
        'isFromGps': isFromGps,
      };

  factory PrayerSchedule.fromJson(Map<String, dynamic> json) {
    final rawTimes = (json['times'] as Map<String, dynamic>? ?? {});
    return PrayerSchedule(
      cityName: json['cityName'] as String? ?? 'الإسكندرية',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 31.2001,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 29.9187,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      times: rawTimes.map(
        (k, v) => MapEntry(k, DateTime.tryParse(v.toString()) ?? DateTime.now()),
      ),
      isFromGps: json['isFromGps'] as bool? ?? false,
    );
  }
}

class PrayerService {
  PrayerService._();
  static final PrayerService instance = PrayerService._();

  static const String _cacheKey = 'sakina_prayer_schedule_v1';
  static const double _fallbackLat = 31.2001;
  static const double _fallbackLng = 29.9187;
  static const String _fallbackCity = 'الإسكندرية';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _notificationsInitialized = false;

  Future<({double lat, double lng, String city, bool fromGps})>
      resolveLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (
          lat: _fallbackLat,
          lng: _fallbackLng,
          city: _fallbackCity,
          fromGps: false,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return (
          lat: _fallbackLat,
          lng: _fallbackLng,
          city: _fallbackCity,
          fromGps: false,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final city = await _resolveCityName(pos.latitude, pos.longitude);
      return (
        lat: pos.latitude,
        lng: pos.longitude,
        city: city,
        fromGps: true,
      );
    } catch (e) {
      debugPrint('Location fallback triggered: $e');
      return (
        lat: _fallbackLat,
        lng: _fallbackLng,
        city: _fallbackCity,
        fromGps: false,
      );
    }
  }

  Future<String> _resolveCityName(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final name = p.locality?.trim().isNotEmpty == true
            ? p.locality!.trim()
            : (p.subAdministrativeArea?.trim().isNotEmpty == true
                ? p.subAdministrativeArea!.trim()
                : (p.administrativeArea?.trim().isNotEmpty == true
                    ? p.administrativeArea!.trim()
                    : _fallbackCity));
        return name;
      }
    } catch (e) {
      debugPrint('Geocoding fallback: $e');
    }
    return _fallbackCity;
  }

  Future<PrayerSchedule> getTodaySchedule({bool forceGps = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    double lat = _fallbackLat;
    double lng = _fallbackLng;
    String city = _fallbackCity;
    bool fromGps = false;

    if (forceGps) {
      final loc = await resolveLocation();
      lat = loc.lat;
      lng = loc.lng;
      city = loc.city;
      fromGps = loc.fromGps;
    }

    final schedule = calculateLocalSchedule(
      latitude: lat,
      longitude: lng,
      cityName: city,
      date: now,
      isFromGps: fromGps,
    );

    await prefs.setString(_cacheKey, jsonEncode(schedule.toJson()));
    return schedule;
  }

  Future<PrayerSchedule?> getCachedSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final s = PrayerSchedule.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final now = DateTime.now();
      final d = s.date;
      // لا نعرض أوقات يوم قديم: نعيد حسابها لليوم بنفس الموقع.
      if (d.year != now.year || d.month != now.month || d.day != now.day) {
        return calculateLocalSchedule(
          latitude: s.latitude,
          longitude: s.longitude,
          cityName: s.cityName,
          date: now,
          isFromGps: s.isFromGps,
        );
      }
      return s;
    } catch (_) {
      return null;
    }
  }

  PrayerSchedule calculateLocalSchedule({
    required double latitude,
    required double longitude,
    required String cityName,
    required DateTime date,
    bool isFromGps = false,
  }) {
    final coordinates = Coordinates(latitude, longitude);
    final params = CalculationMethod.egyptian.getParameters()
      ..madhab = Madhab.shafi;
    final dateComponents = DateComponents.from(date);
    final prayerTimes = PrayerTimes(coordinates, dateComponents, params);

    return PrayerSchedule(
      cityName: cityName,
      latitude: latitude,
      longitude: longitude,
      date: date,
      isFromGps: isFromGps,
      times: {
        'fajr': prayerTimes.fajr,
        'sunrise': prayerTimes.sunrise,
        'dhuhr': prayerTimes.dhuhr,
        'asr': prayerTimes.asr,
        'maghrib': prayerTimes.maghrib,
        'isha': prayerTimes.isha,
      },
    );
  }
    ({String key, String label, DateTime time})? getNextPrayer(
    PrayerSchedule schedule, {
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();
    const order = [
      ('fajr', 'الفجر'),
      ('sunrise', 'الشروق'),
      ('dhuhr', 'الظهر'),
      ('asr', 'العصر'),
      ('maghrib', 'المغرب'),
      ('isha', 'العشاء'),
    ];

    for (final item in order) {
      final t = schedule.times[item.$1];
      if (t != null && t.isAfter(now)) {
        return (key: item.$1, label: item.$2, time: t);
      }
    }

    final tomorrow = schedule.date.add(const Duration(days: 1));
    final nextDaySchedule = calculateLocalSchedule(
      latitude: schedule.latitude,
      longitude: schedule.longitude,
      cityName: schedule.cityName,
      date: tomorrow,
      isFromGps: schedule.isFromGps,
    );
    final nextFajr = nextDaySchedule.times['fajr'];
    if (nextFajr != null) {
      return (key: 'fajr', label: 'الفجر', time: nextFajr);
    }
    return null;
  }

  Future<void> initNotifications() async {
    if (_notificationsInitialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(initSettings);

    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();

      const adhanChannel = AndroidNotificationChannel(
        'sakina_adhan_channel',
        'تنبيهات الأذان ومواقيت الصلاة',
        description: 'قناة إشعارات مواقيت الصلاة وتنبيه الأذان',
        importance: Importance.max,
        playSound: true,
      );
      await androidPlugin.createNotificationChannel(adhanChannel);
    }

    _notificationsInitialized = true;
  }

  Future<void> showAdhanTestNotification(String prayerArabicName) async {
    await initNotifications();

    const androidDetails = AndroidNotificationDetails(
      'sakina_adhan_channel',
      'تنبيهات الأذان ومواقيت الصلاة',
      channelDescription: 'قناة إشعارات مواقيت الصلاة وتنبيه الأذان',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);
    await _notifications.show(
      DateTime.now().millisecond,
      'حان الآن موعد أذان $prayerArabicName',
      'تطبيق سكينة — أذان $prayerArabicName',
      details,
    );
  }
}
