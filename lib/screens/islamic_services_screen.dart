import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ServicePalette {
  static const Color bgTop = Color(0xFF1F4737);
  static const Color bgBottom = Color(0xFF132D23);
  static const Color tileBg = Color(0xFF285543);
  static const Color tileDark = Color(0xFF18382B);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE3C878);
}

class PrayerTrackerScreen extends StatefulWidget {
  const PrayerTrackerScreen({super.key});

  @override
  State<PrayerTrackerScreen> createState() => _PrayerTrackerScreenState();
}

class _PrayerTrackerScreenState extends State<PrayerTrackerScreen> {
  static const List<String> _prayers = <String>[
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  final Map<String, bool> _status = <String, bool>{
    for (final p in _prayers) p: false,
  };
  bool _loading = true;

  String get _todayKey {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return 'sakina_tracker_$y-$m-$d';
  }

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  Future<void> _loadToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_todayKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        for (final p in _prayers) {
          _status[p] = saved.contains(p);
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _togglePrayer(String prayer) async {
    final next = !(_status[prayer] ?? false);
    setState(() => _status[prayer] = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _prayers.where((p) => _status[p] == true).toList();
      await prefs.setStringList(_todayKey, list);
    } catch (_) {}
  }

  Future<void> _resetToday() async {
    setState(() {
      for (final p in _prayers) {
        _status[p] = false;
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_todayKey);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final completed = _prayers.where((p) => _status[p] == true).length;
    final progress = completed / _prayers.length;
    final dateLabel = DateFormat('yyyy/MM/dd').format(DateTime.now());

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'متعقب الصلوات',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'إعادة ضبط اليوم',
              onPressed: _resetToday,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: _ServicePalette.goldBright,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: _ServicePalette.tileDark,
                        border: Border.all(
                          color: _ServicePalette.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'إنجاز اليوم · $dateLabel',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '$completed / ${_prayers.length}',
                                style: const TextStyle(
                                  color: _ServicePalette.goldBright,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                _ServicePalette.goldBright,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    ..._prayers.map((prayer) {
                      final done = _status[prayer] ?? false;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _togglePrayer(prayer),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: done
                                    ? _ServicePalette.tileBg
                                    : _ServicePalette.tileDark,
                                border: Border.all(
                                  color: done
                                      ? _ServicePalette.goldBright
                                      : Colors.white12,
                                  width: done ? 1.4 : 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'صلاة $prayer',
                                    style: TextStyle(
                                      color: done
                                          ? _ServicePalette.goldBright
                                          : Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(
                                    done
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: done
                                        ? _ServicePalette.goldBright
                                        : Colors.white54,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
        ),
      ),
    );
  }
}

class FastingTrackerScreen extends StatefulWidget {
  const FastingTrackerScreen({super.key});

  @override
  State<FastingTrackerScreen> createState() => _FastingTrackerScreenState();
}

class _FastingTrackerScreenState extends State<FastingTrackerScreen> {
  static const String _fastedDaysKey = 'sakina_fasted_days_v1';
  List<String> _fastedDates = <String>[];
  bool _loading = true;

  String _formatDay(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  void initState() {
    super.initState();
    _loadFasted();
  }

  Future<void> _loadFasted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_fastedDaysKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _fastedDates = List<String>.from(saved);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleDate(String key) async {
    final next = List<String>.from(_fastedDates);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    setState(() => _fastedDates = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_fastedDaysKey, next);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final todayKey = _formatDay(DateTime.now());
    final isTodayFasted = _fastedDates.contains(todayKey);
    final recentDays = List<DateTime>.generate(
      14,
      (i) => DateTime.now().subtract(Duration(days: i)),
    );

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'متابع الصيام',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: _ServicePalette.goldBright,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: _ServicePalette.tileDark,
                        border: Border.all(
                          color: _ServicePalette.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'إجمالي الأيام المسجلة',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${_fastedDates.length} يوم',
                                style: const TextStyle(
                                  color: _ServicePalette.goldBright,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isTodayFasted
                                    ? _ServicePalette.goldBright
                                    : _ServicePalette.tileBg,
                                foregroundColor: isTodayFasted
                                    ? _ServicePalette.bgBottom
                                    : Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () => _toggleDate(todayKey),
                              icon: Icon(
                                isTodayFasted
                                    ? Icons.check_circle_rounded
                                    : Icons.nights_stay_rounded,
                              ),
                              label: Text(
                                isTodayFasted
                                    ? 'تم تسجيل صيام اليوم (إلغاء)'
                                    : 'تسجيل صيام اليوم',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'آخر 14 يوماً',
                      style: TextStyle(
                        color: _ServicePalette.goldBright,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...recentDays.map((day) {
                      final key = _formatDay(day);
                      final fasted = _fastedDates.contains(key);
                      final isSunnahDay = day.weekday == DateTime.monday ||
                          day.weekday == DateTime.thursday;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: fasted
                                  ? _ServicePalette.goldBright
                                  : Colors.white12,
                            ),
                          ),
                          tileColor: fasted
                              ? _ServicePalette.tileBg
                              : _ServicePalette.tileDark,
                          onTap: () => _toggleDate(key),
                          title: Text(
                            key,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: isSunnahDay
                              ? const Text(
                                  'الاثنين / الخميس',
                                  style: TextStyle(
                                    color: _ServicePalette.gold,
                                    fontSize: 12,
                                  ),
                                )
                              : null,
                          trailing: Icon(
                            fasted
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: fasted
                                ? _ServicePalette.goldBright
                                : Colors.white54,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
        ),
      ),
    );
  }
}
class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuaItem {
  final String id;
  final String category;
  final String title;
  final String arabicText;
  final String benefit;

  const _DuaItem({
    required this.id,
    required this.category,
    required this.title,
    required this.arabicText,
    required this.benefit,
  });
}

class _DuasScreenState extends State<DuasScreen> {
  static const String _favKey = 'sakina_favorite_duas_v1';

  static const List<String> _categories = <String>[
    'الكل',
    'المفضلة',
    'الصباح والمساء',
    'السكينة والهم',
    'السفر والاستخارة',
  ];

  static const List<_DuaItem> _duas = <_DuaItem>[
    _DuaItem(
      id: 'dua_1',
      category: 'الصباح والمساء',
      title: 'سيد الاستغفار',
      arabicText:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      benefit: 'من قالها موقنًا بها حين يمسي فمات من ليلته دخل الجنة، وكذلك حين يصبح.',
    ),
    _DuaItem(
      id: 'dua_2',
      category: 'الصباح والمساء',
      title: 'دعاء الكفاية والرضا',
      arabicText:
          'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.',
      benefit: 'من قالها أربع مرات أعتقه الله من النار.',
    ),
    _DuaItem(
      id: 'dua_3',
      category: 'السكينة والهم',
      title: 'دعاء تفريج الكرب والهم',
      arabicText:
          'اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ، أَسْأَلُكَ بِكُلِّ اسْمٍ هُوَ لَكَ سَمَّيْتَ بِهِ نَفْسَكَ، أَوْ عَلَّمْتَهُ أَحَدًا مِنْ خَلْقِكَ، أَوْ أَنْزَلْتَهُ فِي كِتَابِكَ، أَوِ اسْتَأْثَرْتَ بِهِ فِي عِلْمِ الْغَيْبِ عِنْدَكَ، أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجَلَاءَ حُزْنِي، وَذَهَابَ هَمِّي.',
      benefit: 'أذهب الله همه وغمه وأبدله مكانه فرجًا.',
    ),
    _DuaItem(
      id: 'dua_4',
      category: 'السكينة والهم',
      title: 'دعاء طلب السكينة والطمأنينة',
      arabicText:
          'رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا.',
      benefit: 'دعاء قرآني جامع للرحمة والهداية وحسن التدبير.',
    ),
    _DuaItem(
      id: 'dua_5',
      category: 'السفر والاستخارة',
      title: 'دعاء السفر',
      arabicText:
          'اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى، اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَذَا، وَاطْوِ عَنَّا بُعْدَهُ، اللَّهُمَّ أَنْتَ الصَّاحِبُ فِي السَّفَرِ، وَالْخَلِيفَةُ فِي الْأَهْلِ.',
      benefit: 'يُقال عند ركوب الدابة أو وسيلة السفر وتهيؤها.',
    ),
  ];

  String _selectedCategory = 'الكل';
  Set<String> _favorites = <String>{};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_favKey) ?? const <String>[];
      if (!mounted) return;
      setState(() => _favorites = list.toSet());
    } catch (_) {}
  }

  Future<void> _toggleFavorite(String id) async {
    final next = Set<String>.from(_favorites);
    final added = !next.contains(id);
    if (added) {
      next.add(id);
    } else {
      next.remove(id);
    }
    setState(() => _favorites = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favKey, next.toList());
    } catch (_) {}
    if (!mounted) return;
    _showMessage(added ? 'تمت الإضافة إلى المفضلة' : 'تمت الإزالة من المفضلة');
  }

  Future<void> _copyDua(_DuaItem dua, {bool isShare = false}) async {
    final formatted = '${dua.title}\n\n${dua.arabicText}\n\n— تطبيق سكينة';
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    _showMessage(isShare ? 'تم نسخ الدعاء وتجهيزه للمشاركة' : 'تم نسخ الدعاء');
  }

  void _showMessage(String msg) {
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
    final filtered = _duas.where((item) {
      if (_selectedCategory == 'الكل') return true;
      if (_selectedCategory == 'المفضلة') return _favorites.contains(item.id);
      return item.category == _selectedCategory;
    }).toList();

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'الأدعية المأثورة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final selected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      selectedColor: _ServicePalette.goldBright,
                      backgroundColor: _ServicePalette.tileDark,
                      labelStyle: TextStyle(
                        color: selected
                            ? _ServicePalette.bgBottom
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                      side: BorderSide(
                        color: selected
                            ? _ServicePalette.goldBright
                            : _ServicePalette.gold.withValues(alpha: 0.35),
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    );
                  },
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'لا توجد أدعية في هذا القسم حاليًا',
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final dua = filtered[index];
                          final isFav = _favorites.contains(dua.id);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: _ServicePalette.tileDark,
                              border: Border.all(
                                color: _ServicePalette.gold
                                    .withValues(alpha: 0.42),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dua.title,
                                      style: const TextStyle(
                                        color: _ServicePalette.goldBright,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _ServicePalette.tileBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        dua.category,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  dua.arabicText,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.5,
                                    height: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  dua.benefit,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Divider(
                                  height: 1,
                                  color: Colors.white12,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _copyDua(dua),
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 16,
                                        color: _ServicePalette.goldBright,
                                      ),
                                      label: const Text(
                                        'نسخ',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _copyDua(dua, isShare: true),
                                      icon: const Icon(
                                        Icons.share_rounded,
                                        size: 16,
                                        color: _ServicePalette.goldBright,
                                      ),
                                      label: const Text(
                                        'مشاركة',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _toggleFavorite(dua.id),
                                      icon: Icon(
                                        isFav
                                            ? Icons.bookmark_rounded
                                            : Icons.bookmark_border_rounded,
                                        size: 16,
                                        color: _ServicePalette.goldBright,
                                      ),
                                      label: Text(
                                        isFav ? 'محفوظ' : 'حفظ',
                                        style: TextStyle(
                                          color: isFav
                                              ? _ServicePalette.goldBright
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShahadaScreen extends StatelessWidget {
  const ShahadaScreen({super.key});

  static const String _shahadaText =
      'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ.';

  Future<void> _copyShahada(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: '$_shahadaText\n— تطبيق سكينة')
      ,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'تم نسخ الشهادتين',
          textDirection: ui.TextDirection.rtl,
        ),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'الشهادة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: _ServicePalette.tileDark,
                  border: Border.all(
                    color: _ServicePalette.goldBright.withValues(alpha: 0.65),
                    width: 1.3,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'شهادة التوحيد والرسالة',
                      style: TextStyle(
                        color: _ServicePalette.goldBright,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      _shahadaText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.85,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _ServicePalette.goldBright,
                        foregroundColor: _ServicePalette.bgBottom,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => _copyShahada(context),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text(
                        'نسخ الشهادتين',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: _ServicePalette.tileDark,
                  border: Border.all(
                    color: _ServicePalette.gold.withValues(alpha: 0.35),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'معناها وفضلها',
                      style: TextStyle(
                        color: _ServicePalette.goldBright,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• شهادة أن لا إله إلا الله: إقرار بالوحدانية المطلقة لله تعالى في ربوبيته وألوهيته وأسمائه وصفاته، فلا معبود بحق سواه.\n'
                      '• شهادة أن محمدًا رسول الله: تصديقه فيما أخبر، وطاعته فيما أمر، واجتناب ما نهى عنه وزجر، وأن يُعبد الله بما شرع.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                        height: 1.75,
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
class _AsmaItem {
  final int number;
  final String name;
  final String meaning;

  const _AsmaItem({
    required this.number,
    required this.name,
    required this.meaning,
  });
}

class AsmaAlHusnaScreen extends StatefulWidget {
  const AsmaAlHusnaScreen({super.key});

  @override
  State<AsmaAlHusnaScreen> createState() => _AsmaAlHusnaScreenState();
}

class _AsmaAlHusnaScreenState extends State<AsmaAlHusnaScreen> {
  static const List<_AsmaItem> _names = <_AsmaItem>[
    _AsmaItem(number: 1, name: 'الرحمن', meaning: 'ذو الرحمة الواسعة التي شملت كل شيء في الدنيا.'),
    _AsmaItem(number: 2, name: 'الرحيم', meaning: 'الرحيم بعباده المؤمنين والمحسن إليهم.'),
    _AsmaItem(number: 3, name: 'الملك', meaning: 'المالك المتصرف في الكون كله بلا منازع.'),
    _AsmaItem(number: 4, name: 'القدوس', meaning: 'المنزه عن كل نقص وعيب وما لا يليق بجلاله.'),
    _AsmaItem(number: 5, name: 'السلام', meaning: 'السالم من كل آفة، ومانح الأمن والسكينة لعباده.'),
    _AsmaItem(number: 6, name: 'المؤمن', meaning: 'المصدق لرسله والمؤمن عباده من الخوف والظلم.'),
    _AsmaItem(number: 7, name: 'المهيمن', meaning: 'الرقيب الحافظ الشهيد على كل شيء.'),
    _AsmaItem(number: 8, name: 'العزيز', meaning: 'الغالب القوي الذي لا يُغالب.'),
    _AsmaItem(number: 9, name: 'الجبار', meaning: 'الذي يجبر الكسير ويُصلح أمور خلقه بقوته وعظمته.'),
    _AsmaItem(number: 10, name: 'المتكبر', meaning: 'المتعالي عن صفات الخلق، المتفرد بالكبرياء والعظمة.'),
    _AsmaItem(number: 11, name: 'الخالق', meaning: 'المبدع الموجد للأشياء على غير مثال سابق.'),
    _AsmaItem(number: 12, name: 'البارئ', meaning: 'المبرئ للخلق من التفاوت والمصوّر لهم على حكمته.'),
    _AsmaItem(number: 13, name: 'المصور', meaning: 'الذي أنشأ خلقه على صور مختلفة بحكمة وإتقان.'),
    _AsmaItem(number: 14, name: 'الغفار', meaning: 'كثير المغفرة والستر لذنوب عباده.'),
    _AsmaItem(number: 15, name: 'القهار', meaning: 'الذي خضعت له الرقاب وذلت لعظمته المخلوقات.'),
    _AsmaItem(number: 16, name: 'الوهاب', meaning: 'كثير العطاء والهبات ابتداءً ومن غير عوض.'),
    _AsmaItem(number: 17, name: 'الرزاق', meaning: 'المتكفل بأرزاق جميع المخلوقات.'),
    _AsmaItem(number: 18, name: 'الفتاح', meaning: 'الذي يفتح أبواب الرحمة والرزق والحكم بالعدل.'),
    _AsmaItem(number: 19, name: 'العليم', meaning: 'المحيط علمه بكل شيء ظاهر وباطن.'),
    _AsmaItem(number: 20, name: 'القابض', meaning: 'الذي يقبض الرزق أو الأرواح بحكمته.'),
    _AsmaItem(number: 21, name: 'الباسط', meaning: 'الذي يبسط الرزق والرحمة لمن يشاء بحكمته.'),
    _AsmaItem(number: 22, name: 'الخافض', meaning: 'الذي يخفض أهل الطغيان والباطل.'),
    _AsmaItem(number: 23, name: 'الرافع', meaning: 'الذي يرفع من يشاء من عباده بالإيمان والعمل الصالح.'),
    _AsmaItem(number: 24, name: 'المعز', meaning: 'واهب العزة والمنعة لمن يشاء بطاعته.'),
    _AsmaItem(number: 25, name: 'المذل', meaning: 'الذي يذل من خرج عن أمره وعدله.'),
    _AsmaItem(number: 26, name: 'السميع', meaning: 'الذي يسمع جميع الأصوات على اختلاف لغاتها وخفائها.'),
    _AsmaItem(number: 27, name: 'البصير', meaning: 'الذي يرى كل شيء دقيق وجليل في الظلمة والنور.'),
    _AsmaItem(number: 28, name: 'الحكم', meaning: 'الفصل بين الخلق بحكمته وعدله.'),
    _AsmaItem(number: 29, name: 'العدل', meaning: 'المنزه عن الجور والظلم في أفعاله وأحكامه.'),
    _AsmaItem(number: 30, name: 'اللطيف', meaning: 'الرفيق بعباده، العالم بدقائق الأمور وخفاياها.'),
    _AsmaItem(number: 31, name: 'الخبير', meaning: 'العليم ببواطن الأمور وخفاياها.'),
    _AsmaItem(number: 32, name: 'الحليم', meaning: 'الذي لا يعاجل العصاة بالعقوبة رغم قدرته.'),
    _AsmaItem(number: 33, name: 'العظيم', meaning: 'الذي له العظمة المطلقة في ذاته وصفاته.'),
    _AsmaItem(number: 34, name: 'الغفور', meaning: 'الواسع المغفرة لمن تاب وأناب.'),
    _AsmaItem(number: 35, name: 'الشكور', meaning: 'الذي يقبل القليل من العمل ويجزي عليه بالكثير.'),
    _AsmaItem(number: 36, name: 'العلي', meaning: 'الذي له العلو المطلق: علو الذات وعلو القدر وعلو القهر.'),
    _AsmaItem(number: 37, name: 'الكبير', meaning: 'الأكبر من كل شيء ذاتًا وقدرًا.'),
    _AsmaItem(number: 38, name: 'الحفيظ', meaning: 'الحافظ لأعمال العباد والمهيمن على خلقه.'),
    _AsmaItem(number: 39, name: 'المقيت', meaning: 'الموصل للأقوات ومقدرها وممسكها.'),
    _AsmaItem(number: 40, name: 'الحسيب', meaning: 'الكافي لعباده، والمحاسب لهم على أعمالهم.'),
    _AsmaItem(number: 41, name: 'الجليل', meaning: 'الموصوف بصفات الجلال والعظمة.'),
    _AsmaItem(number: 42, name: 'الكريم', meaning: 'كثير الخير والجود والعطاء الذي لا ينفد.'),
    _AsmaItem(number: 43, name: 'الرقيب', meaning: 'المطلع على السرائر والحافظ لكل ما يصدر عن العباد.'),
    _AsmaItem(number: 44, name: 'المجيب', meaning: 'الذي يجيب دعوة المضطرين والسائلين.'),
    _AsmaItem(number: 45, name: 'الواسع', meaning: 'الذي وسع علمه وقدرته ورحمته ورزقه كل شيء.'),
    _AsmaItem(number: 46, name: 'الحكيم', meaning: 'الذي يضع الأمور في مواضعها بحكمة وإتقان.'),
    _AsmaItem(number: 47, name: 'الودود', meaning: 'المحب لأوليائه والمحبوب في قلوب عباده الصالحين.'),
    _AsmaItem(number: 48, name: 'المجيد', meaning: 'البالغ نهاية المجد وشرف الصفات.'),
    _AsmaItem(number: 49, name: 'الباعث', meaning: 'الذي يبعث الخلق يوم القيامة للحساب والجزاء.'),
    _AsmaItem(number: 50, name: 'الشهيد', meaning: 'المطلع على كل شيء والحاضر الذي لا يغيب عنه شيء.'),
    _AsmaItem(number: 51, name: 'الحق', meaning: 'الثابت وجوده، وقوله وفعله حق وصدق.'),
    _AsmaItem(number: 52, name: 'الوكيل', meaning: 'المفوَّض إليه أمور عباده والكفيل بمصالحهم.'),
    _AsmaItem(number: 53, name: 'القوي', meaning: 'تام القوة الذي لا يلحقه عجز ولا ضعف.'),
    _AsmaItem(number: 54, name: 'المتين', meaning: 'شديد القوة والثبات.'),
    _AsmaItem(number: 55, name: 'الولي', meaning: 'المتولي لأمور المؤمنين بالهداية والنصرة والرعاية.'),
    _AsmaItem(number: 56, name: 'الحميد', meaning: 'المستحق لكل حمد وثناء على كل حال.'),
    _AsmaItem(number: 57, name: 'المحصي', meaning: 'الذي أحصى كل شيء بعلمه وكتابه.'),
    _AsmaItem(number: 58, name: 'المبدئ', meaning: 'الذي بدأ خلق الأشياء وأنشأها من العدم.'),
    _AsmaItem(number: 59, name: 'المعيد', meaning: 'الذي يعيد الخلق بعد فنائهم يوم المعاد.'),
    _AsmaItem(number: 60, name: 'المحيي', meaning: 'واهب الحياة ومحيي الموتى.'),
    _AsmaItem(number: 61, name: 'المميت', meaning: 'مقدر الموت ومميت الأحياء بأجله.'),
    _AsmaItem(number: 62, name: 'الحي', meaning: 'الذي له الحياة الكاملة الأزلية الأبدية التي لا يعتريها نقص.'),
    _AsmaItem(number: 63, name: 'القيوم', meaning: 'القائم بنفسه، المقيم لكل ما سواه.'),
    _AsmaItem(number: 64, name: 'الواجد', meaning: 'الغني الذي لا يفتقر ولا يعجزه شيء يريده.'),
    _AsmaItem(number: 65, name: 'الماجد', meaning: 'ذو المجد والكرم والرفعة.'),
    _AsmaItem(number: 66, name: 'الواحد', meaning: 'المتفرد في ذاته وصفاته وأفعاله، لا شريك له.'),
    _AsmaItem(number: 67, name: 'الأحد', meaning: 'المنفرد بالوحدانية المطلقة.'),
    _AsmaItem(number: 68, name: 'الصمد', meaning: 'المقصود في الحوائج، الكامل في سؤدده.'),
    _AsmaItem(number: 69, name: 'القادر', meaning: 'تام القدرة على إيجاد كل مقدور وإعدامه.'),
    _AsmaItem(number: 70, name: 'المقتدر', meaning: 'بالغ القدرة الذي لا يمتنع عليه شيء.'),
    _AsmaItem(number: 71, name: 'المقدم', meaning: 'الذي يقدم الأشياء ويضعها في مراتبها بحكمته.'),
    _AsmaItem(number: 72, name: 'المؤخر', meaning: 'الذي يؤخر ما يشاء إلى وقته المقدر بحكمته.'),
    _AsmaItem(number: 73, name: 'الأول', meaning: 'الذي ليس قبله شيء.'),
    _AsmaItem(number: 74, name: 'الآخر', meaning: 'الذي ليس بعده شيء.'),
    _AsmaItem(number: 75, name: 'الظاهر', meaning: 'العالي على كل شيء، الظاهر بآياته وبراهينه.'),
    _AsmaItem(number: 76, name: 'الباطن', meaning: 'المحتجب عن الأبصار، العالم ببواطن الأمور.'),
    _AsmaItem(number: 77, name: 'الوالي', meaning: 'المالك المتصرف في شؤون الخلق.'),
    _AsmaItem(number: 78, name: 'المتعالي', meaning: 'المنزه عن صفات المخلوقات، العالي بذاته وصفاته.'),
    _AsmaItem(number: 79, name: 'البر', meaning: 'المحسن الكثير البر والعطف على عباده.'),
    _AsmaItem(number: 80, name: 'التواب', meaning: 'كثير القبول لتوبة عباده إذا تابوا ورجعوا إليه.'),
    _AsmaItem(number: 81, name: 'المنتقم', meaning: 'الذي ينتقم من الظالمين المصرين بعد إنذارهم.'),
    _AsmaItem(number: 82, name: 'العفو', meaning: 'الذي يمحو الذنوب ويتجاوز عن السيئات.'),
    _AsmaItem(number: 83, name: 'الرؤوف', meaning: 'شديد الرأفة والرحمة بعباده.'),
    _AsmaItem(number: 84, name: 'مالك الملك', meaning: 'المتصرف في الملك كيف يشاء يؤتيه من يشاء وينزعه ممن يشاء.'),
    _AsmaItem(number: 85, name: 'ذو الجلال والإكرام', meaning: 'أهل العظمة والجلال، وأهل الكرم والإنعام على أوليائه.'),
    _AsmaItem(number: 86, name: 'المقسط', meaning: 'العادل في حكمه وقضائه.'),
    _AsmaItem(number: 87, name: 'الجامع', meaning: 'الذي يجمع الخلق ليوم لا ريب فيه ويجمع المتفرقات.'),
    _AsmaItem(number: 88, name: 'الغني', meaning: 'المستغني بذاته عن كل ما سواه، وكل شيء مفتقر إليه.'),
    _AsmaItem(number: 89, name: 'المغني', meaning: 'الذي يغني من يشاء من عباده بفضله ورزقه.'),
    _AsmaItem(number: 90, name: 'المانع', meaning: 'الذي يمنع ما يشاء بحكمته ويدفع الضر عمن يشاء.'),
    _AsmaItem(number: 91, name: 'الضار', meaning: 'الذي يقدر الضر على من يشاء بحكمته وعدله.'),
    _AsmaItem(number: 92, name: 'النافع', meaning: 'الذي ييسر النفع والخير لمن يشاء بفضله.'),
    _AsmaItem(number: 93, name: 'النور', meaning: 'الهادي والمبين للحق، ومنوّر السماوات والأرض.'),
    _AsmaItem(number: 94, name: 'الهادي', meaning: 'الذي يهدي من يشاء إلى الصراط المستقيم ويوفقه للرشاد.'),
    _AsmaItem(number: 95, name: 'البديع', meaning: 'المبدع لخلقه على غير مثال سابق.'),
    _AsmaItem(number: 96, name: 'الباقي', meaning: 'الدائم الوجود الذي لا يقبل الفناء.'),
    _AsmaItem(number: 97, name: 'الوارث', meaning: 'الذي يبقى بعد فناء الخلق ويرث الأرض ومن عليها.'),
    _AsmaItem(number: 98, name: 'الرشيد', meaning: 'المرشد إلى الصواب، والحكيم في تدبيره.'),
    _AsmaItem(number: 99, name: 'الصبور', meaning: 'الذي لا يعاجل بالعقوبة ويمهل العاصي لعلّه يتوب.'),
  ];

  String _query = '';

  Future<void> _copyName(_AsmaItem item) async {
    await Clipboard.setData(
      ClipboardData(text: '${item.number}. ${item.name} — ${item.meaning}'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم نسخ اسم: ${item.name}',
          textDirection: ui.TextDirection.rtl,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = _query.trim();
    final filtered = trimmed.isEmpty
        ? _names
        : _names
            .where(
              (n) =>
                  n.name.contains(trimmed) ||
                  n.meaning.contains(trimmed) ||
                  n.number.toString() == trimmed,
            )
            .toList();

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'أسماء الله الحسنى',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  onChanged: (val) => setState(() => _query = val),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم أو معنى أو رقم...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _ServicePalette.goldBright,
                    ),
                    filled: true,
                    fillColor: _ServicePalette.tileDark,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: _ServicePalette.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: _ServicePalette.goldBright,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'لا توجد نتائج مطابقة للبحث',
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: _ServicePalette.tileDark,
                              border: Border.all(
                                color: _ServicePalette.gold
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: _ServicePalette.tileBg,
                                  child: Text(
                                    '${item.number}',
                                    style: const TextStyle(
                                      color: _ServicePalette.goldBright,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          color: _ServicePalette.goldBright,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.meaning,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'نسخ',
                                  onPressed: () => _copyName(item),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class IslamicCalendarScreen extends StatefulWidget {
  const IslamicCalendarScreen({super.key});

  @override
  State<IslamicCalendarScreen> createState() => _IslamicCalendarScreenState();
}

class _IslamicCalendarScreenState extends State<IslamicCalendarScreen> {
  DateTime _selectedDate = DateTime.now();

  void _stepDays(int delta) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: delta));
    });
  }

  /// تحويل تقريبي من التاريخ الميلادي إلى الهجري (خوارزمية الكويت الفلكية).
  Map<String, dynamic> _toHijri(DateTime gDate) {
    final year = gDate.year;
    final month = gDate.month;
    final day = gDate.day;

    int jd = ((1461 * (year + 4800 + (month - 14) ~/ 12)) ~/ 4) +
        ((367 * (month - 2 - 12 * ((month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((year + 4900 + (month - 14) ~/ 12) ~/ 100)) ~/ 4) +
        day -
        32075;

    final l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    final lRem = l - 10631 * n + 354;
    final j = ((10985 - lRem) ~/ 5316) * ((50 * lRem) ~/ 17719) +
        (lRem ~/ 5670) * ((43 * lRem) ~/ 15238);
    final lAdj = lRem -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final hMonth = (24 * lAdj) ~/ 709;
    final hDay = lAdj - (709 * hMonth) ~/ 24;
    final hYear = 30 * n + j - 30;

    const hijriMonths = <String>[
      'المحرم',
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

    final monthName = (hMonth >= 1 && hMonth <= 12)
        ? hijriMonths[hMonth - 1]
        : 'شهر هجري';

    return <String, dynamic>{
      'day': hDay,
      'month': hMonth,
      'monthName': monthName,
      'year': hYear,
    };
  }

  @override
  Widget build(BuildContext context) {
    final hijri = _toHijri(_selectedDate);
    final hDay = hijri['day'] as int;
    final hMonthName = hijri['monthName'] as String;
    final hYear = hijri['year'] as int;
    final gregorianText = DateFormat('EEEE، yyyy/MM/dd', 'ar').format(_selectedDate);
    final isSunnahFast = _selectedDate.weekday == DateTime.monday ||
        _selectedDate.weekday == DateTime.thursday ||
        hDay == 13 ||
        hDay == 14 ||
        hDay == 15;

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        appBar: AppBar(
          backgroundColor: _ServicePalette.bgTop,
          foregroundColor: _ServicePalette.goldBright,
          title: const Text(
            'التقويم الهجري والميلادي',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
                        TextButton(
              onPressed: () => setState(() => _selectedDate = DateTime.now()),
              child: const Text(
                'اليوم',
                style: TextStyle(
                  color: _ServicePalette.goldBright,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: _ServicePalette.tileDark,
                  border: Border.all(
                    color: _ServicePalette.goldBright.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'اليوم السابق',
                          onPressed: () => _stepDays(-1),
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            color: _ServicePalette.goldBright,
                            size: 28,
                          ),
                        ),
                        const Text(
                          'التاريخ الهجري',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                        IconButton(
                          tooltip: 'اليوم التالي',
                          onPressed: () => _stepDays(1),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            color: _ServicePalette.goldBright,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$hDay $hMonthName $hYear هـ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _ServicePalette.goldBright,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      gregorianText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: isSunnahFast
                      ? _ServicePalette.tileBg
                      : _ServicePalette.tileDark,
                  border: Border.all(
                    color: isSunnahFast
                        ? _ServicePalette.goldBright
                        : _ServicePalette.gold.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSunnahFast
                          ? Icons.nights_stay_rounded
                          : Icons.info_outline_rounded,
                      color: _ServicePalette.goldBright,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isSunnahFast
                            ? 'يوافق هذا اليوم من أيام الصيام المستحبة (الاثنين أو الخميس أو الأيام البيض 13–15).'
                            : 'يمكنك التنقل بين الأيام لمراجعة التاريخ الهجري والميلادي والأيام البيض (13، 14، 15).',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.55,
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
  
      
