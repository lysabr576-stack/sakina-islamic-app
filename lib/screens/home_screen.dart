import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class _VerseRef {
  final int surah;
  final int verse;

  const _VerseRef(this.surah, this.verse);
}

const List<_VerseRef> _curatedVerses = [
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
  _VerseRef(3, 139),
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
        return Icons.mosque_outlined;
      case 'sunrise':
        return Icons.wb_twilight_rounded;
      case 'dhuhr':
        return Icons.wb_sunny_rounded;
      case 'asr':
        return Icons.sunny_snowing;
      case 'maghrib':
        return Icons.nights_stay_outlined;
      case 'isha':
        return Icons.dark_mode_rounded;
      default:
        return Icons.mosque_outlined;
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

  @override
  void initState() {
    super.initState();
    _load(showFeedback: false);
  }

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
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
    final dateText = '${now.day}/${now.month}/${now.year}';

    return _PrayerBoardState(
      city: loc.city,
      nextPrayerName: nextName,
      dateText: dateText,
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
    final dateText = '${now.day}/${now.month}/${now.year}';

    return _PrayerBoardState(
      city: loc.city,
      nextPrayerName: nextName,
      dateText: dateText,
      updatedOnline: false,
      prayers: _buildItems(timesMap, nextName),
    );
  }

  List<_PrayerItem> _buildItems(Map<String, String> times, String nextName) {
    return [
      _PrayerItem(
        name: 'الفجر',
        time: times['الفجر'] ?? '--:--',
        icon: Icons.mosque_outlined,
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
        icon: Icons.nights_stay_outlined,
        iconKey: 'maghrib',
        isNext: nextName == 'المغرب',
      ),
      _PrayerItem(
        name: 'العشاء',
        time: times['العشاء'] ?? '--:--',
        icon: Icons.dark_mode_rounded,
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

  @override
  Widget build(BuildContext context) {
    final fallbackPrayers = <_PrayerItem>[
      const _PrayerItem(
        name: 'الفجر',
        time: '--:--',
        icon: Icons.mosque_outlined,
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
        icon: Icons.nights_stay_outlined,
        iconKey: 'maghrib',
      ),
      const _PrayerItem(
        name: 'العشاء',
        time: '--:--',
        icon: Icons.dark_mode_rounded,
        iconKey: 'isha',
      ),
    ];

    return ArabesqueBackground(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 46, 20, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.background, AppColors.surfaceElevated],
                ),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome,
                          color: AppColors.goldLight, size: 28),
                      const SizedBox(width: 10),
                      Text(
                        'سَكِينَة',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.mosque_outlined, color: AppColors.goldLight),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'السلام عليكم ورحمة الله',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  Text(
                    'أهلًا بك في سكينة',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _today(),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            sliver: SliverList.list(
              children: [
                if (loading && _prayerBoard == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(
                      color: AppColors.goldPrimary,
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  ),
                _InteractivePrayerTimesCard(
                  city: _prayerBoard?.city ?? city,
                  nextPrayerName: loading && _prayerBoard == null
                      ? 'جارٍ التحميل...'
                      : (_prayerBoard?.nextPrayerName ?? 'الفجر'),
                  dateText: _prayerBoard?.dateText ?? _today(),
                  prayers: _prayerBoard?.prayers ?? fallbackPrayers,
                  loading: loading,
                  onRefresh: () => _load(showFeedback: true),
                ),
                const SizedBox(height: 12),
                const _QuickServicesGrid(),
                const SizedBox(height: 12),
                _InteractiveDailyVerseCard(
                  initialIndex: _todayVerseIndex(),
                  totalCount: _curatedVerses.length,
                ),
                const SizedBox(height: 12),
                Text(
                  'ملاحظة: يتم تحديد الموقع تلقائياً عند الإمكان، وفي حال عدم توفره يتم الاعتماد على الإسكندرية.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _today() =>
      '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';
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

class _InteractivePrayerTimesCardState extends State<_InteractivePrayerTimesCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.loading) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _InteractivePrayerTimesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!widget.loading && _spinController.isAnimating) {
      _spinController.stop();
      _spinController.reset();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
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
      backgroundColor: const Color(0xFF17362A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: goldAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'الوقت: ${item.time} · ${widget.city}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.isNext)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: goldAccent.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: goldAccent),
                        ),
                        child: const Text(
                          'القادمة',
                          style: TextStyle(
                            color: goldAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                if (remaining.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      remaining,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: goldAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() => _selectedIndex = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color cardBgTop = Color(0xFF285543);
    const Color cardBgBottom = Color(0xFF1A3D2F);
    const Color goldAccent = Color(0xFFD9BE6B);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cardBgTop, cardBgBottom],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                top: -35,
                left: -35,
                child: _IslamicStarPattern(
                  size: 160,
                  color: goldAccent.withValues(alpha: 0.14),
                ),
              ),
              Positioned(
                bottom: -45,
                right: -35,
                child: _IslamicStarPattern(
                  size: 150,
                  color: goldAccent.withValues(alpha: 0.12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الصلاة القادمة',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Text(
                                widget.nextPrayerName,
                                key: ValueKey(widget.nextPrayerName),
                                style: const TextStyle(
                                  color: goldAccent,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: widget.onRefresh,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: goldAccent.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: goldAccent,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.city,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تاريخ المواقيت: ${widget.dateText}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.prayers.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 3.0,
                      ),
                      itemBuilder: (context, index) {
                        final item = widget.prayers[index];
                        final isSelected = _selectedIndex == index;
                        return _InteractivePrayerTile(
                          item: item,
                          isSelected: isSelected,
                          onTap: () => _showPrayerDetails(context, item, index),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: widget.loading ? null : widget.onRefresh,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.loading ? 'جارٍ التحديث...' : 'تحديث',
                                style: const TextStyle(
                                  color: goldAccent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              RotationTransition(
                                turns: _spinController,
                                child: const Icon(
                                  Icons.refresh_rounded,
                                  color: goldAccent,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                        ),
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

class _InteractivePrayerTile extends StatefulWidget {
  final _PrayerItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _InteractivePrayerTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_InteractivePrayerTile> createState() => _InteractivePrayerTileState();
}

class _InteractivePrayerTileState extends State<_InteractivePrayerTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);
    final highlighted = widget.item.isNext || widget.isSelected;

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 110),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (val) => setState(() => _pressed = val),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: highlighted
                      ? LinearGradient(
                          colors: [
                            goldAccent.withValues(alpha: 0.24),
                            const Color(0xFF2B5845).withValues(alpha: 0.85),
                          ],
                        )
                      : null,
                  color: highlighted
                      ? null
                      : const Color(0xFF2A5442).withValues(alpha: 0.75),
                  border: Border.all(
                    color: highlighted
                        ? goldAccent
                        : Colors.white.withValues(alpha: 0.12),
                    width: highlighted ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.item.icon,
                      color: goldAccent,
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        '${widget.item.name} ${widget.item.time}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: highlighted ? goldAccent : Colors.white,
                          fontSize: 13.5,
                          fontWeight:
                              highlighted ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
class _QuickServiceSpec {
  final String id;
  final String title;
  final IconData icon;

  const _QuickServiceSpec({
    required this.id,
    required this.title,
    required this.icon,
  });
}

class _QuickServicesGrid extends StatefulWidget {
  const _QuickServicesGrid();

  @override
  State<_QuickServicesGrid> createState() => _QuickServicesGridState();
}

class _QuickServicesGridState extends State<_QuickServicesGrid> {
  static const List<_QuickServiceSpec> _services = [
    _QuickServiceSpec(
      id: 'names',
      title: 'أسماء الله الحسنى',
      icon: Icons.auto_awesome_rounded,
    ),
    _QuickServiceSpec(
      id: 'duas',
      title: 'الأدعية',
      icon: Icons.mark_email_read_rounded,
    ),
    _QuickServiceSpec(
      id: 'calendar',
      title: 'التقويم',
      icon: Icons.calendar_month_rounded,
    ),
    _QuickServiceSpec(
      id: 'shahada',
      title: 'الشهادة',
      icon: Icons.verified_rounded,
    ),
    _QuickServiceSpec(
      id: 'tracker',
      title: 'المتعقب',
      icon: Icons.fact_check_rounded,
    ),
    _QuickServiceSpec(
      id: 'fasting',
      title: 'صيام',
      icon: Icons.nights_stay_rounded,
    ),
  ];

  void _openServiceSheet(BuildContext context, _QuickServiceSpec service) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF153226),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: _ServiceSheetBody(service: service),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0xFF152E24).withValues(alpha: 0.88),
          border: Border.all(
            color: goldAccent.withValues(alpha: 0.25),
            width: 1.1,
          ),
        ),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            childAspectRatio: 0.96,
          ),
          itemBuilder: (context, index) {
            final item = _services[index];
            return _QuickServiceTile(
              spec: item,
              onTap: () => _openServiceSheet(context, item),
            );
          },
        ),
      ),
    );
  }
}

class _QuickServiceTile extends StatefulWidget {
  final _QuickServiceSpec spec;
  final VoidCallback onTap;

  const _QuickServiceTile({
    required this.spec,
    required this.onTap,
  });

  @override
  State<_QuickServiceTile> createState() => _QuickServiceTileState();
}

class _QuickServiceTileState extends State<_QuickServiceTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);

    return AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 110),
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (v) => setState(() => _pressed = v),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF234D3C),
                    Color(0xFF18382B),
                  ],
                ),
                border: Border.all(
                  color: goldAccent.withValues(alpha: 0.42),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                widget.spec.icon,
                color: goldAccent,
                size: 26,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              widget.spec.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceSheetBody extends StatefulWidget {
  final _QuickServiceSpec service;

  const _ServiceSheetBody({required this.service});

  @override
  State<_ServiceSheetBody> createState() => _ServiceSheetBodyState();
}

class _ServiceSheetBodyState extends State<_ServiceSheetBody> {
  static const String _trackerKey = 'sakina_daily_tracker_v1';
  static const String _fastingKey = 'sakina_fasting_today_v1';

  final List<String> _trackerItems = const [
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
    'ورد القرآن',
    'أذكار الصباح والمساء',
  ];

  Set<String> _completed = <String>{};
  bool _fastingToday = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  String get _todaySuffix {
    final now = DateTime.now();
    return '${now.year}_${now.month}_${now.day}';
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getStringList('${_trackerKey}_$_todaySuffix') ?? const <String>[];
    final fasting = prefs.getBool('${_fastingKey}_$_todaySuffix') ?? false;
    if (!mounted) return;
    setState(() {
      _completed = saved.toSet();
      _fastingToday = fasting;
    });
  }

  Future<void> _toggleTracker(String label) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_completed.contains(label)) {
        _completed.remove(label);
      } else {
        _completed.add(label);
      }
    });
    await prefs.setStringList(
      '${_trackerKey}_$_todaySuffix',
      _completed.toList(),
    );
  }

  Future<void> _toggleFasting(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _fastingToday = value);
    await prefs.setBool('${_fastingKey}_$_todaySuffix', value);
  }

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(widget.service.icon, color: goldAccent, size: 22),
            const SizedBox(width: 8),
            Text(
              widget.service.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildContent(goldAccent),
      ],
    );
  }

  Widget _buildContent(Color goldAccent) {
    switch (widget.service.id) {
      case 'names':
        const names = [
          ('الرَّحْمَنُ', 'ذو الرحمة الواسعة التي وسعت كل شيء'),
          ('الرَّحِيمُ', 'الموصل رحمته لمن يشاء من عباده'),
          ('الْمَلِكُ', 'المتصرف في ملكه كيف يشاء'),
          ('الْقُدُّوسُ', 'المنزه عن كل نقص وعيب'),
          ('السَّلَامُ', 'السالم من كل عيب والناشر للأمان'),
          ('اللَّطِيفُ', 'البر بعباده الذي ييسر لهم الخير من حيث لا يحتسبون'),
        ];
        return Column(
          children: names
              .map(
                (n) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: goldAccent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        n.$1,
                        style: TextStyle(
                          color: goldAccent,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          n.$2,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        );

      case 'duas':
        const duas = [
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ.',
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
          'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ.',
        ];
        return Column(
          children: duas
              .map(
                (d) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: goldAccent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          d,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.7,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.copy_rounded,
                            color: goldAccent, size: 19),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: d));
                        },
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        );

      case 'calendar':
        final now = DateTime.now();
        const weekdays = [
          'الإثنين',
          'الثلاثاء',
          'الأربعاء',
          'الخميس',
          'الجمعة',
          'السبت',
          'الأحد',
        ];
        final dayName = weekdays[(now.weekday - 1) % 7];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: goldAccent.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text(
                'اليوم: $dayName',
                style: TextStyle(
                  color: goldAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'التاريخ الميلادي: ${now.day}/${now.month}/${now.year}',
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 8),
              const Text(
                'تذكير: صيام الإثنين والخميس والأيام البيض (13، 14، 15) من كل شهر هجري.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  height: 1.6,
                ),
              ),
            ],
          ),
        );

      case 'shahada':
        const shahadaText =
            'أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ';
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: goldAccent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                shahadaText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: goldAccent,
                  fontSize: 19,
                  height: 1.9,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: shahadaText));
                },
                icon: Icon(Icons.copy_rounded, color: goldAccent, size: 18),
                label: Text(
                  'نسخ الشهادتين',
                  style: TextStyle(color: goldAccent),
                ),
              ),
            ],
          ),
        );

      case 'tracker':
        return Column(
          children: _trackerItems.map((item) {
            final checked = _completed.contains(item);
            return CheckboxListTile(
              value: checked,
              activeColor: goldAccent,
              checkColor: const Color(0xFF153226),
              contentPadding: EdgeInsets.zero,
              title: Text(
                item,
                style: TextStyle(
                  color: checked ? goldAccent : Colors.white,
                  fontWeight: checked ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              onChanged: (_) => _toggleTracker(item),
            );
          }).toList(),
        );

      case 'fasting':
      default:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: goldAccent.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                value: _fastingToday,
                activeThumbColor: goldAccent,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'تسجيل صيام اليوم',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  '«مَنْ صَامَ يَوْمًا فِي سَبِيلِ اللَّهِ بَعَّدَ اللَّهُ وَجْهَهُ عَنِ النَّارِ سَبْعِينَ خَرِيفًا»',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                onChanged: _toggleFasting,
              ),
            ],
          ),
        );
    }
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
      '﴿$_verseText﴾\n— سورة $_surahName · الآية ${_ref.verse}\nتطبيق سكينة';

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

  Future<void> _shareVerse() async {
    await Clipboard.setData(ClipboardData(text: _formattedText));
    if (!mounted) return;
    _showSnack('تم تجهيز نص الآية ونسخه للمشاركة');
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
        content: Text(msg, textDirection: ui.TextDirection.rtl),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color bgTop = Color(0xFF1F4737);
    const Color bgBottom = Color(0xFF132D23);
    const Color goldOuter = Color(0xFFC9A853);
    const Color goldBright = Color(0xFFE3C878);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [bgTop, bgBottom],
          ),
          border: Border.all(
            color: goldOuter.withValues(alpha: 0.68),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.26),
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
                      borderColor: goldOuter.withValues(alpha: 0.40),
                      ornamentColor: goldBright.withValues(alpha: 0.38),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              color: goldBright,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'الآية اليومية',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            _MiniNavButton(
                              icon: Icons.chevron_right_rounded,
                              tooltip: 'الآية السابقة',
                              onTap: () => _stepVerse(-1),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: goldOuter.withValues(alpha: 0.32),
                                ),
                              ),
                              child: Text(
                                '${_ref.surah}:${_ref.verse}',
                                style: const TextStyle(
                                  color: goldBright,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            _MiniNavButton(
                              icon: Icons.chevron_left_rounded,
                              tooltip: 'الآية التالية',
                              onTap: () => _stepVerse(1),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Container(
                        key: ValueKey(_verseKey),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: goldOuter.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Text(
                          '﴿$_verseText﴾',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17.5,
                            height: 1.75,
                            fontWeight: FontWeight.w600,
                            color: goldBright,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'سورة $_surahName · الآية ${_ref.verse}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      color: goldOuter.withValues(alpha: 0.22),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _VerseActionChip(
                          label: 'نسخ',
                          icon: Icons.copy_rounded,
                          active: false,
                          onTap: _copyVerse,
                        ),
                        _VerseActionChip(
                          label: 'مشاركة',
                          icon: Icons.share_rounded,
                          active: false,
                          onTap: _shareVerse,
                        ),
                        _VerseActionChip(
                          label: _isSaved ? 'محفوظة' : 'حفظ',
                          icon: _isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          active: _isSaved,
                          onTap: _toggleSave,
                        ),
                      ],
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

class _MiniNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MiniNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color goldBright = Color(0xFFE3C878);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: goldBright.withValues(alpha: 0.30)),
          ),
          child: Icon(icon, size: 15, color: goldBright),
        ),
      ),
    );
  }
}

class _VerseActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _VerseActionChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color goldBright = Color(0xFFE3C878);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? goldBright.withValues(alpha: 0.22)
              : Colors.black.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active
                ? goldBright
                : goldBright.withValues(alpha: 0.32),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: goldBright,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? goldBright : Colors.white.withValues(alpha: 0.9),
                fontSize: 12,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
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
      Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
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

    const double inset = 12;
    final corners = [
      Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ];

    for (final c in corners) {
      canvas.drawCircle(c, 2.5, dotPaint);
      canvas.drawCircle(
        Offset(c.dx + (c.dx < size.width / 2 ? 7 : -7), c.dy),
        1.4,
        dotPaint,
      );
      canvas.drawCircle(
        Offset(c.dx, c.dy + (c.dy < size.height / 2 ? 7 : -7)),
        1.4,
        dotPaint,
      );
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
      ..strokeWidth = 1.2;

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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
