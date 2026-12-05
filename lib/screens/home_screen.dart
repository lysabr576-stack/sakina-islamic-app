import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class _VerseRef {
  final int surah;
  final int verse;

  const _VerseRef(this.surah, this.verse);
}

// قائمة آيات مختارة للتدبر من حزمة quran (تعمل 100% بدون إنترنت)
const List<_VerseRef> _curatedVerses = [
  _VerseRef(13, 28), // ألا بذكر الله تطمئن القلوب
  _VerseRef(94, 5), // فإن مع العسر يسرا
  _VerseRef(94, 6), // إن مع العسر يسرا
  _VerseRef(93, 5), // ولسوف يعطيك ربك فترضى
  _VerseRef(57, 4), // وهو معكم أين ما كنتم
  _VerseRef(3, 173), // حسبنا الله ونعم الوكيل
  _VerseRef(40, 60), // ادعوني أستجب لكم
  _VerseRef(12, 87), // ولا تيأسوا من روح الله
  _VerseRef(12, 100), // إن ربي لطيف لما يشاء
  _VerseRef(20, 114), // وقل رب زدني علما
  _VerseRef(2, 152), // فاذكروني أذكركم واشكروا لي
  _VerseRef(2, 186), // وإذا سألك عبادي عني فإني قريب
  _VerseRef(2, 286), // لا يكلف الله نفسا إلا وسعها
  _VerseRef(3, 139), // ولا تهنوا ولا تحزنوا وأنتم الأعلون
  _VerseRef(4, 147), // ما يفعل الله بعذابكم إن شكرتم وآمنتم
  _VerseRef(5, 3), // اليوم أكملت لكم دينكم
  _VerseRef(6, 59), // وعنده مفاتح الغيب لا يعلمها إلا هو
  _VerseRef(7, 56), // إن رحمت الله قريب من المحسنين
  _VerseRef(8, 29), // إن تتقوا الله يجعل لكم فرقانا
  _VerseRef(9, 51), // قل لن يصيبنا إلا ما كتب الله لنا
  _VerseRef(10, 62), // ألا إن أولياء الله لا خوف عليهم
  _VerseRef(11, 6), // وما من دابة في الأرض إلا على الله رزقها
  _VerseRef(14, 7), // لئن شكرتم لأزيدنكم
  _VerseRef(15, 9), // إنا نحن نزلنا الذكر وإنا له لحافظون
  _VerseRef(16, 97), // من عمل صالحا من ذكر أو أنثى وهو مؤمن فلنحيينه حياة طيبة
  _VerseRef(17, 82), // وننزل من القرآن ما هو شفاء ورحمة للمؤمنين
  _VerseRef(18, 10), // ربنا آتنا من لدنك رحمة وهيئ لنا من أمرنا رشدا
  _VerseRef(19, 96), // إن الذين آمنوا وعملوا الصالحات سيجعل لهم الرحمن ودا
  _VerseRef(21, 87), // لا إله إلا أنت سبحانك إني كنت من الظالمين
  _VerseRef(24, 35), // الله نور السماوات والأرض
];

class _PrayerItem {
  final String name;
  final String time;
  final IconData icon;
  final bool isNext;

