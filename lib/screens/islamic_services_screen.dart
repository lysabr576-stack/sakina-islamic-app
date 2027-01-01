import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' as m;
import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ServicePalette {
  static const Color bgTop = Color(0xFF143125);
  static const Color bgBottom = Color(0xFF0C1E17);
  static const Color tileBg = Color(0xFF285543);
  static const Color tileDark = Color(0xFF132D22);
  static const Color gold = Color(0xFFD2A748);
  static const Color goldBright = Color(0xFFE3C878);
  static const Color goldMuted = Color(0xFF8D7A42);
}

class _PatternBackdropPainter extends CustomPainter {
  final Color lineColor;

  const _PatternBackdropPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double step = 54;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        final center = Offset(x, y);
        const double r = 18;
        for (int s = 0; s < 2; s++) {
          final path = Path();
          final offset = s * (math.pi / 4);
          for (int i = 0; i < 4; i++) {
            final angle = offset + i * (math.pi / 2);
            final pt = Offset(
              center.dx + r * math.cos(angle),
              center.dy + r * math.sin(angle),
            );
            if (i == 0) {
              path.moveTo(pt.dx, pt.dy);
            } else {
              path.lineTo(pt.dx, pt.dy);
            }
          }
          path.close();
          canvas.drawPath(path, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternBackdropPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

class _SakinaScreenShell extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  /// عند true تُعرض المحتويات فقط (بدون شاشة وعنوان) داخل شاشة أخرى.
  final bool embedded;

  const _SakinaScreenShell({
    required this.title,
    required this.child,
    this.trailing,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      return Directionality(
        textDirection: AppLang.dir,
        child: Column(
          children: [
            if (trailing != null)
              Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
            Expanded(child: child),
          ],
        ),
      );
    }
    return Directionality(
      textDirection: AppLang.dir,
      child: Scaffold(
        backgroundColor: _ServicePalette.bgBottom,
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_ServicePalette.bgTop, _ServicePalette.bgBottom],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PatternBackdropPainter(
                    lineColor: Colors.white.withValues(alpha: 0.03),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            color: _ServicePalette.goldBright,
                            size: 24,
                          ),
                          tooltip: tr('رجوع'),
                        ),
                        Text(
                          title,
                          style: const TextStyle(
                            color: _ServicePalette.goldBright,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        trailing ?? const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1. متعقب الصلوات
class PrayerTrackerScreen extends StatefulWidget {
  const PrayerTrackerScreen({super.key});

  @override
  State<PrayerTrackerScreen> createState() => _PrayerTrackerScreenState();
}

class _PrayerTrackerScreenState extends State<PrayerTrackerScreen> {
  static const List<String> _prayers = <String>[
    'صلاة الفجر',
    'صلاة الظهر',
    'صلاة العصر',
    'صلاة المغرب',
    'صلاة العشاء',
  ];

  final List<bool> _completed = List<bool>.filled(5, false);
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
        for (int i = 0; i < _prayers.length; i++) {
          _completed[i] = saved.contains(_prayers[i]);
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = <String>[
        for (int i = 0; i < _prayers.length; i++)
          if (_completed[i]) _prayers[i],
      ];
      await prefs.setStringList(_todayKey, list);
    } catch (_) {}
  }

  Future<void> _togglePrayer(int index) async {
    HapticFeedback.selectionClick();
    setState(() => _completed[index] = !_completed[index]);
    await _saveToday();
  }

  Future<void> _resetToday() async {
    HapticFeedback.lightImpact();
    setState(() {
      for (int i = 0; i < _completed.length; i++) {
        _completed[i] = false;
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_todayKey);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت إعادة ضبط صلوات اليوم',
          textDirection: AppLang.dir,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completed = _completed.where((e) => e).length;
    final progress = completed / _prayers.length;
    final dateLabel = DateFormat('yyyy/MM/dd').format(DateTime.now());

    return _SakinaScreenShell(
      title: 'متعقب الصلوات',
      trailing: IconButton(
        tooltip: tr('إعادة ضبط اليوم'),
        onPressed: _resetToday,
        icon: const Icon(
          Icons.refresh_rounded,
          color: _ServicePalette.goldBright,
          size: 23,
        ),
      ),
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: _ServicePalette.goldBright,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        const Color(0xFF1A3C2D),
                        _ServicePalette.gold.withValues(alpha: 0.34),
                        _ServicePalette.goldBright.withValues(alpha: 0.58),
                      ],
                    ),
                    border: Border.all(
                      color: _ServicePalette.goldBright.withValues(alpha: 0.65),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'إنجاز اليوم • $dateLabel',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$completed / ${_prayers.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 7,
                          width: double.infinity,
                          color: const Color(0xFF10241B)
                              .withValues(alpha: 0.85),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FractionallySizedBox(
                              widthFactor: progress.clamp(0.0, 1.0),
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      _ServicePalette.gold,
                                      _ServicePalette.goldBright,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ...List.generate(_prayers.length, (index) {
                  final done = _completed[index];
                  final Color orbColor = done
                      ? _ServicePalette.goldBright
                      : (index < 2
                          ? _ServicePalette.gold
                          : const Color(0xFF9EBC7A));

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: _ServicePalette.tileDark.withValues(alpha: 0.92),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: done
                              ? _ServicePalette.goldBright
                                  .withValues(alpha: 0.85)
                              : _ServicePalette.goldMuted
                                  .withValues(alpha: 0.45),
                          width: done ? 1.4 : 1.0,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _togglePrayer(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _prayers[index],
                                style: TextStyle(
                                  color: done
                                      ? _ServicePalette.goldBright
                                      : Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: orbColor
                                      .withValues(alpha: done ? 0.24 : 0.12),
                                  border: Border.all(
                                    color: done
                                        ? _ServicePalette.goldBright
                                        : orbColor.withValues(alpha: 0.72),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: orbColor
                                          .withValues(alpha: done ? 0.42 : 0.20),
                                      blurRadius: done ? 10 : 6,
                                      spreadRadius: done ? 1 : 0,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: done
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 19,
                                          color: _ServicePalette.goldBright,
                                        )
                                      : Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: orbColor,
                                          ),
                                        ),
                                ),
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
    );
  }
}

/// 3. الأدعية المأثورة (يدعم assets/data/duas_100.json + قائمة احتياطية)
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

  factory _DuaItem.fromJson(Map<String, dynamic> json, int index) {
    return _DuaItem(
      id: (json['id'] ?? 'dua_${index + 1}').toString(),
      category: (json['category'] ?? 'أدعية مأثورة').toString(),
      title: (json['title'] ?? 'دعاء').toString(),
      arabicText: (json['arabic'] ?? json['arabicText'] ?? '').toString(),
      benefit: (json['note'] ?? json['benefit'] ?? '').toString(),
    );
  }
}

class _DuasScreenState extends State<DuasScreen> {
  static const String _favKey = 'sakina_favorite_duas_v1';

  static const List<_DuaItem> _fallbackDuas = <_DuaItem>[
    _DuaItem(
      id: 'dua_1',
      category: 'الصباح والمساء',
      title: 'سيد الاستغفار',
      arabicText:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      benefit:
          'من قالها موقنًا بها حين يمسي فمات من ليلته دخل الجنة، وكذلك حين يصبح.',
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
      category: 'السكينة',
      title: 'دعاء تفريج الكرب والهم',
      arabicText:
          'اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ، أَسْأَلُكَ بِكُلِّ اسْمٍ هُوَ لَكَ سَمَّيْتَ بِهِ نَفْسَكَ، أَوْ عَلَّمْتَهُ أَحَدًا مِنْ خَلْقِكَ، أَوْ أَنْزَلْتَهُ فِي كِتَابِكَ، أَوِ اسْتَأْثَرْتَ بِهِ فِي عِلْمِ الْغَيْبِ عِنْدَكَ، أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجَلَاءَ حُزْنِي، وَذَهَابَ هَمِّي.',
      benefit: 'أذهب الله همه وغمه وأبدله مكانه فرجًا.',
    ),
    _DuaItem(
      id: 'dua_4',
      category: 'السكينة',
      title: 'دعاء طلب السكينة والطمأنينة',
      arabicText:
          'رَبَّنَا آتِنَا مِنْ لَدُنْكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا.',
      benefit: 'دعاء قرآني جامع للرحمة والهداية وحسن التدبير.',
    ),
    _DuaItem(
      id: 'dua_5',
      category: 'السفر والمنزل',
      title: 'دعاء السفر',
      arabicText:
          'اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى، اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرِنَا هَذَا، وَاطْوِ عَنَّا بُعْدَهُ، اللَّهُمَّ أَنْتَ الصَّاحِبُ فِي السَّفَرِ، وَالْخَلِيفَةُ فِي الْأَهْلِ.',
      benefit: 'يُقال عند ركوب الدابة أو وسيلة السفر وتهيؤها.',
    ),
    _DuaItem(
      id: 'dua_6',
      category: 'الرزق',
      title: 'دعاء الغنى بالحلال',
      arabicText:
          'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ، وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ.',
      benefit: 'رواه الترمذي وحسّنه. دعاء سداد الدَّين وطلب الغنى.',
    ),
    _DuaItem(
      id: 'dua_7',
      category: 'الرزق',
      title: 'دعاء الفجر: علم ورزق وعمل',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
      benefit: 'رواه ابن ماجه. كان النبي ﷺ يقوله إذا صلّى الفجر.',
    ),
    _DuaItem(
      id: 'dua_8',
      category: 'الرزق',
      title: 'دعاء موسى عليه السلام',
      arabicText:
          'رَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ.',
      benefit: 'سورة القصص: ٢٤. دعاء من الله بالخير والرزق.',
    ),
    _DuaItem(
      id: 'dua_9',
      category: 'الرزق',
      title: 'دعاء عيسى عليه السلام',
      arabicText:
          'اللَّهُمَّ رَبَّنَا أَنْزِلْ عَلَيْنَا مَائِدَةً مِنَ السَّمَاءِ تَكُونُ لَنَا عِيدًا لِأَوَّلِنَا وَآخِرِنَا وَآيَةً مِنْكَ وَارْزُقْنَا وَأَنْتَ خَيْرُ الرَّازِقِينَ.',
      benefit: 'سورة المائدة: ١١٤.',
    ),
    _DuaItem(
      id: 'dua_10',
      category: 'الرزق',
      title: 'دعاء الهدى والتقى والغنى',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.',
      benefit: 'رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_11',
      category: 'الدَّين والهمّ',
      title: 'دعاء الاستعاذة من الهم والدَّين',
      arabicText:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
      benefit: 'رواه البخاري.',
    ),
    _DuaItem(
      id: 'dua_12',
      category: 'الدَّين والهمّ',
      title: 'دعاء الكرب',
      arabicText:
          'لَا إِلَهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ، لَا إِلَهَ إِلَّا اللَّهُ رَبُّ الْعَرْشِ الْعَظِيمِ، لَا إِلَهَ إِلَّا اللَّهُ رَبُّ السَّمَاوَاتِ وَرَبُّ الْأَرْضِ وَرَبُّ الْعَرْشِ الْكَرِيمِ.',
      benefit: 'متفق عليه. كان النبي ﷺ يقوله عند الكرب.',
    ),
    _DuaItem(
      id: 'dua_13',
      category: 'الدَّين والهمّ',
      title: 'دعاء ذي النون',
      arabicText:
          'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ.',
      benefit: 'سورة الأنبياء: ٨٧. أخبر النبي ﷺ أنه لم يدعُ بها مسلم في شيء قط إلا استجاب الله له، رواه الترمذي.',
    ),
    _DuaItem(
      id: 'dua_14',
      category: 'الدَّين والهمّ',
      title: 'دعاء الاستسلام لله في الشدة',
      arabicText:
          'اللَّهُمَّ رَحْمَتَكَ أَرْجُو فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ، لَا إِلَهَ إِلَّا أَنْتَ.',
      benefit: 'رواه أبو داود.',
    ),
    _DuaItem(
      id: 'dua_15',
      category: 'الدَّين والهمّ',
      title: 'حسبنا الله ونعم الوكيل',
      arabicText:
          'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ.',
      benefit: 'سورة آل عمران: ١٧٣. قالها إبراهيم عليه السلام حين أُلقي في النار، رواه البخاري.',
    ),
    _DuaItem(
      id: 'dua_16',
      category: 'المطر والرياح',
      title: 'عند نزول المطر',
      arabicText:
          'اللَّهُمَّ صَيِّبًا نَافِعًا.',
      benefit: 'رواه البخاري.',
    ),
    _DuaItem(
      id: 'dua_17',
      category: 'المطر والرياح',
      title: 'بعد نزول المطر',
      arabicText:
          'مُطِرْنَا بِفَضْلِ اللَّهِ وَرَحْمَتِهِ.',
      benefit: 'متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_18',
      category: 'المطر والرياح',
      title: 'دعاء الاستسقاء',
      arabicText:
          'اللَّهُمَّ اسْقِنَا غَيْثًا مُغِيثًا مَرِيئًا مَرِيعًا نَافِعًا غَيْرَ ضَارٍّ، عَاجِلًا غَيْرَ آجِلٍ.',
      benefit: 'رواه أبو داود.',
    ),
    _DuaItem(
      id: 'dua_19',
      category: 'المطر والرياح',
      title: 'طلب الغيث',
      arabicText:
          'اللَّهُمَّ أَغِثْنَا، اللَّهُمَّ أَغِثْنَا، اللَّهُمَّ أَغِثْنَا.',
      benefit: 'متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_20',
      category: 'المطر والرياح',
      title: 'عند اشتداد المطر',
      arabicText:
          'اللَّهُمَّ حَوَالَيْنَا وَلَا عَلَيْنَا، اللَّهُمَّ عَلَى الْآكَامِ وَالظِّرَابِ، وَبُطُونِ الْأَوْدِيَةِ، وَمَنَابِتِ الشَّجَرِ.',
      benefit: 'متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_21',
      category: 'المطر والرياح',
      title: 'عند سماع الرعد',
      arabicText:
          'سُبْحَانَ الَّذِي يُسَبِّحُ الرَّعْدُ بِحَمْدِهِ وَالْمَلَائِكَةُ مِنْ خِيفَتِهِ.',
      benefit: 'رواه مالك في الموطأ عن عبد الله بن الزبير رضي الله عنهما موقوفاً عليه.',
    ),
    _DuaItem(
      id: 'dua_22',
      category: 'المطر والرياح',
      title: 'عند هبوب الريح',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَهَا، وَخَيْرَ مَا فِيهَا، وَخَيْرَ مَا أُرْسِلَتْ بِهِ، وَأَعُوذُ بِكَ مِنْ شَرِّهَا، وَشَرِّ مَا فِيهَا، وَشَرِّ مَا أُرْسِلَتْ بِهِ.',
      benefit: 'رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_23',
      category: 'الوالدان والذرية',
      title: 'الدعاء للوالدين',
      arabicText:
          'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا.',
      benefit: 'سورة الإسراء: ٢٤.',
    ),
    _DuaItem(
      id: 'dua_24',
      category: 'الوالدان والذرية',
      title: 'المغفرة للوالدين والمؤمنين',
      arabicText:
          'رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ.',
      benefit: 'سورة إبراهيم: ٤١.',
    ),
    _DuaItem(
      id: 'dua_25',
      category: 'الوالدان والذرية',
      title: 'صلاح الذرية والأزواج',
      arabicText:
          'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا.',
      benefit: 'سورة الفرقان: ٧٤.',
    ),
    _DuaItem(
      id: 'dua_26',
      category: 'الوالدان والذرية',
      title: 'دعاء شكر النعمة وصلاح الذرية',
      arabicText:
          'رَبِّ أَوْزِعْنِي أَنْ أَشْكُرَ نِعْمَتَكَ الَّتِي أَنْعَمْتَ عَلَيَّ وَعَلَى وَالِدَيَّ وَأَنْ أَعْمَلَ صَالِحًا تَرْضَاهُ وَأَصْلِحْ لِي فِي ذُرِّيَّتِي إِنِّي تُبْتُ إِلَيْكَ وَإِنِّي مِنَ الْمُسْلِمِينَ.',
      benefit: 'سورة الأحقاف: ١٥.',
    ),
    _DuaItem(
      id: 'dua_27',
      category: 'الوالدان والذرية',
      title: 'طلب الذرية الصالحة',
      arabicText:
          'رَبِّ هَبْ لِي مِنَ الصَّالِحِينَ.',
      benefit: 'سورة الصافات: ١٠٠.',
    ),
    _DuaItem(
      id: 'dua_28',
      category: 'الوالدان والذرية',
      title: 'دعاء للمتزوج',
      arabicText:
          'بَارَكَ اللَّهُ لَكَ، وَبَارَكَ عَلَيْكَ، وَجَمَعَ بَيْنَكُمَا فِي خَيْرٍ.',
      benefit: 'رواه أبو داود والترمذي.',
    ),
    _DuaItem(
      id: 'dua_29',
      category: 'الشفاء والمرض',
      title: 'رقية المريض',
      arabicText:
          'أَذْهِبِ الْبَأْسَ رَبَّ النَّاسِ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا.',
      benefit: 'متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_30',
      category: 'الشفاء والمرض',
      title: 'عند زيارة المريض',
      arabicText:
          'أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ أَنْ يَشْفِيَكَ.',
      benefit: 'تُقال سبع مرات. رواه أبو داود والترمذي.',
    ),
    _DuaItem(
      id: 'dua_31',
      category: 'الشفاء والمرض',
      title: 'عند الشعور بالألم',
      arabicText:
          'بِسْمِ اللَّهِ (ثلاثاً)، أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (سبع مرات).',
      benefit: 'يوضع اليد على موضع الألم. رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_32',
      category: 'الشفاء والمرض',
      title: 'دعاء أيوب عليه السلام',
      arabicText:
          'أَنِّي مَسَّنِيَ الضُّرُّ وَأَنْتَ أَرْحَمُ الرَّاحِمِينَ.',
      benefit: 'سورة الأنبياء: ٨٣.',
    ),
    _DuaItem(
      id: 'dua_33',
      category: 'الثبات والهداية',
      title: 'تثبيت القلب',
      arabicText:
          'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ.',
      benefit: 'رواه الترمذي.',
    ),
    _DuaItem(
      id: 'dua_34',
      category: 'الثبات والهداية',
      title: 'تصريف القلوب على الطاعة',
      arabicText:
          'اللَّهُمَّ مُصَرِّفَ الْقُلُوبِ صَرِّفْ قُلُوبَنَا عَلَى طَاعَتِكَ.',
      benefit: 'رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_35',
      category: 'الثبات والهداية',
      title: 'عدم زيغ القلوب',
      arabicText:
          'رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً إِنَّكَ أَنْتَ الْوَهَّابُ.',
      benefit: 'سورة آل عمران: ٨.',
    ),
    _DuaItem(
      id: 'dua_36',
      category: 'الثبات والهداية',
      title: 'إصلاح الدين والدنيا والآخرة',
      arabicText:
          'اللَّهُمَّ أَصْلِحْ لِي دِينِي الَّذِي هُوَ عِصْمَةُ أَمْرِي، وَأَصْلِحْ لِي دُنْيَايَ الَّتِي فِيهَا مَعَاشِي، وَأَصْلِحْ لِي آخِرَتِي الَّتِي فِيهَا مَعَادِي، وَاجْعَلِ الْحَيَاةَ زِيَادَةً لِي فِي كُلِّ خَيْرٍ، وَاجْعَلِ الْمَوْتَ رَاحَةً لِي مِنْ كُلِّ شَرٍّ.',
      benefit: 'رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_37',
      category: 'الثبات والهداية',
      title: 'دعاء الحسنة في الدنيا والآخرة',
      arabicText:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
      benefit: 'سورة البقرة: ٢٠١. وكان أكثر دعاء النبي ﷺ، متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_38',
      category: 'الثبات والهداية',
      title: 'الصبر والثبات',
      arabicText:
          'رَبَّنَا أَفْرِغْ عَلَيْنَا صَبْرًا وَثَبِّتْ أَقْدَامَنَا.',
      benefit: 'سورة البقرة: ٢٥٠.',
    ),
    _DuaItem(
      id: 'dua_39',
      category: 'المغفرة والتوبة',
      title: 'دعاء آدم عليه السلام',
      arabicText:
          'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ.',
      benefit: 'سورة الأعراف: ٢٣.',
    ),
    _DuaItem(
      id: 'dua_40',
      category: 'المغفرة والتوبة',
      title: 'دعاء ليلة القدر',
      arabicText:
          'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي.',
      benefit: 'رواه الترمذي. علّمه النبي ﷺ عائشة رضي الله عنها لليلة القدر.',
    ),
    _DuaItem(
      id: 'dua_41',
      category: 'المغفرة والتوبة',
      title: 'الاستغفار في المجلس',
      arabicText:
          'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ.',
      benefit: 'رواه أبو داود والترمذي.',
    ),
    _DuaItem(
      id: 'dua_42',
      category: 'المغفرة والتوبة',
      title: 'دعاء موسى عليه السلام',
      arabicText:
          'رَبِّ إِنِّي ظَلَمْتُ نَفْسِي فَاغْفِرْ لِي.',
      benefit: 'سورة القصص: ١٦.',
    ),
    _DuaItem(
      id: 'dua_43',
      category: 'العلم والفهم',
      title: 'طلب زيادة العلم',
      arabicText:
          'رَبِّ زِدْنِي عِلْمًا.',
      benefit: 'سورة طه: ١١٤.',
    ),
    _DuaItem(
      id: 'dua_44',
      category: 'العلم والفهم',
      title: 'دعاء الفهم وتيسير الأمر',
      arabicText:
          'رَبِّ اشْرَحْ لِي صَدْرِي، وَيَسِّرْ لِي أَمْرِي، وَاحْلُلْ عُقْدَةً مِنْ لِسَانِي، يَفْقَهُوا قَوْلِي.',
      benefit: 'سورة طه: ٢٥-٢٨.',
    ),
    _DuaItem(
      id: 'dua_45',
      category: 'الحفظ والتحصين',
      title: 'عند نزول منزل أو مكان',
      arabicText:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      benefit: 'رواه مسلم. من قالها حين ينزل منزلاً لم يضره شيء حتى يرتحل.',
    ),
    _DuaItem(
      id: 'dua_46',
      category: 'الحفظ والتحصين',
      title: 'عند الغضب',
      arabicText:
          'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ.',
      benefit: 'متفق عليه.',
    ),
    _DuaItem(
      id: 'dua_47',
      category: 'الحفظ والتحصين',
      title: 'الاستعاذة من وساوس الشياطين',
      arabicText:
          'رَبِّ أَعُوذُ بِكَ مِنْ هَمَزَاتِ الشَّيَاطِينِ، وَأَعُوذُ بِكَ رَبِّ أَنْ يَحْضُرُونِ.',
      benefit: 'سورة المؤمنون: ٩٧-٩٨.',
    ),
    _DuaItem(
      id: 'dua_48',
      category: 'الحفظ والتحصين',
      title: 'عند رؤية الهلال',
      arabicText:
          'اللَّهُمَّ أَهِلَّهُ عَلَيْنَا بِالْأَمْنِ وَالْإِيمَانِ، وَالسَّلَامَةِ وَالْإِسْلَامِ، رَبِّي وَرَبُّكَ اللَّهُ.',
      benefit: 'رواه الترمذي وحسّنه.',
    ),
    _DuaItem(
      id: 'dua_49',
      category: 'السفر',
      title: 'دعاء ركوب السيارة أو الدابة',
      arabicText:
          'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ.',
      benefit: 'سورة الزخرف: ١٣-١٤. رواه مسلم وأبو داود.',
    ),
    _DuaItem(
      id: 'dua_50',
      category: 'السفر',
      title: 'وداع المسافر',
      arabicText:
          'أَسْتَوْدِعُ اللَّهَ دِينَكَ وَأَمَانَتَكَ وَخَوَاتِيمَ عَمَلِكَ.',
      benefit: 'رواه أبو داود والترمذي.',
    ),
    _DuaItem(
      id: 'dua_51',
      category: 'أحوال الحياة',
      title: 'عند المصيبة',
      arabicText:
          'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ، اللَّهُمَّ أْجُرْنِي فِي مُصِيبَتِي وَأَخْلِفْ لِي خَيْرًا مِنْهَا.',
      benefit: 'رواه مسلم.',
    ),
    _DuaItem(
      id: 'dua_52',
      category: 'أحوال الحياة',
      title: 'عند رؤية ما يسرّ',
      arabicText:
          'الْحَمْدُ لِلَّهِ الَّذِي بِنِعْمَتِهِ تَتِمُّ الصَّالِحَاتُ.',
      benefit: 'رواه ابن ماجه. وكان النبي ﷺ يقولها إذا رأى ما يسره.',
    ),
    _DuaItem(
      id: 'dua_53',
      category: 'أحوال الحياة',
      title: 'الدعاء للميت',
      arabicText:
          'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ وَعَافِهِ وَاعْفُ عَنْهُ.',
      benefit: 'رواه مسلم في دعاء صلاة الجنازة.',
    ),
  ];

  List<_DuaItem> _duas = List<_DuaItem>.from(_fallbackDuas);
  String _selectedCategory = 'الكل';
  Set<String> _favorites = <String>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_favKey) ?? const <String>[];
      _favorites = list.toSet();
    } catch (_) {}

    try {
      final raw = await rootBundle.loadString('assets/data/duas_100.json');
      final decoded = jsonDecode(raw);
      final rawList = decoded is List
          ? decoded
          : (decoded is Map<String, dynamic> && decoded['duas'] is List
              ? decoded['duas'] as List<dynamic>
              : <dynamic>[]);
      final parsed = <_DuaItem>[];
      for (int i = 0; i < rawList.length; i++) {
        final item = rawList[i];
        if (item is Map<String, dynamic>) {
          final dua = _DuaItem.fromJson(item, i);
          if (dua.arabicText.trim().isNotEmpty) {
            parsed.add(dua);
          }
        }
      }
      if (parsed.isNotEmpty && mounted) {
        _duas = parsed;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  List<String> get _categories {
    final cats = <String>{};
    for (final d in _duas) {
      if (d.category.trim().isNotEmpty) {
        cats.add(d.category.trim());
      }
    }
    return <String>['الكل', 'المفضلة', ...cats];
  }

  Future<void> _toggleFavorite(String id) async {
    HapticFeedback.selectionClick();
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
    HapticFeedback.selectionClick();
    final formatted = dua.benefit.trim().isEmpty
        ? '${dua.title}\n\n${dua.arabicText}\n\n— تطبيق سكينة'
        : '${dua.title}\n\n${dua.arabicText}\n\n${dua.benefit}\n— تطبيق سكينة';
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    _showMessage(isShare ? 'تم نسخ الدعاء وتجهيزه للمشاركة' : 'تم نسخ الدعاء');
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textDirection: AppLang.dir),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categories;
    final filtered = _duas.where((item) {
      if (_selectedCategory == 'الكل') return true;
      if (_selectedCategory == 'المفضلة') return _favorites.contains(item.id);
      return item.category == _selectedCategory;
    }).toList();

    return _SakinaScreenShell(
      title: 'الأدعية المأثورة',
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: _ServicePalette.goldBright,
              ),
            )
          : Column(
              children: [
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final selected = cat == _selectedCategory;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = cat);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: selected
                                ? const LinearGradient(
                                    colors: [
                                      _ServicePalette.gold,
                                      _ServicePalette.goldBright,
                                    ],
                                  )
                                : null,
                            color: selected
                                ? null
                                : _ServicePalette.tileDark
                                    .withValues(alpha: 0.92),
                            border: Border.all(
                              color: selected
                                  ? _ServicePalette.goldBright
                                  : _ServicePalette.goldMuted
                                      .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (selected) ...[
                                const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Color(0xFF12261C),
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                cat,
                                style: TextStyle(
                                  color: selected
                                      ? const Color(0xFF12261C)
                                      : _ServicePalette.goldBright,
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد أدعية في هذا القسم حاليًا',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final dua = filtered[index];
                            final isFav = _favorites.contains(dua.id);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: _ServicePalette.tileDark
                                    .withValues(alpha: 0.94),
                                border: Border.all(
                                  color: _ServicePalette.goldMuted
                                      .withValues(alpha: 0.55),
                                  width: 1.1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          dua.title,
                                          style: const TextStyle(
                                            color: _ServicePalette.goldBright,
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          color: const Color(0xFF1D4131),
                                          border: Border.all(
                                            color: _ServicePalette.goldMuted
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          dua.category,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    dua.arabicText,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      height: 1.75,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (duaMeaningOf(dua.id) != null) ...[
                                    const SizedBox(height: 8),
                                    Directionality(
                                      textDirection: ui.TextDirection.ltr,
                                      child: m.Text(
                                        duaMeaningOf(dua.id)!,
                                        style: const TextStyle(
                                          color: _ServicePalette.goldBright,
                                          fontSize: 13.5,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (dua.benefit.trim().isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      dua.benefit,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12.5,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Divider(
                                    color: _ServicePalette.goldMuted
                                        .withValues(alpha: 0.28),
                                    height: 1,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _copyDua(dua),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              _ServicePalette.goldBright,
                                        ),
                                        icon: const Icon(
                                          Icons.copy_rounded,
                                          size: 17,
                                        ),
                                        label: const Text(
                                          'نسخ',
                                          style: TextStyle(fontSize: 13),
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: () =>
                                            _copyDua(dua, isShare: true),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              _ServicePalette.goldBright,
                                        ),
                                        icon: const Icon(
                                          Icons.share_rounded,
                                          size: 17,
                                        ),
                                        label: const Text(
                                          'مشاركة',
                                          style: TextStyle(fontSize: 13),
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: () => _toggleFavorite(dua.id),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              _ServicePalette.goldBright,
                                        ),
                                        icon: Icon(
                                          isFav
                                              ? Icons.bookmark_rounded
                                              : Icons.bookmark_border_rounded,
                                          size: 18,
                                        ),
                                        label: Text(
                                          isFav ? 'محفوظ' : 'حفظ',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isFav
                                                ? FontWeight.bold
                                                : FontWeight.normal,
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
    );
  }
}
/// 4. الشهادة
class _ShahadaSlide {
  final String title;
  final String text;
  final String meaningTitle;
  final List<String> meaningPoints;

  const _ShahadaSlide({
    required this.title,
    required this.text,
    required this.meaningTitle,
    required this.meaningPoints,
  });
}

class ShahadaScreen extends StatefulWidget {
  const ShahadaScreen({super.key});

  @override
  State<ShahadaScreen> createState() => _ShahadaScreenState();
}

class _ShahadaScreenState extends State<ShahadaScreen> {
  static const List<String> _styles = <String>[
    'نسخ',
    'رقعة',
    'كوفي',
    'نستعليق',
    'كتابة',
  ];

  static const List<_ShahadaSlide> _slides = <_ShahadaSlide>[
    _ShahadaSlide(
      title: 'شهادة التوحيد والرسالة',
      text:
          'أَشْهَدُ أَن لَّا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ،\nوَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ.',
      meaningTitle: 'معناها وفضلها',
      meaningPoints: [
        'شهادة أن لا إله إلا الله: إقرار بالوحدانية المطلقة لله تعالى في ربوبيته وألوهيته وأسمائه وصفاته، فلا معبود بحق سواه.',
        'شهادة أن محمّدًا رسول الله: تصديقه فيما أخبر، وطاعته فيما أمر، واجتناب ما نهى عنه وزجر، وأن يُعبد الله بما شرع.',
      ],
    ),
    _ShahadaSlide(
      title: 'صيغة الشهادة المختصرة',
      text: 'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ\nوَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ.',
      meaningTitle: 'معناها وفضلها',
      meaningPoints: [
        'هي مفتاح الدخول في الإسلام وأعظم أركانه وأساس قبول الأعمال الصالحة.',
        'من قالها صادقًا موقنًا بقلبه نال الأمن والهداية وفتح الله له أبواب رحمته.',
      ],
    ),
    _ShahadaSlide(
      title: 'شهادة الإخلاص والتوحيد',
      text:
          'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ.',
      meaningTitle: 'معناها وفضلها',
      meaningPoints: [
        'تجمع بين نفي الشرك وإثبات كمال الملك والحمد والقدرة لله وحده.',
        'ذكر عظيم يجدد الإيمان ويورث الطمأنينة والسكينة في القلب.',
      ],
    ),
    _ShahadaSlide(
      title: 'إقرار العبودية والاتباع',
      text: 'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا.',
      meaningTitle: 'معناها وفضلها',
      meaningPoints: [
        'رضا العبد بربه ودينه ونبيه علامة صدق الإيمان وحلاوته في القلب.',
        'تبعث على التسليم لأمر الله والتمسك بهدي النبي ﷺ في كل حال.',
      ],
    ),
  ];

  final PageController _pageController = PageController();
  int _currentSlide = 0;
  int _selectedStyleIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  TextStyle _shahadaTextStyle() {
    const gold = _ServicePalette.goldBright;
    switch (_selectedStyleIndex) {
      case 1: // الثلث الجلي
        return const TextStyle(
          fontFamily: 'ThuluthJaliHur',
          color: gold,
          fontSize: 34,
          height: 1.7,
          fontWeight: FontWeight.w700,
        );
      case 2: // الديواني
        return const TextStyle(
          fontFamily: 'DiwaniHur',
          color: gold,
          fontSize: 32,
          height: 1.9,
          fontWeight: FontWeight.w700,
        );
      case 3: // الكوفي
        return GoogleFonts.reemKufi(
          color: gold,
          fontSize: 23,
          height: 1.9,
          fontWeight: FontWeight.w600,
        );
      case 4: // النستعليق
        return GoogleFonts.notoNastaliqUrdu(
          color: gold,
          fontSize: 22,
          height: 2.3,
          fontWeight: FontWeight.w500,
        );
      case 5: // الكتابة (كاتبة)
        return GoogleFonts.katibeh(
          color: gold,
          fontSize: 32,
          height: 1.7,
        );
      case 0: // الثلث
      default:
        return const TextStyle(
          fontFamily: 'ThuluthHur',
          color: gold,
          fontSize: 36,
          height: 1.7,
        );
    }
  }

  /// يعرض اسم النمط بخطه نفسه ليُعرف شكله قبل الاختيار.
  TextStyle _chipFont(int idx, Color color, bool selected) {
    final w = selected ? FontWeight.bold : FontWeight.w500;
    switch (idx) {
      case 1:
        return TextStyle(
            fontFamily: 'ThuluthJaliHur',
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w700);
      case 2:
        return TextStyle(
            fontFamily: 'DiwaniHur',
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w700);
      case 3:
        return GoogleFonts.reemKufi(color: color, fontSize: 13.5, fontWeight: w);
      case 4:
        return GoogleFonts.notoNastaliqUrdu(color: color, fontSize: 12.5);
      case 5:
        return GoogleFonts.katibeh(color: color, fontSize: 17);
      default:
        return TextStyle(fontFamily: 'ThuluthHur', color: color, fontSize: 19);
    }
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textDirection: AppLang.dir),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyShahada(String text) async {
    await Clipboard.setData(ClipboardData(text: '$text\n— تطبيق سكينة'));
    HapticFeedback.selectionClick();
    _showMessage('تم نسخ الشهادة إلى الحافظة');
  }

  Future<void> _shareAsCard(_ShahadaSlide slide) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${slide.title} (${_styles[_selectedStyleIndex]})\n\n${slide.text}\n— تطبيق سكينة',
      ),
    );
    HapticFeedback.lightImpact();
    _showMessage('تم نسخ بطاقة "${slide.title}" للمشاركة');
  }

  @override
  Widget build(BuildContext context) {
    final currentSlideData = _slides[_currentSlide];

    return _SakinaScreenShell(
      title: 'الشهادة',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF18382A), Color(0xFF10261D)],
              ),
              border: Border.all(
                color: _ServicePalette.gold.withValues(alpha: 0.65),
                width: 1.3,
              ),
            ),
            child: Column(
              children: [
                Text(
                  currentSlideData.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ServicePalette.goldBright,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: List.generate(_styles.length, (idx) {
                    final selected = idx == _selectedStyleIndex;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedStyleIndex = idx);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [
                                    _ServicePalette.gold,
                                    _ServicePalette.goldBright,
                                  ],
                                )
                              : null,
                          color: selected ? null : const Color(0xFF142E23),
                          border: Border.all(
                            color: selected
                                ? _ServicePalette.goldBright
                                : _ServicePalette.goldMuted
                                    .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _styles[idx],
                          style: _chipFont(
                            idx,
                            selected
                                ? const Color(0xFF12261C)
                                : _ServicePalette.goldBright,
                            selected,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 165,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) =>
                        setState(() => _currentSlide = index),
                    itemBuilder: (context, index) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width - 48,
                              ),
                              child: Text(
                                _slides[index].text,
                                textAlign: TextAlign.center,
                                style: _shahadaTextStyle(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_slides.length, (index) {
                    final active = index == _currentSlide;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 10 : 7,
                      height: active ? 10 : 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? _ServicePalette.goldBright
                            : _ServicePalette.goldMuted.withValues(alpha: 0.45),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [
                          _ServicePalette.gold,
                          _ServicePalette.goldBright,
                        ],
                      ),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () => _copyShahada(currentSlideData.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: const Color(0xFF12261C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text(
                        'نسخ الشهادتين',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => _shareAsCard(currentSlideData),
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          _ServicePalette.tileDark.withValues(alpha: 0.9),
                      foregroundColor: _ServicePalette.goldBright,
                      side: BorderSide(
                        color: _ServicePalette.gold.withValues(alpha: 0.65),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text(
                      'مشاركة كبطاقة',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: _ServicePalette.tileDark.withValues(alpha: 0.92),
              border: Border.all(
                color: _ServicePalette.goldMuted.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentSlideData.meaningTitle,
                  style: const TextStyle(
                    color: _ServicePalette.goldBright,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...currentSlideData.meaningPoints.map((point) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7, left: 8),
                          child: CircleAvatar(
                            radius: 2.5,
                            backgroundColor: Colors.white70,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            point,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
/// 5. أسماء الله الحسنى (بطاقة مميزة أولى + شبكة ثنائية + بحث فوري)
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
    _AsmaItem(number: 1, name: 'الرَّحْمَنُ', meaning: 'ذو الرحمة الواسعة التي شملت كل شيء في الدنيا.'),
    _AsmaItem(number: 2, name: 'الرَّحِيمُ', meaning: 'الرحيم بعباده المؤمنين والمحسن إليهم.'),
    _AsmaItem(number: 3, name: 'الْمَلِكُ', meaning: 'المالك المتصرف في الكون كله بلا منازع.'),
    _AsmaItem(number: 4, name: 'الْقُدُّوسُ', meaning: 'المنزه عن كل نقص وعيب وما لا يليق بجلاله.'),
    _AsmaItem(number: 5, name: 'السَّلَامُ', meaning: 'السالم من كل آفة، ومانح الأمن والسكينة لعباده.'),
    _AsmaItem(number: 6, name: 'الْمُؤْمِنُ', meaning: 'المصدق لرسله والمؤمن عباده من الخوف والظلم.'),
    _AsmaItem(number: 7, name: 'الْمُهَيْمِنُ', meaning: 'الرقيب الحافظ الشهيد على كل شيء.'),
    _AsmaItem(number: 8, name: 'الْعَزِيزُ', meaning: 'الغالب القوي الذي لا يُغالب.'),
    _AsmaItem(number: 9, name: 'الْجَبَّارُ', meaning: 'الذي يجبر الكسير ويُصلح أمور خلقه بقوته وعظمته.'),
    _AsmaItem(number: 10, name: 'الْمُتَكَبِّرُ', meaning: 'المتعالي عن صفات الخلق، المتفرد بالكبرياء والعظمة.'),
    _AsmaItem(number: 11, name: 'الْخَالِقُ', meaning: 'المبدع الموجد للأشياء على غير مثال سابق.'),
    _AsmaItem(number: 12, name: 'الْبَارِئُ', meaning: 'المبرئ للخلق من التفاوت والمصوّر لهم على حكمته.'),
    _AsmaItem(number: 13, name: 'الْمُصَوِّرُ', meaning: 'الذي أنشأ خلقه على صور مختلفة بحكمة وإتقان.'),
    _AsmaItem(number: 14, name: 'الْغَفَّارُ', meaning: 'كثير المغفرة والستر لذنوب عباده.'),
    _AsmaItem(number: 15, name: 'الْقَهَّارُ', meaning: 'الذي خضعت له الرقاب وذلت لعظمته المخلوقات.'),
    _AsmaItem(number: 16, name: 'الْوَهَّابُ', meaning: 'كثير العطاء والهبات ابتداءً ومن غير عوض.'),
    _AsmaItem(number: 17, name: 'الرَّزَّاقُ', meaning: 'المتكفل بأرزاق جميع المخلوقات.'),
    _AsmaItem(number: 18, name: 'الْفَتَّاحُ', meaning: 'الذي يفتح أبواب الرحمة والرزق والحكم بالعدل.'),
    _AsmaItem(number: 19, name: 'الْعَلِيمُ', meaning: 'المحيط علمه بكل شيء ظاهر وباطن.'),
    _AsmaItem(number: 20, name: 'الْقَابِضُ', meaning: 'الذي يقبض الرزق أو الأرواح بحكمته.'),
    _AsmaItem(number: 21, name: 'الْبَاسِطُ', meaning: 'الذي يبسط الرزق والرحمة لمن يشاء بحكمته.'),
    _AsmaItem(number: 22, name: 'الْخَافِضُ', meaning: 'الذي يخفض أهل الطغيان والباطل.'),
    _AsmaItem(number: 23, name: 'الرَّافِعُ', meaning: 'الذي يرفع من يشاء من عباده بالإيمان والعمل الصالح.'),
    _AsmaItem(number: 24, name: 'الْمُعِزُّ', meaning: 'واهب العزة والمنعة لمن يشاء بطاعته.'),
    _AsmaItem(number: 25, name: 'الْمُذِلُّ', meaning: 'الذي يذل من خرج عن أمره وعدله.'),
    _AsmaItem(number: 26, name: 'السَّمِيعُ', meaning: 'الذي يسمع جميع الأصوات على اختلاف لغاتها وخفائها.'),
    _AsmaItem(number: 27, name: 'الْبَصِيرُ', meaning: 'الذي يرى كل شيء دقيق وجليل في الظلمة والنور.'),
    _AsmaItem(number: 28, name: 'الْحَكَمُ', meaning: 'الفصل بين الخلق بحكمته وعدله.'),
    _AsmaItem(number: 29, name: 'الْعَدْلُ', meaning: 'المنزه عن الجور والظلم في أفعاله وأحكامه.'),
    _AsmaItem(number: 30, name: 'اللَّطِيفُ', meaning: 'الرفيق بعباده، العالم بدقائق الأمور وخفاياها.'),
    _AsmaItem(number: 31, name: 'الْخَبِيرُ', meaning: 'العليم ببواطن الأمور وخفاياها.'),
    _AsmaItem(number: 32, name: 'الْحَلِيمُ', meaning: 'الذي لا يعاجل العصاة بالعقوبة رغم قدرته.'),
    _AsmaItem(number: 33, name: 'الْعَظِيمُ', meaning: 'الذي له العظمة المطلقة في ذاته وصفاته.'),
    _AsmaItem(number: 34, name: 'الْغَفُورُ', meaning: 'الواسع المغفرة لمن تاب وأناب.'),
    _AsmaItem(number: 35, name: 'الشَّكُورُ', meaning: 'الذي يقبل القليل من العمل ويجزي عليه بالكثير.'),
    _AsmaItem(number: 36, name: 'الْعَلِيُّ', meaning: 'الذي له العلو المطلق: علو الذات وعلو القدر وعلو القهر.'),
    _AsmaItem(number: 37, name: 'الْكَبِيرُ', meaning: 'الأكبر من كل شيء ذاتًا وقدرًا.'),
    _AsmaItem(number: 38, name: 'الْحَفِيظُ', meaning: 'الحافظ لأعمال العباد والمهيمن على خلقه.'),
    _AsmaItem(number: 39, name: 'الْمُقِيتُ', meaning: 'الموصل للأقوات ومقدرها وممسكها.'),
    _AsmaItem(number: 40, name: 'الْحَسِيبُ', meaning: 'الكافي لعباده، والمحاسب لهم على أعمالهم.'),
    _AsmaItem(number: 41, name: 'الْجَلِيلُ', meaning: 'الموصوف بصفات الجلال والعظمة.'),
    _AsmaItem(number: 42, name: 'الْكَرِيمُ', meaning: 'كثير الخير والجود والعطاء الذي لا ينفد.'),
    _AsmaItem(number: 43, name: 'الرَّقِيبُ', meaning: 'المطلع على السرائر والحافظ لكل ما يصدر عن العباد.'),
    _AsmaItem(number: 44, name: 'الْمُجِيبُ', meaning: 'الذي يجيب دعوة المضطرين والسائلين.'),
    _AsmaItem(number: 45, name: 'الْوَاسِعُ', meaning: 'الذي وسع علمه وقدرته ورحمته ورزقه كل شيء.'),
    _AsmaItem(number: 46, name: 'الْحَكِيمُ', meaning: 'الذي يضع الأمور في مواضعها بحكمة وإتقان.'),
    _AsmaItem(number: 47, name: 'الْوَدُودُ', meaning: 'المحب لأوليائه والمحبوب في قلوب عباده الصالحين.'),
    _AsmaItem(number: 48, name: 'الْمَجِيدُ', meaning: 'البالغ نهاية المجد وشرف الصفات.'),
    _AsmaItem(number: 49, name: 'الْبَاعِثُ', meaning: 'الذي يبعث الخلق يوم القيامة للحساب والجزاء.'),
    _AsmaItem(number: 50, name: 'الشَّهِيدُ', meaning: 'المطلع على كل شيء والحاضر الذي لا يغيب عنه شيء.'),
    _AsmaItem(number: 51, name: 'الْحَقُّ', meaning: 'الثابت وجوده، وقوله وفعله حق وصدق.'),
    _AsmaItem(number: 52, name: 'الْوَكِيلُ', meaning: 'المفوَّض إليه أمور عباده والكفيل بمصالحهم.'),
    _AsmaItem(number: 53, name: 'الْقَوِيُّ', meaning: 'تام القوة الذي لا يلحقه عجز ولا ضعف.'),
    _AsmaItem(number: 54, name: 'الْمَتِينُ', meaning: 'شديد القوة والثبات.'),
    _AsmaItem(number: 55, name: 'الْوَلِيُّ', meaning: 'المتولي لأمور المؤمنين بالهداية والنصرة والرعاية.'),
    _AsmaItem(number: 56, name: 'الْحَمِيدُ', meaning: 'المستحق لكل حمد وثناء على كل حال.'),
    _AsmaItem(number: 57, name: 'الْمُحْصِي', meaning: 'الذي أحصى كل شيء بعلمه وكتابه.'),
    _AsmaItem(number: 58, name: 'الْمُبْدِئُ', meaning: 'الذي بدأ خلق الأشياء وأنشأها من العدم.'),
    _AsmaItem(number: 59, name: 'الْمُعِيدُ', meaning: 'الذي يعيد الخلق بعد فنائهم يوم المعاد.'),
    _AsmaItem(number: 60, name: 'الْمُحْيِي', meaning: 'واهب الحياة ومحيي الموتى.'),
    _AsmaItem(number: 61, name: 'الْمُمِيتُ', meaning: 'مقدر الموت ومميت الأحياء بأجله.'),
    _AsmaItem(number: 62, name: 'الْحَيُّ', meaning: 'الذي له الحياة الكاملة الأزلية الأبدية التي لا يعتريها نقص.'),
    _AsmaItem(number: 63, name: 'الْقَيُّومُ', meaning: 'القائم بنفسه، المقيم لكل ما سواه.'),
    _AsmaItem(number: 64, name: 'الْوَاجِدُ', meaning: 'الغني الذي لا يفتقر ولا يعجزه شيء يريده.'),
    _AsmaItem(number: 65, name: 'الْمَاجِدُ', meaning: 'ذو المجد والكرم والرفعة.'),
    _AsmaItem(number: 66, name: 'الْوَاحِدُ', meaning: 'المتفرد في ذاته وصفاته وأفعاله، لا شريك له.'),
    _AsmaItem(number: 67, name: 'الْأَحَدُ', meaning: 'المنفرد بالوحدانية المطلقة.'),
    _AsmaItem(number: 68, name: 'الصَّمَدُ', meaning: 'المقصود في الحوائج، الكامل في سؤدده.'),
    _AsmaItem(number: 69, name: 'الْقَادِرُ', meaning: 'تام القدرة على إيجاد كل مقدور وإعدامه.'),
    _AsmaItem(number: 70, name: 'الْمُقْتَدِرُ', meaning: 'بالغ القدرة الذي لا يمتنع عليه شيء.'),
    _AsmaItem(number: 71, name: 'الْمُقَدِّمُ', meaning: 'الذي يقدم الأشياء ويضعها في مراتبها بحكمته.'),
    _AsmaItem(number: 72, name: 'الْمُؤَخِّرُ', meaning: 'الذي يؤخر ما يشاء إلى وقته المقدر بحكمته.'),
    _AsmaItem(number: 73, name: 'الْأَوَّلُ', meaning: 'الذي ليس قبله شيء.'),
    _AsmaItem(number: 74, name: 'الْآخِرُ', meaning: 'الذي ليس بعده شيء.'),
    _AsmaItem(number: 75, name: 'الظَّاهِرُ', meaning: 'العالي على كل شيء، الظاهر بآياته وبراهينه.'),
    _AsmaItem(number: 76, name: 'الْبَاطِنُ', meaning: 'المحتجب عن الأبصار، العالم ببواطن الأمور.'),
    _AsmaItem(number: 77, name: 'الْوَالِي', meaning: 'المالك المتصرف في شؤون الخلق.'),
    _AsmaItem(number: 78, name: 'الْمُتَعَالِي', meaning: 'المنزه عن صفات المخلوقات، العالي بذاته وصفاته.'),
    _AsmaItem(number: 79, name: 'الْبَرُّ', meaning: 'المحسن الكثير البر والعطف على عباده.'),
    _AsmaItem(number: 80, name: 'التَّوَّابُ', meaning: 'كثير القبول لتوبة عباده إذا تابوا ورجعوا إليه.'),
    _AsmaItem(number: 81, name: 'الْمُنْتَقِمُ', meaning: 'الذي ينتقم من الظالمين المصرين بعد إنذارهم.'),
    _AsmaItem(number: 82, name: 'الْعَفُوُّ', meaning: 'الذي يمحو الذنوب ويتجاوز عن السيئات.'),
    _AsmaItem(number: 83, name: 'الرَّءُوفُ', meaning: 'شديد الرأفة والرحمة بعباده.'),
    _AsmaItem(number: 84, name: 'مَالِكُ الْمُلْكِ', meaning: 'المتصرف في الملك كيف يشاء يؤتيه من يشاء وينزعه ممن يشاء.'),
    _AsmaItem(number: 85, name: 'ذُو الْجَلَالِ وَالْإِكْرَامِ', meaning: 'أهل العظمة والجلال، وأهل الكرم والإنعام على أوليائه.'),
    _AsmaItem(number: 86, name: 'الْمُقْسِطُ', meaning: 'العادل في حكمه وقضائه.'),
    _AsmaItem(number: 87, name: 'الْجَامِعُ', meaning: 'الذي يجمع الخلق ليوم لا ريب فيه ويجمع المتفرقات.'),
    _AsmaItem(number: 88, name: 'الْغَنِيُّ', meaning: 'المستغني بذاته عن كل ما سواه، وكل شيء مفتقر إليه.'),
    _AsmaItem(number: 89, name: 'الْمُغْنِي', meaning: 'الذي يغني من يشاء من عباده بفضله ورزقه.'),
    _AsmaItem(number: 90, name: 'الْمَانِعُ', meaning: 'الذي يمنع ما يشاء بحكمته ويدفع الضر عمن يشاء.'),
    _AsmaItem(number: 91, name: 'الضَّارُّ', meaning: 'الذي يقدر الضر على من يشاء بحكمته وعدله.'),
    _AsmaItem(number: 92, name: 'النَّافِعُ', meaning: 'الذي ييسر النفع والخير لمن يشاء بفضله.'),
    _AsmaItem(number: 93, name: 'النُّورُ', meaning: 'الهادي والمبين للحق، ومنوّر السماوات والأرض.'),
    _AsmaItem(number: 94, name: 'الْهَادِي', meaning: 'الذي يهدي من يشاء إلى الصراط المستقيم ويوفقه للرشاد.'),
    _AsmaItem(number: 95, name: 'الْبَدِيعُ', meaning: 'المبدع لخلقه على غير مثال سابق.'),
    _AsmaItem(number: 96, name: 'الْبَاقِي', meaning: 'الدائم الوجود الذي لا يقبل الفناء.'),
    _AsmaItem(number: 97, name: 'الْوَارِثُ', meaning: 'الذي يبقى بعد فناء الخلق ويرث الأرض ومن عليها.'),
    _AsmaItem(number: 98, name: 'الرَّشِيدُ', meaning: 'المرشد إلى الصواب، والحكيم في تدبيره.'),
    _AsmaItem(number: 99, name: 'الصَّبُورُ', meaning: 'الذي لا يعاجل بالعقوبة ويمهل العاصي لعلّه يتوب.'),
  ];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalize(String text) {
    return text
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .trim();
  }

  Future<void> _copyName(_AsmaItem item) async {
    await Clipboard.setData(
      ClipboardData(text: '${item.number}. ${item.name} — ${item.meaning}'),
    );
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم نسخ اسم: ${item.name}',
          textDirection: AppLang.dir,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareName(_AsmaItem item) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${item.name} (${item.number})\n${item.meaning}\n— تطبيق سكينة',
      ),
    );
    HapticFeedback.lightImpact();
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم تجهيز ${item.name} للمشاركة',
          textDirection: AppLang.dir,
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = _normalize(_query);
    final filtered = trimmed.isEmpty
        ? _names
        : _names
            .where(
              (n) =>
                  _normalize(n.name).contains(trimmed) ||
                  _normalize(n.meaning).contains(trimmed) ||
                  n.number.toString() == trimmed,
            )
            .toList();

    final bool showFeaturedFirst = trimmed.isEmpty && filtered.isNotEmpty;
    final _AsmaItem? featured = showFeaturedFirst ? filtered.first : null;
    final List<_AsmaItem> gridItems =
        showFeaturedFirst ? filtered.skip(1).toList() : filtered;

    final List<List<_AsmaItem>> rows = <List<_AsmaItem>>[];
    for (int i = 0; i < gridItems.length; i += 2) {
      rows.add(
        i + 1 < gridItems.length
            ? [gridItems[i], gridItems[i + 1]]
            : [gridItems[i]],
      );
    }

    return _SakinaScreenShell(
      title: 'أسماء الله الحسنى',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _query = val),
              style: const TextStyle(color: Colors.white, fontSize: 14.5),
              cursorColor: _ServicePalette.goldBright,
              decoration: InputDecoration(
                hintText: tr('ابحث باسم أو معنى أو رقم...'),
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 13.5,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _ServicePalette.goldBright,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _ServicePalette.goldBright,
                          size: 20,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: _ServicePalette.tileDark.withValues(alpha: 0.92),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: _ServicePalette.goldMuted.withValues(alpha: 0.55),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: _ServicePalette.goldBright,
                    width: 1.3,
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
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                    children: [
                      if (featured != null) ...[
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                              colors: [
                                const Color(0xFF173628),
                                _ServicePalette.gold.withValues(alpha: 0.36),
                                _ServicePalette.goldBright
                                    .withValues(alpha: 0.65),
                              ],
                            ),
                            border: Border.all(
                              color: _ServicePalette.goldBright
                                  .withValues(alpha: 0.75),
                              width: 1.3,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                    onTap: () => _copyName(featured),
                                    borderRadius: BorderRadius.circular(8),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.copy_rounded,
                                        color: _ServicePalette.goldBright,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      featured.name,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: _ServicePalette.goldBright,
                                        fontSize: 30,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  _AsmaBadge(number: featured.number),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      featured.meaning,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => _shareName(featured),
                                    borderRadius: BorderRadius.circular(8),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.share_rounded,
                                        color: _ServicePalette.goldBright,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      ...rows.map((pair) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _AsmaGridCard(
                                  item: pair[0],
                                  onCopy: () => _copyName(pair[0]),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: pair.length > 1
                                    ? _AsmaGridCard(
                                        item: pair[1],
                                        onCopy: () => _copyName(pair[1]),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _AsmaGridCard extends StatelessWidget {
  final _AsmaItem item;
  final VoidCallback onCopy;

  const _AsmaGridCard({required this.item, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _ServicePalette.tileDark.withValues(alpha: 0.92),
        border: Border.all(
          color: _ServicePalette.goldMuted.withValues(alpha: 0.55),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    item.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _ServicePalette.goldBright,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              _AsmaBadge(number: item.number),
            ],
          ),
          if (asmaTranslitOf(item.number) != null)
            m.Text(
              asmaTranslitOf(item.number)!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          const SizedBox(height: 10),
          Text(
            item.meaning,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.copy_rounded,
                  color: _ServicePalette.goldBright,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AsmaBadge extends StatelessWidget {
  final int number;

  const _AsmaBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          colors: [_ServicePalette.gold, _ServicePalette.goldBright],
        ),
      ),
      child: Center(
        child: Text(
          '$number',
          style: const TextStyle(
            color: Color(0xFF12261C),
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
