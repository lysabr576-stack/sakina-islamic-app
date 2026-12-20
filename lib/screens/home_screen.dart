import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'package:sakina/services/azan_service.dart';
import 'package:sakina/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'arabesque_background.dart';
import 'calendar_fasting_screen.dart';
import 'islamic_services_screen.dart';
import 'azan_full_screen.dart';


const String _homeBgAssetPath = 'assets/images/CustomScrollView.png';

class _VerseRef {
  final int surah;
  final int verse;

  const _VerseRef(this.surah, this.verse);
}

const List<_VerseRef> _curatedVerses = [
  _VerseRef(3, 139),
  _VerseRef(13, 28),
  _VerseRef(94, 5),
  _VerseRef(94, 6),
  _VerseRef(93, 5),
  _VerseRef(57, 4),
  _VerseRef(3, 173),
  _VerseRef(40, 60),
  _VerseRef(12, 87),
  _VerseRef(12, 100),
  _VerseRef(20, 114),
  _VerseRef(2, 152),
  _VerseRef(2, 186),
  _VerseRef(2, 286),
  _VerseRef(4, 147),
  _VerseRef(5, 3),
  _VerseRef(6, 59),
  _VerseRef(7, 56),
  _VerseRef(8, 29),
  _VerseRef(9, 51),
  _VerseRef(10, 62),
  _VerseRef(11, 6),
  _VerseRef(14, 7),
  _VerseRef(15, 9),
  _VerseRef(16, 97),
  _VerseRef(17, 82),
  _VerseRef(18, 10),
  _VerseRef(19, 96),
  _VerseRef(21, 87),
  _VerseRef(24, 35),
];

const List<String> _dailyHadiths = [
  '«الدِّينُ النَّصِيحَةُ» — رواه مسلم',
  '«خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ» — رواه البخاري',
  '«تَبَسُّمُكَ فِي وَجْهِ أَخِيكَ لَكَ صَدَقَةٌ» — رواه الترمذي',
  '«الْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ» — متفق عليه',
  '«مَنْ لَا يَرْحَمِ النَّاسَ لَا يَرْحَمْهُ اللَّهُ» — متفق عليه',
  '«أَحَبُّ الْأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ» — متفق عليه',
  '«اتَّقِ اللَّهَ حَيْثُمَا كُنْتَ، وَأَتْبِعِ السَّيِّئَةَ الْحَسَنَةَ تَمْحُهَا» — رواه الترمذي',
];

class _PrayerItem {
  final String name;
  final String time;
  final IconData icon;
  final String iconKey;
  final bool isNext;

  const _PrayerItem({
    required this.name,
    required this.time,
    required this.icon,
    required this.iconKey,
    this.isNext = false,
  });

  static IconData iconFromKey(String key) {
    switch (key) {
      case 'fajr':
        return Icons.mosque;
      case 'sunrise':
        return Icons.wb_twilight_rounded;
      case 'dhuhr':
        return Icons.wb_sunny_rounded;
      case 'asr':
        return Icons.sunny_snowing;
      case 'maghrib':
        return Icons.nights_stay_rounded;
      case 'isha':
        return Icons.nightlight_round;
      default:
        return Icons.mosque;
    }
  }
}

class _PrayerBoardState {
  final String city;
  final String nextPrayerName;
  final String dateText;
  final List<_PrayerItem> prayers;
  final bool updatedOnline;

  const _PrayerBoardState({
    required this.city,
    required this.nextPrayerName,
    required this.dateText,
    required this.prayers,
    required this.updatedOnline,
  });

  Map<String, dynamic> toJson() => {
        'city': city,
        'nextPrayerName': nextPrayerName,
        'dateText': dateText,
        'updatedOnline': updatedOnline,
        'prayers': prayers
            .map((p) => {
                  'name': p.name,
                  'time': p.time,
                  'iconKey': p.iconKey,
                  'isNext': p.isNext,
                })
            .toList(),
      };

  factory _PrayerBoardState.fromJson(Map<String, dynamic> json) {
    final list = (json['prayers'] as List<dynamic>? ?? []);
    return _PrayerBoardState(
      city: json['city'] ?? 'Alexandria',
      nextPrayerName: json['nextPrayerName'] ?? 'الفجر',
      dateText: json['dateText'] ?? '',
      updatedOnline: json['updatedOnline'] ?? false,
      prayers: list.map((item) {
        final key = (item['iconKey'] as String?) ?? 'fajr';
        return _PrayerItem(
          name: item['name'] ?? '',
          time: item['time'] ?? '',
          icon: _PrayerItem.iconFromKey(key),
          iconKey: key,
          isNext: item['isNext'] ?? false,
        );
      }).toList(),
    );
  }
}

class _LocationInfo {
  final double lat;
  final double lng;
  final String city;
  final bool fromGps;