  const _PrayerItem({
    required this.name,
    required this.time,
    required this.icon,
    this.isNext = false,
  });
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
                  'iconCode': p.icon.codePoint,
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
        final code =
            item['iconCode'] as int? ?? Icons.mosque_outlined.codePoint;
        return _PrayerItem(
          name: item['name'] ?? '',
          time: item['time'] ?? '',
          icon: IconData(code, fontFamily: 'MaterialIcons'),
          isNext: item['isNext'] ?? false,
        );
      }).toList(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _cacheKey = 'sakina_prayer_card_cache_v1';
  static const double _defaultLat = 31.2001;
  static const double _defaultLng = 29.9187;

  _PrayerBoardState? _prayerBoard;
  bool loading = true;
  final String city = 'Alexandria';

  @override
  void initState() {
    super.initState();
    _load(showFeedback: false);
  }

  Future<void> _load({required bool showFeedback}) async {
    setState(() => loading = true);

    final now = DateTime.now();
    _PrayerBoardState? resolved;

    try {
      resolved = await _fetchOnline(now);
    } catch (_) {
      try {
        resolved = _calculateOffline(now);
      } catch (_) {
        resolved = await _loadCached();
      }
    }

    if (resolved != null) {
      await _saveCached(resolved);
    }

    if (!mounted) return;
    setState(() {
      if (resolved != null) _prayerBoard = resolved;
      loading = false;
    });

    if (showFeedback && resolved != null) {
      final msg = resolved.updatedOnline
          ? 'تم تحديث مواقيت الصلاة عبر الإنترنت'
          : 'تم تحديث المواقيت محلياً بدون إنترنت';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, textDirection: ui.TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<_PrayerBoardState> _fetchOnline(DateTime now) async {
    final formattedDate = DateFormat('dd-MM-yyyy').format(now);
    final uri = Uri.parse(
      'https://api.aladhan.com/v1/timings/$formattedDate'
      '?latitude=$_defaultLat&longitude=$_defaultLng&method=5',
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 6));
    if (response.statusCode != 200) {
      throw Exception('API error');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final timings = (decoded['data'] as Map<String, dynamic>)['timings']
        as Map<String, dynamic>;

    String cleanTime(String raw) => raw.split(' ').first.substring(0, 5);

    final timesMap = <String, String>{
      'الفجر': cleanTime(timings['Fajr'] as String),
      'الشروق': cleanTime(timings['Sunrise'] as String),
      'الظهر': cleanTime(timings['Dhuhr'] as String),
      'العصر': cleanTime(timings['Asr'] as String),
      'المغرب': cleanTime(timings['Maghrib'] as String),
      'العشاء': cleanTime(timings['Isha'] as String),
    };

    final nextName = _detectNextPrayer(timesMap, now);
    final dateText = DateFormat('dd MMM yyyy', 'en').format(now);

    return _PrayerBoardState(
      city: city,
      nextPrayerName: nextName,
      dateText: dateText,
      updatedOnline: true,
      prayers: _buildItems(timesMap, nextName),
    );
  }

  _PrayerBoardState _calculateOffline(DateTime now) {
    final coordinates = adhan.Coordinates(_defaultLat, _defaultLng);
    final params = adhan.CalculationMethod.egyptian.getParameters();
    params.madhab = adhan.Madhab.shafi;

    final prayerTimes =
        adhan.PrayerTimes(coordinates, adhan.DateComponents.from(now), params);
    final formatter = DateFormat('HH:mm');

    final timesMap = <String, String>{
      'الفجر': formatter.format(prayerTimes.fajr),
      'الشروق': formatter.format(prayerTimes.sunrise),
      'الظهر': formatter.format(prayerTimes.dhuhr),
      'العصر': formatter.format(prayerTimes.asr),
      'المغرب': formatter.format(prayerTimes.maghrib),
      'العشاء': formatter.format(prayerTimes.isha),
    };

    final nextName = _mapAdhanNext(prayerTimes.nextPrayer());
    final dateText = DateFormat('dd MMM yyyy', 'en').format(now);

    return _PrayerBoardState(
      city: city,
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
        isNext: nextName == 'الفجر',
      ),
      _PrayerItem(
        name: 'الشروق',
        time: times['الشروق'] ?? '--:--',
        icon: Icons.wb_twilight_rounded,
        isNext: nextName == 'الشروق',
      ),
      _PrayerItem(
        name: 'الظهر',
        time: times['الظهر'] ?? '--:--',
        icon: Icons.wb_sunny_rounded,
        isNext: nextName == 'الظهر',
      ),
      _PrayerItem(
        name: 'العصر',
        time: times['العصر'] ?? '--:--',
        icon: Icons.sunny_snowing,
        isNext: nextName == 'العصر',
      ),
      _PrayerItem(
        name: 'المغرب',
        time: times['المغرب'] ?? '--:--',
        icon: Icons.nights_stay_outlined,
        isNext: nextName == 'المغرب',
      ),
      _PrayerItem(
        name: 'العشاء',
        time: times['العشاء'] ?? '--:--',
        icon: Icons.dark_mode_rounded,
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

  _VerseRef _todayVerseRef() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final dayOfYear = now.difference(startOfYear).inDays;
    return _curatedVerses[dayOfYear % _curatedVerses.length];
  }

  @override
  Widget build(BuildContext context) {
    final ref = _todayVerseRef();
    final verseText = quran.getVerse(ref.surah, ref.verse);
    final surahName = quran.getSurahNameArabic(ref.surah);

    final fallbackPrayers = <_PrayerItem>[
      const _PrayerItem(
        name: 'الفجر',
        time: '--:--',
        icon: Icons.mosque_outlined,
        isNext: true,
      ),
      const _PrayerItem(
        name: 'الشروق',
        time: '--:--',
        icon: Icons.wb_twilight_rounded,
      ),
      const _PrayerItem(
        name: 'الظهر',
        time: '--:--',
        icon: Icons.wb_sunny_rounded,
      ),
      const _PrayerItem(
        name: 'العصر',
        time: '--:--',
        icon: Icons.sunny_snowing,
      ),
      const _PrayerItem(
        name: 'المغرب',
        time: '--:--',
        icon: Icons.nights_stay_outlined,
      ),
      const _PrayerItem(
        name: 'العشاء',
        time: '--:--',
        icon: Icons.dark_mode_rounded,
      ),
    ];

    return ArabesqueBackground(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 26),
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
                          color: AppColors.goldLight, size: 30),
                      const SizedBox(width: 10),
                      Text(
                        'سَكِينَة',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.mosque_outlined, color: AppColors.goldLight),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'السلام عليكم ورحمة الله',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  Text(
                    'أهلًا بك في سكينة',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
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
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                if (loading && _prayerBoard == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(
                      color: AppColors.goldPrimary,
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  ),
                _PrayerTimesCard(
                  city: _prayerBoard?.city ?? city,
                  nextPrayerName: loading && _prayerBoard == null
                      ? 'جارٍ التحميل...'
                      : (_prayerBoard?.nextPrayerName ?? 'الفجر'),
                  dateText: _prayerBoard?.dateText ?? _today(),
                  prayers: _prayerBoard?.prayers ?? fallbackPrayers,
                  onRefresh: () => _load(showFeedback: true),
                ),
                const SizedBox(height: 8),
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الآية اليومية',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            '﴿$verseText﴾',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              height: 2,
                              color: AppColors.goldLight,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: Text(
                            'سورة $surahName · الآية ${ref.verse}',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ابدأ يومك بالقرب من الله',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'افتح القرآن، وأكمل أذكارك، واجعل لك وردًا ثابتًا ولو قليلًا.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ملاحظة: مواقيت الصلاة تعتمد حاليًا على اختيار مدينة الإسكندرية وطريقة الحساب المصرية. راجع التوقيت المحلي عند الحاجة.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.7,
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

class _PrayerTimesCard extends StatelessWidget {
  final String city;
  final String nextPrayerName;
  final String dateText;
  final List<_PrayerItem> prayers;
  final VoidCallback onRefresh;

  const _PrayerTimesCard({
    required this.city,
    required this.nextPrayerName,
    required this.dateText,
    required this.prayers,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    const Color cardBgTop = Color(0xFF285543);
    const Color cardBgBottom = Color(0xFF1A3D2F);
    const Color goldAccent = Color(0xFFD9BE6B);

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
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
                padding: const EdgeInsets.all(20),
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
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              nextPrayerName,
                              style: const TextStyle(
                                color: goldAccent,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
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
                                city,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'تاريخ المواقيت: $dateText',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 18),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: prayers.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 2.9,
                      ),
                      itemBuilder: (context, index) {
                        return _PrayerTile(item: prayers[index]);
                      },
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: onRefresh,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'تحديث',
                                style: TextStyle(
                                  color: goldAccent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                Icons.refresh_rounded,
                                color: goldAccent,
                                size: 20,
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

class _PrayerTile extends StatelessWidget {
  final _PrayerItem item;

  const _PrayerTile({required this.item});

  @override
  Widget build(BuildContext context) {
    const Color goldAccent = Color(0xFFD9BE6B);

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: item.isNext
                ? LinearGradient(
                    colors: [
                      goldAccent.withValues(alpha: 0.24),
                      const Color(0xFF2B5845).withValues(alpha: 0.85),
                    ],
                  )
                : null,
            color: item.isNext
                ? null
                : const Color(0xFF2A5442).withValues(alpha: 0.75),
            border: Border.all(
              color: item.isNext
                  ? goldAccent
                  : Colors.white.withValues(alpha: 0.12),
              width: item.isNext ? 1.5 : 1.0,
            ),
            boxShadow: item.isNext
                ? [
                    BoxShadow(
                      color: goldAccent.withValues(alpha: 0.22),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                color: goldAccent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${item.name} ${item.time}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: item.isNext ? goldAccent : Colors.white,
                    fontSize: 14,
                    fontWeight: item.isNext ? FontWeight.bold : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