  const _LocationInfo({
    required this.lat,
    required this.lng,
    required this.city,
    required this.fromGps,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _cacheKey = 'sakina_prayer_card_cache_v2';
  static const double _fallbackLat = 31.2001;
  static const double _fallbackLng = 29.9187;
  static const String _fallbackCity = 'Alexandria';

  _PrayerBoardState? _prayerBoard;
  bool loading = true;
  String city = _fallbackCity;
  bool _isFullScreenOpen = false;

  @override
  void initState() {
    super.initState();
    AzanService.instance.onTriggerFullScreen = _handleFullScreenAzan;
    // إن فُتح التطبيق من إشعار الأذان (مغلقاً أو والشاشة مقفلة) اعرض الشاشة.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AzanService.instance.checkLaunchFromNative();
    });
    _load(showFeedback: false);
  }

  @override
  void dispose() {
    if (AzanService.instance.onTriggerFullScreen == _handleFullScreenAzan) {
      AzanService.instance.onTriggerFullScreen = null;
    }
    super.dispose();
  }

  void _handleFullScreenAzan(
    String prayerKey,
    RecitationKind kind, {
    bool externalPlayback = false,
  }) {
    if (!mounted || _isFullScreenOpen) return;
    _isFullScreenOpen = true;

    // استبدل AzanFullScreen باسم شاشة الأذان الكاملة لديك إذا كان مختلفاً
    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => AzanFullScreen(
          prayerKey: prayerKey,
          kind: kind,
          externalPlayback: externalPlayback,
        ),
      ),
    )
        .whenComplete(() {
      _isFullScreenOpen = false;
    });
  }

  Map<String, DateTime> _buildTodayPrayerTimesMap(_PrayerBoardState board) {
    final now = DateTime.now();
    final result = <String, DateTime>{};

    const nameToKey = <String, String>{
      'الفجر': 'fajr',
      'الظهر': 'dhuhr',
      'العصر': 'asr',
      'المغرب': 'maghrib',
      'العشاء': 'isha',
    };

    for (final p in board.prayers) {
      final key = nameToKey[p.name];
      final tod = _parseTimeOfDay(p.time);
      if (key != null && tod != null) {
        result[key] = DateTime(
          now.year,
          now.month,
          now.day,
          tod.hour,
          tod.minute,
        );
      }
    }
    return result;
  }

  Future<void> _syncAzanService(
    _PrayerBoardState board, {
    double? latitude,
    double? longitude,
  }) async {
    try {
      final timesMap = _buildTodayPrayerTimesMap(board);
      if (timesMap.isNotEmpty) {
        await AzanService.instance.syncWithExistingPrayerTimes(
          timesMap,
          latitude: latitude,
          longitude: longitude,
        );
      }
    } catch (_) {}
  }
  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
  }

  String _formatDateSlash(DateTime dt) =>
      '${_twoDigits(dt.day)}/${_twoDigits(dt.month)}/${dt.year}';

  TimeOfDay? _parseTimeOfDay(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<_LocationInfo> _resolveLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const _LocationInfo(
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
        return const _LocationInfo(
          lat: _fallbackLat,
          lng: _fallbackLng,
          city: _fallbackCity,
          fromGps: false,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 7),
        ),
      );

      String detectedCity = _fallbackCity;
      try {
        final marks = await geo.placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (marks.isNotEmpty) {
          final place = marks.first;
          final candidate = (place.locality?.trim().isNotEmpty == true)
              ? place.locality!.trim()
              : (place.subAdministrativeArea?.trim().isNotEmpty == true
                  ? place.subAdministrativeArea!.trim()
                  : (place.administrativeArea?.trim() ?? ''));
          if (candidate.isNotEmpty) {
            detectedCity = candidate;
          }
        }
      } catch (_) {}

      return _LocationInfo(
        lat: pos.latitude,
        lng: pos.longitude,
        city: detectedCity,
        fromGps: true,
      );
    } catch (_) {
      return const _LocationInfo(
        lat: _fallbackLat,
        lng: _fallbackLng,
        city: _fallbackCity,
        fromGps: false,
      );
    }
  }

  Future<void> _load({required bool showFeedback}) async {
    setState(() => loading = true);

    try {
      await PrayerService.instance.initNotifications();
    } catch (_) {}

    final now = DateTime.now();
    final loc = await _resolveLocation();
    _PrayerBoardState? resolved;

    try {
      resolved = _calculateOffline(now, loc);
    } catch (_) {}

    try {
      resolved = await _fetchOnline(now, loc);
    } catch (_) {}

    resolved ??= await _loadCached();

    if (resolved != null) {
      await _saveCached(resolved);
      await _syncAzanService(
        resolved,
        latitude: loc.lat,
        longitude: loc.lng,
      );
    }

    if (!mounted) return;
    setState(() {
      city = resolved?.city ?? loc.city;
      if (resolved != null) _prayerBoard = resolved;
      loading = false;
    });

    if (showFeedback && resolved != null) {
      final sourceText = resolved.updatedOnline
          ? 'عبر الإنترنت (${resolved.city})'
          : 'محلياً بدون إنترنت (${resolved.city})';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تحديث المواقيت $sourceText',
            textDirection: ui.TextDirection.rtl,
            style: GoogleFonts.cairo(color: Colors.white),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<_PrayerBoardState> _fetchOnline(
    DateTime now,
    _LocationInfo loc,
  ) async {
    final formattedDate =
        '${_twoDigits(now.day)}-${_twoDigits(now.month)}-${now.year}';
    final uri = Uri.parse(
      'https://api.aladhan.com/v1/timings/$formattedDate'
      '?latitude=${loc.lat}&longitude=${loc.lng}&method=5',
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 6));
    if (response.statusCode != 200) {
      throw Exception('API status ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final timings = (decoded['data'] as Map<String, dynamic>)['timings']
        as Map<String, dynamic>;

    String cleanTime(String raw) {
      final first = raw.split(' ').first;
      final parts = first.split(':');
      if (parts.length < 2) return '--:--';
      return '${_twoDigits(int.parse(parts[0]))}:${_twoDigits(int.parse(parts[1]))}';
    }

    final timesMap = <String, String>{
      'الفجر': cleanTime(timings['Fajr'].toString()),
      'الشروق': cleanTime(timings['Sunrise'].toString()),
      'الظهر': cleanTime(timings['Dhuhr'].toString()),
      'العصر': cleanTime(timings['Asr'].toString()),
      'المغرب': cleanTime(timings['Maghrib'].toString()),
      'العشاء': cleanTime(timings['Isha'].toString()),
    };

    final nextName = _detectNextPrayer(timesMap, now);

    return _PrayerBoardState(
      city: loc.city,
      nextPrayerName: nextName,
      dateText: _formatDateSlash(now),
      updatedOnline: true,
      prayers: _buildItems(timesMap, nextName),
    );
  }

  _PrayerBoardState _calculateOffline(DateTime now, _LocationInfo loc) {
    final coordinates = adhan.Coordinates(loc.lat, loc.lng);
    final params = adhan.CalculationMethod.egyptian.getParameters();
    params.madhab = adhan.Madhab.shafi;

    final dateComponents = adhan.DateComponents(now.year, now.month, now.day);
    final prayerTimes = adhan.PrayerTimes(coordinates, dateComponents, params);

    final timesMap = <String, String>{
      'الفجر': _formatClock(prayerTimes.fajr),
      'الشروق': _formatClock(prayerTimes.sunrise),
      'الظهر': _formatClock(prayerTimes.dhuhr),
      'العصر': _formatClock(prayerTimes.asr),
      'المغرب': _formatClock(prayerTimes.maghrib),
      'العشاء': _formatClock(prayerTimes.isha),
    };

    final nextName = _mapAdhanNext(prayerTimes.nextPrayer());

    return _PrayerBoardState(
      city: loc.city,
      nextPrayerName: nextName,
      dateText: _formatDateSlash(now),
      updatedOnline: false,
      prayers: _buildItems(timesMap, nextName),
    );
  }

  List<_PrayerItem> _buildItems(Map<String, String> times, String nextName) {
    return [
      _PrayerItem(
        name: 'الفجر',
        time: times['الفجر'] ?? '--:--',
        icon: Icons.mosque,
        iconKey: 'fajr',
        isNext: nextName == 'الفجر',
      ),
      _PrayerItem(
        name: 'الشروق',
        time: times['الشروق'] ?? '--:--',
        icon: Icons.wb_twilight_rounded,
        iconKey: 'sunrise',
        isNext: nextName == 'الشروق',
      ),
      _PrayerItem(
        name: 'الظهر',
        time: times['الظهر'] ?? '--:--',
        icon: Icons.wb_sunny_rounded,
        iconKey: 'dhuhr',
        isNext: nextName == 'الظهر',
      ),
      _PrayerItem(
        name: 'العصر',
        time: times['العصر'] ?? '--:--',
        icon: Icons.sunny_snowing,
        iconKey: 'asr',
        isNext: nextName == 'العصر',
      ),
      _PrayerItem(
        name: 'المغرب',
        time: times['المغرب'] ?? '--:--',
        icon: Icons.nights_stay_rounded,
        iconKey: 'maghrib',
        isNext: nextName == 'المغرب',
      ),
      _PrayerItem(
        name: 'العشاء',
        time: times['العشاء'] ?? '--:--',
        icon: Icons.nightlight_round,
        iconKey: 'isha',
        isNext: nextName == 'العشاء',
      ),
    ];
  }

  String _detectNextPrayer(Map<String, String> times, DateTime now) {
    final currentMinutes = now.hour * 60 + now.minute;
    for (final entry in times.entries) {
      final parts = entry.value.split(':');
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      if ((h * 60 + m) > currentMinutes) {
        return entry.key;
      }
    }
    return 'الفجر';
  }

  String _mapAdhanNext(adhan.Prayer prayer) {
    switch (prayer) {
      case adhan.Prayer.fajr:
        return 'الفجر';
      case adhan.Prayer.sunrise:
        return 'الشروق';
      case adhan.Prayer.dhuhr:
        return 'الظهر';
      case adhan.Prayer.asr:
        return 'العصر';
      case adhan.Prayer.maghrib:
        return 'المغرب';
      case adhan.Prayer.isha:
        return 'العشاء';
      case adhan.Prayer.none:
        return 'الفجر';
    }
  }

  Future<void> _saveCached(_PrayerBoardState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(state.toJson()));
  }

  Future<_PrayerBoardState?> _loadCached() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    return _PrayerBoardState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  int _todayVerseIndex() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final dayOfYear = now.difference(startOfYear).inDays;
    return dayOfYear % _curatedVerses.length;
  }

  String _todayHadith() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final dayOfYear = now.difference(startOfYear).inDays;
    return _dailyHadiths[dayOfYear % _dailyHadiths.length];
  }

  TimeOfDay? _timeForPrayerName(String prayerName) {
    final list = _prayerBoard?.prayers;
    if (list == null) return null;
    for (final p in list) {
      if (p.name == prayerName) {
        return _parseTimeOfDay(p.time);
      }
    }
    return null;
  }

  Widget _buildHomeBackground() {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            _homeBgAssetPath,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) =>
                const ArabesqueBackground(child: SizedBox.expand()),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF071A12).withValues(alpha: 0.0),
                  const Color(0xFF071A12).withValues(alpha: 0.08),
                  const Color(0xFF06150E).withValues(alpha: 0.34),
                ],
                stops: const [0.0, 0.40, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fallbackPrayers = <_PrayerItem>[
      const _PrayerItem(
        name: 'الفجر',
        time: '--:--',
        icon: Icons.mosque,
        iconKey: 'fajr',
        isNext: true,
      ),
      const _PrayerItem(
        name: 'الشروق',
        time: '--:--',
        icon: Icons.wb_twilight_rounded,
        iconKey: 'sunrise',
      ),
      const _PrayerItem(
        name: 'الظهر',
        time: '--:--',
        icon: Icons.wb_sunny_rounded,
        iconKey: 'dhuhr',
      ),
      const _PrayerItem(
        name: 'العصر',
        time: '--:--',
        icon: Icons.sunny_snowing,
        iconKey: 'asr',
      ),
      const _PrayerItem(
        name: 'المغرب',
        time: '--:--',
        icon: Icons.nights_stay_rounded,
        iconKey: 'maghrib',
      ),
      const _PrayerItem(
        name: 'العشاء',
        time: '--:--',
        icon: Icons.nightlight_round,
        iconKey: 'isha',
      ),
    ];

    final imsakTime = _timeForPrayerName('الفجر');
    final iftarTime = _timeForPrayerName('المغرب');
    final dateStr = _prayerBoard?.dateText.isNotEmpty == true
        ? _prayerBoard!.dateText
        : _formatDateSlash(DateTime.now());
    final currentCity = _prayerBoard?.city ?? city;

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1E15),
        body: Stack(
          children: [
            _buildHomeBackground(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopGreetingHeader(
                      city: currentCity,
                      dateText: dateStr,
                    ),
                    if (loading && _prayerBoard == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.goldPrimary,
                          backgroundColor: AppColors.surfaceElevated,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Expanded(
                      flex: 42,
                      child: _InteractivePrayerTimesCard(
                        city: currentCity,
                        nextPrayerName: loading && _prayerBoard == null
                            ? 'جارٍ التحميل...'
                            : (_prayerBoard?.nextPrayerName ?? 'الفجر'),
                        dateText: dateStr,
                        prayers: _prayerBoard?.prayers ?? fallbackPrayers,
                        loading: loading,
                        onRefresh: () => _load(showFeedback: true),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      flex: 24,
                      child: _InteractiveDailyVerseCard(
                        initialIndex: _todayVerseIndex(),
                        totalCount: _curatedVerses.length,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      flex: 22,
                      child: _QuickServicesGrid(
                        imsakTime: imsakTime,
                        iftarTime: iftarTime,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'حديث اليوم: ${_todayHadith()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color: const Color(0xFFE8CE82).withValues(alpha: 0.90),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _TopGreetingHeader extends StatelessWidget {
  final String city;
  final String dateText;

  const _TopGreetingHeader({
    required this.city,
    required this.dateText,
  });

  @override
  Widget build(BuildContext context) {
    const goldBright = Color(0xFFE8CE82);
    const goldBase = Color(0xFFD9BE6B);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0A2419).withValues(alpha: 0.78),
                  border: Border.all(
                    color: goldBase.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.home_rounded,
                  color: goldBright,
                  size: 19,
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<AzanGlobalConfig>(
                valueListenable: AzanService.instance.configNotifier,
                builder: (context, cfg, _) {
                  final active = cfg.showCountdownTimer;
                  return Tooltip(
                    message: active
                        ? 'إخفاء إشعار العد التنازلي'
                        : 'إظهار إشعار العد التنازلي',
                    child: InkWell(
                      onTap: () {
                        AzanService.instance.setCountdownTimerVisible(!active);
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              !active
                                  ? 'تم تفعيل إشعار العد التنازلي الدائم'
                                  : 'تم إخفاء إشعار العد التنازلي الدائم',
                              textDirection: ui.TextDirection.rtl,
                              style: GoogleFonts.cairo(color: Colors.white),
                            ),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active
                              ? goldBase.withValues(alpha: 0.24)
                              : const Color(0xFF0A2419).withValues(alpha: 0.78),
                          border: Border.all(
                            color: goldBase.withValues(
                              alpha: active ? 0.90 : 0.45,
                            ),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          active
                              ? Icons.timer_rounded
                              : Icons.timer_off_outlined,
                          color: goldBright,
                          size: 18,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              Text(
                'سكينة',
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.auto_awesome,
                color: goldBright,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'السلام عليكم ورحمة الله',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      'أهلًا بك في سكينة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF081F15).withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: goldBase.withValues(alpha: 0.55),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$city • $dateText',
                      style: GoogleFonts.cairo(
                        color: goldBright,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.location_on_outlined,
                      color: goldBright,
                      size: 13,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InteractivePrayerTimesCard extends StatefulWidget {
  final String city;
  final String nextPrayerName;
  final String dateText;
  final List<_PrayerItem> prayers;
  final bool loading;
  final VoidCallback onRefresh;

  const _InteractivePrayerTimesCard({
    required this.city,
    required this.nextPrayerName,
    required this.dateText,
    required this.prayers,
    required this.loading,
    required this.onRefresh,
  });

  @override
  State<_InteractivePrayerTimesCard> createState() =>
      _InteractivePrayerTimesCardState();
}

class _InteractivePrayerTimesCardState extends State<_InteractivePrayerTimesCard> {
  int? _selectedIndex;

  // متعقب الصلوات مدمج هنا (نفس مفتاح الحفظ القديم حتى يبقى السجل).
  static const List<String> _trackable = <String>[
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];
  Set<String> _done = <String>{};
  String _loadedTrackerKey = '';

  String get _trackerKey {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return 'sakina_tracker_$y-$m-$d';
  }

  @override
  void initState() {
    super.initState();
    _loadTracker();
  }

  Future<void> _loadTracker() async {
    final key = _trackerKey;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(key) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _loadedTrackerKey = key;
        _done = {
          for (final n in _trackable)
            if (saved.contains('صلاة $n')) n,
        };
      });
    } catch (_) {}
  }

  Future<void> _toggleDone(String name) async {
    if (!_trackable.contains(name)) return;
    if (_loadedTrackerKey != _trackerKey) await _loadTracker();
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_done);
    if (!next.add(name)) next.remove(name);
    if (mounted) setState(() => _done = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_trackerKey, [
        for (final n in _trackable)
          if (next.contains(n)) 'صلاة $n',
      ]);
    } catch (_) {}
  }

  String _remainingTimeText(String prayerTime) {
    final parts = prayerTime.split(':');
    if (parts.length < 2) return '';
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return '';

    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, h, m);
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }

    final diff = target.difference(now);
    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);

    if (hours > 0) {
      return 'المتبقي تقريباً $hours س و $minutes د';
    }
    return 'المتبقي تقريباً $minutes دقيقة';
  }

  void _showPrayerDetails(BuildContext context, _PrayerItem item, int index) {
    setState(() => _selectedIndex = index);
    const Color goldAccent = Color(0xFFD9BE6B);
    final remaining = _remainingTimeText(item.time);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F2B1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheet) {
        final canTrack = _trackable.contains(item.name);
        final isDone = _done.contains(item.name);
        return Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: goldAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: goldAccent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Icon(item.icon, color: goldAccent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'صلاة ${item.name}',
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'الوقت: ${item.time} · ${widget.city}',
                            style: GoogleFonts.cairo(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.loading
                          ? null
                          : () {
                              Navigator.of(ctx).pop();
                              widget.onRefresh();
                            },
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: goldAccent,
                        size: 18,
                      ),
                      label: Text(
                        'تحديث',
                        style: GoogleFonts.cairo(
                          color: goldAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (remaining.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.26),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      remaining,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color: goldAccent,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (canTrack) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: isDone
                        ? goldAccent.withValues(alpha: 0.22)
                        : Colors.black.withValues(alpha: 0.26),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        await _toggleDone(item.name);
                        setSheet(() {});
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: goldAccent.withValues(
                              alpha: isDone ? 0.9 : 0.4,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: goldAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isDone
                                  ? 'تم أداء الصلاة ✓ (اضغط للتراجع)'
                                  : 'تم أداء الصلاة',
                              style: GoogleFonts.cairo(
                                color: goldAccent,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'أديت ${_done.length} من 5 صلوات اليوم',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
        });
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() => _selectedIndex = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color cardBgTop = Color(0xFF153D2D);
    const Color cardBgBottom = Color(0xFF0A2218);
    const Color goldAccent = Color(0xFFD9BE6B);
    const Color goldBright = Color(0xFFE8CE82);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gridHeight =
              ((constraints.maxHeight - 86).clamp(96.0, 210.0)) as double;
          final rowSpacing = 6.0;
          final tileHeight = ((gridHeight - rowSpacing * 2) / 3.0)
              .clamp(28.0, 62.0);
          final tileWidth = ((constraints.maxWidth - 28 - 8) / 2.0)
              .clamp(90.0, 240.0);
          final aspectRatio = (tileWidth / tileHeight).clamp(1.8, 4.2);

          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  cardBgTop.withValues(alpha: 0.82),
                  cardBgBottom.withValues(alpha: 0.90),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  Positioned(
                    top: -28,
                    left: -28,
                    child: _IslamicStarPattern(
                      size: 130,
                      color: goldAccent.withValues(alpha: 0.14),
                    ),
                  ),
                  Positioned(
                    top: -28,
                    right: -28,
                    child: _IslamicStarPattern(
                      size: 130,
                      color: goldAccent.withValues(alpha: 0.14),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _PrayerArchFramePainter(
                          borderColor: goldAccent.withValues(alpha: 0.65),
                          glowColor: goldBright.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'الصلاة القادمة',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.mosque,
                                  color: goldBright,
                                  size: 15,
                                ),
                              ],
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                widget.nextPrayerName,
                                key: ValueKey(widget.nextPrayerName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  color: goldBright,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            Text(
                              'تاريخ المواقيت: ${widget.dateText}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                color: Colors.white.withValues(alpha: 0.80),
                                fontSize: 10.5,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: gridHeight,
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: widget.prayers.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: rowSpacing,
                              childAspectRatio: aspectRatio,
                            ),
                            itemBuilder: (context, index) {
                              final item = widget.prayers[index];
                              final isSelected = _selectedIndex == index;
                              return _InteractivePrayerTile(
                                item: item,
                                isSelected: isSelected,
                                done: _done.contains(item.name),
                                onToggle: _trackable.contains(item.name)
                                    ? () => _toggleDone(item.name)
                                    : null,
                                onTap: () =>
                                    _showPrayerDetails(context, item, index),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PrayerArchFramePainter extends CustomPainter {
  final Color borderColor;
  final Color glowColor;

  const _PrayerArchFramePainter({
    required this.borderColor,
    required this.glowColor,
  });

  Path _buildOuterArchPath(Size size) {
    const double r = 24;
    const double archCenterDrop = 14;
    const double archShoulder = 58;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(size.width * 0.5 - archShoulder, 0)
      ..quadraticBezierTo(
        size.width * 0.5,
        archCenterDrop,
        size.width * 0.5 + archShoulder,
        0,
      )
            ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outerPath = _buildOuterArchPath(size);

    final glowPaint = Paint()
      ..color = glowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;

    canvas.drawPath(outerPath, glowPaint);
    canvas.drawPath(outerPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _PrayerArchFramePainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.glowColor != glowColor;
}

class _InteractivePrayerTile extends StatefulWidget {
  final _PrayerItem item;
  final bool isSelected;
  final bool done;
  final VoidCallback onTap;
  final VoidCallback? onToggle;

  const _InteractivePrayerTile({
    required this.item,
    required this.isSelected,
    this.done = false,
    required this.onTap,
    this.onToggle,
  });

  @override
  State<_InteractivePrayerTile> createState() => _InteractivePrayerTileState();
}

class _InteractivePrayerTileState extends State<_InteractivePrayerTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);
    const Color goldBright = Color(0xFFF3DC94);
    final highlighted = widget.item.isNext || widget.isSelected;

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 100),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (val) => setState(() => _pressed = val),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: highlighted
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFA78637),
                        Color(0xFFE7CE80),
                        Color(0xFF947429),
                      ],
                    )
                  : null,
              color: highlighted
                  ? null
                  : const Color(0xFF0D2A1E).withValues(alpha: 0.78),
              border: Border.all(
                color: highlighted
                    ? goldBright
                    : goldAccent.withValues(alpha: 0.34),
                width: highlighted ? 1.5 : 1.0,
              ),
              boxShadow: highlighted
                  ? [
                      BoxShadow(
                        color: goldAccent.withValues(alpha: 0.32),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                if (widget.onToggle != null) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onToggle,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          color: widget.done
                              ? (highlighted
                                  ? const Color(0xFF0E2118)
                                  : goldBright)
                              : Colors.transparent,
                          border: Border.all(
                            color: highlighted
                                ? const Color(0xFF0E2118)
                                : goldBright,
                            width: 1.6,
                          ),
                        ),
                        child: widget.done
                            ? Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: highlighted
                                    ? goldBright
                                    : const Color(0xFF0E2118),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: highlighted
                              ? const Color(0xFF0E2118)
                              : Colors.white,
                          fontSize: 12,
                          fontWeight: highlighted
                              ? FontWeight.w800
                              : FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.item.time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: highlighted
                              ? const Color(0xFF0E2118)
                              : Colors.white.withValues(alpha: 0.92),
                          fontSize: 11.5,
                          fontWeight: highlighted
                              ? FontWeight.w800
                              : FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  widget.item.icon,
                  color: highlighted ? const Color(0xFF0E2118) : goldBright,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class _InteractiveDailyVerseCard extends StatefulWidget {
  final int initialIndex;
  final int totalCount;

  const _InteractiveDailyVerseCard({
    required this.initialIndex,
    required this.totalCount,
  });

  @override
  State<_InteractiveDailyVerseCard> createState() =>
      _InteractiveDailyVerseCardState();
}

class _InteractiveDailyVerseCardState
    extends State<_InteractiveDailyVerseCard> {
  static const String _savedKey = 'sakina_saved_daily_verses_v1';
  late int _currentIndex;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex % widget.totalCount;
    _loadSavedState();
  }

  @override
  void didUpdateWidget(covariant _InteractiveDailyVerseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex) {
      _currentIndex = widget.initialIndex % widget.totalCount;
      _loadSavedState();
    }
  }

  _VerseRef get _ref => _curatedVerses[_currentIndex];
  String get _verseText => quran.getVerse(_ref.surah, _ref.verse);
  String get _surahName => quran.getSurahNameArabic(_ref.surah);
  String get _verseKey => '${_ref.surah}:${_ref.verse}';

  String get _formattedText =>
      '﴿$_verseText﴾\n— سورة $_surahName - الآية ${_ref.verse}\nتطبيق سكينة';

  Future<void> _loadSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList(_savedKey) ?? const <String>[];
      if (!mounted) return;
      setState(() => _isSaved = savedList.contains(_verseKey));
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList =
          List<String>.from(prefs.getStringList(_savedKey) ?? const <String>[]);

      final nextSaved = !_isSaved;
      if (nextSaved) {
        if (!savedList.contains(_verseKey)) {
          savedList.add(_verseKey);
        }
      } else {
        savedList.remove(_verseKey);
      }

      await prefs.setStringList(_savedKey, savedList);
      if (!mounted) return;
      setState(() => _isSaved = nextSaved);

      _showSnack(
        nextSaved ? 'تم حفظ الآية في المفضلة' : 'تمت إزالة الآية من المحفوظات',
      );
    } catch (_) {}
  }

  Future<void> _copyVerse() async {
    await Clipboard.setData(ClipboardData(text: _formattedText));
    if (!mounted) return;
    _showSnack('تم نسخ الآية');
  }

  void _stepVerse(int delta) {
    setState(() {
      _currentIndex =
          (_currentIndex + delta + widget.totalCount) % widget.totalCount;
    });
    _loadSavedState();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          textDirection: ui.TextDirection.rtl,
          style: GoogleFonts.cairo(color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color bgTop = Color(0xFF143B2C);
    const Color bgBottom = Color(0xFF0A2118);
    const Color goldOuter = Color(0xFFD9BE6B);
    const Color goldBright = Color(0xFFE8CE82);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              bgTop.withValues(alpha: 0.84),
              bgBottom.withValues(alpha: 0.92),
            ],
          ),
          border: Border.all(
            color: goldOuter.withValues(alpha: 0.62),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.34),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _VerseFramePainter(
                      borderColor: goldOuter.withValues(alpha: 0.36),
                      ornamentColor: goldBright.withValues(alpha: 0.36),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              color: goldBright,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'الآية اليومية',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MiniIconAction(
                              icon: Icons.chevron_right_rounded,
                              tooltip: 'الآية السابقة',
                              onTap: () => _stepVerse(-1),
                            ),
                            const SizedBox(width: 4),
                            _MiniIconAction(
                              icon: Icons.chevron_left_rounded,
                              tooltip: 'الآية التالية',
                              onTap: () => _stepVerse(1),
                            ),
                            const SizedBox(width: 4),
                            _MiniIconAction(
                              icon: Icons.copy_rounded,
                              tooltip: 'نسخ الآية',
                              onTap: _copyVerse,
                            ),
                            const SizedBox(width: 4),
                            _MiniIconAction(
                              icon: _isSaved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              tooltip: _isSaved ? 'محفوظة' : 'حفظ الآية',
                              active: _isSaved,
                              onTap: _toggleSave,
                            ),
                          ],
                        ),
                      ],
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            key: ValueKey(_verseKey),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A2419)
                                  .withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: goldOuter.withValues(alpha: 0.45),
                                width: 1.0,
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, box) => Center(
                                // عرض ثابت ليلتفّ النص على عدة أسطر، ثم يصغّر
                                // فقط عند الحاجة ليتسع في الارتفاع المتاح.
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: box.maxWidth,
                                    child: Text(
                                      '﴿$_verseText﴾',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.amiri(
                                        fontSize: 18.5,
                                        height: 1.55,
                                        fontWeight: FontWeight.w700,
                                        color: goldBright,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'سورة $_surahName - الآية ${_ref.verse}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _MiniIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    const Color goldBright = Color(0xFFE8CE82);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: active
                ? goldBright.withValues(alpha: 0.24)
                : const Color(0xFF071A12).withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: goldBright.withValues(alpha: active ? 0.85 : 0.34),
            ),
          ),
          child: Icon(icon, size: 13, color: goldBright),
        ),
      ),
    );
  }
}

void openSakinaService(
  BuildContext context,
  String serviceTitle, {
  TimeOfDay? imsakTime,
  TimeOfDay? iftarTime,
}) {
  Widget? targetScreen;

  switch (serviceTitle.trim()) {
    case 'الأدعية':
      targetScreen = const DuasScreen();
      break;
    case 'أسماء الله الحسنى':
      targetScreen = const AsmaAlHusnaScreen();
      break;
    case 'الشهادة':
      targetScreen = const ShahadaScreen();
      break;
    case 'الصيام والتقويم':
      targetScreen = FastingCalendarScreen(
        imsakTime: imsakTime ?? const TimeOfDay(hour: 5, minute: 8),
        iftarTime: iftarTime ?? const TimeOfDay(hour: 16, minute: 56),
      );
      break;
    default:
      targetScreen = null;
  }

  if (targetScreen == null) return;

  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => targetScreen!),
  );
}

class _ServiceEntry {
  final IconData icon;
  final String label;

  const _ServiceEntry({required this.icon, required this.label});
}

class _QuickServicesGrid extends StatelessWidget {
  final TimeOfDay? imsakTime;
  final TimeOfDay? iftarTime;

  const _QuickServicesGrid({
    this.imsakTime,
    this.iftarTime,
  });

  static const List<_ServiceEntry> _services = <_ServiceEntry>[
    _ServiceEntry(icon: Icons.menu_book_rounded, label: 'الأدعية'),
    _ServiceEntry(icon: Icons.auto_awesome_rounded, label: 'أسماء الله الحسنى'),
    _ServiceEntry(icon: Icons.verified_user_outlined, label: 'الشهادة'),
    _ServiceEntry(icon: Icons.nights_stay_rounded, label: 'الصيام والتقويم'),
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const rowGap = 4.0;
          const colGap = 10.0;
          final rowHeight =
              ((constraints.maxHeight - rowGap) / 2.0).clamp(46.0, 96.0);
          final itemWidth =
              ((constraints.maxWidth - colGap) / 2.0).clamp(64.0, 190.0);

          return Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: rowHeight,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 2; i++) ...[
                      if (i > 0) const SizedBox(width: colGap),
                      SizedBox(
                        width: itemWidth,
                        child: _QuickServiceItem(
                          item: _services[i],
                          availableHeight: rowHeight,
                          onTap: () => openSakinaService(
                            context,
                            _services[i].label,
                            imsakTime: imsakTime,
                            iftarTime: iftarTime,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                height: rowHeight,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 2; i < _services.length; i++) ...[
                      if (i > 2) const SizedBox(width: colGap),
                      SizedBox(
                        width: itemWidth,
                        child: _QuickServiceItem(
                          item: _services[i],
                          availableHeight: rowHeight,
                          onTap: () => openSakinaService(
                            context,
                            _services[i].label,
                            imsakTime: imsakTime,
                            iftarTime: iftarTime,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickServiceItem extends StatelessWidget {
  final _ServiceEntry item;
  final double availableHeight;
  final VoidCallback onTap;

  const _QuickServiceItem({
    required this.item,
    required this.availableHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);
    const Color goldBright = Color(0xFFE8CE82);
    final pillHeight = (availableHeight - 16).clamp(26.0, 52.0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: goldBright.withValues(alpha: 0.16),
        highlightColor: goldBright.withValues(alpha: 0.08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: pillHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    goldAccent.withValues(alpha: 0.24),
                    const Color(0xFF0A2318).withValues(alpha: 0.88),
                  ],
                ),
                border: Border.all(
                  color: goldBright.withValues(alpha: 0.65),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  item.icon,
                  color: goldBright,
                  size: (pillHeight * 0.50).clamp(15.0, 23.0),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseFramePainter extends CustomPainter {
  final Color borderColor;
  final Color ornamentColor;

  const _VerseFramePainter({
    required this.borderColor,
    required this.ornamentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final innerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(5, 5, size.width - 10, size.height - 10),
      const Radius.circular(15),
    );

    final framePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawRRect(innerRect, framePaint);

    final dotPaint = Paint()
      ..color = ornamentColor
      ..style = PaintingStyle.fill;

    const double inset = 10;
    final corners = [
      Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ];

    for (final c in corners) {
      canvas.drawCircle(c, 2.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _VerseFramePainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.ornamentColor != ornamentColor;
}

class _IslamicStarPattern extends StatelessWidget {
  final double size;
  final Color color;

  const _IslamicStarPattern({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _StarPainter(color: color),
    );
  }
}

class _StarPainter extends CustomPainter {
  final Color color;
  _StarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    for (int r = 0; r < 3; r++) {
      final currentRadius = radius * (1 - r * 0.25);
      _drawOctagram(canvas, center, currentRadius, paint);
    }
  }

  void _drawOctagram(Canvas canvas, Offset center, double radius, Paint paint) {
    for (int square = 0; square < 2; square++) {
      final path = Path();
      final angleOffset = square * (math.pi / 4);
      for (int i = 0; i < 4; i++) {
        final angle = angleOffset + i * (math.pi / 2);
        final point = Offset(
          center.dx + radius * math.cos(angle),
                    center.dy + radius * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter oldDelegate) =>
      oldDelegate.color != color;
}
