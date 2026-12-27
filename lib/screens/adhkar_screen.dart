import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m;
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/app_colors.dart';
import 'package:sakina/l10n/en_adhkar.dart';
import 'package:sakina/l10n/lang.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class _AzkarCategory {
  final String id;
  final String title;
  final IconData icon;

  const _AzkarCategory({
    required this.id,
    required this.title,
    required this.icon,
  });
}

class _ZikrEntry {
  final String id;
  final String categoryId;
  final String text;
  final String sanad;
  final int target;

  const _ZikrEntry({
    required this.id,
    required this.categoryId,
    required this.text,
    required this.sanad,
    required this.target,
  });
}

class _FallbackMosqueCanvasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final bgRect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0A2419),
          AppColors.surface,
          Color(0xFF091E15),
        ],
        stops: [0.0, 0.35, 1.0],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final glowCenter = Offset(size.width * 0.5, size.height * 0.14);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF2E8B57).withValues(alpha: 0.45),
          const Color(0xFF1A3D2F).withValues(alpha: 0.15),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: glowCenter, radius: size.width * 0.65),
      );
    canvas.drawRect(bgRect, glowPaint);

    final crescentCenter = Offset(size.width * 0.5, size.height * 0.085);
    canvas.drawCircle(
      crescentCenter,
      20,
      Paint()..color = AppColors.goldLight.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      crescentCenter.translate(7, -3),
      17,
      Paint()..color = const Color(0xFF0C2B1E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrnamentalZikrFramePainter extends CustomPainter {
  final bool completed;

  const _OrnamentalZikrFramePainter({required this.completed});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Rect.fromLTWH(2, 6, size.width - 4, size.height - 8);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: completed
            ? [
                AppColors.surfaceElevated.withValues(alpha: 0.94),
                AppColors.surface.withValues(alpha: 0.92),
              ]
            : [
                AppColors.surface.withValues(alpha: 0.86),
                AppColors.surfaceElevated.withValues(alpha: 0.82),
              ],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = completed ? 2.0 : 1.5
      ..shader = const LinearGradient(
        colors: [
          AppColors.goldBorder,
          AppColors.goldLight,
          AppColors.goldPrimary,
          AppColors.goldLight,
          AppColors.goldBorder,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, borderPaint);

    final innerRect = rect.deflate(6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, const Radius.circular(15)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = AppColors.goldLight.withValues(alpha: 0.5),
    );

    final centerTop = Offset(size.width / 2, rect.top);
    canvas.save();
    canvas.translate(centerTop.dx, centerTop.dy);

    final crestPath = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi) / 4;
      final r = i.isEven ? 10.0 : 5.0;
      final x = math.cos(angle) * r;
      final y = math.sin(angle) * r;
      if (i == 0) {
        crestPath.moveTo(x, y);
      } else {
        crestPath.lineTo(x, y);
      }
    }
    crestPath.close();

    canvas.drawPath(
      crestPath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = AppColors.goldPrimary,
    );
    canvas.drawPath(
      crestPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = AppColors.goldLight,
    );
    canvas.drawCircle(
      Offset.zero,
      2.4,
      Paint()..color = AppColors.surfaceElevated,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrnamentalZikrFramePainter oldDelegate) {
    return oldDelegate.completed != completed;
  }
}

class _KeepAliveZikrCard extends StatefulWidget {
  final Widget child;

  const _KeepAliveZikrCard({required this.child});

  @override
  State<_KeepAliveZikrCard> createState() => _KeepAliveZikrCardState();
}

class _KeepAliveZikrCardState extends State<_KeepAliveZikrCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  // الاستماع للذكر: ضغطة مطوّلة على الذكر ← يظهر زر الصوت.
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  String? _soundId; // الذكر الذي ظهر له زر الصوت
  String? _speakingId; // الذكر الجاري نطقه

  Future<void> _ensureTts() async {
    if (_ttsReady) return;
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingId = null);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speakingId = null);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _speakingId = null);
    });
    await _tts.setLanguage('ar');
    await _tts.setSpeechRate(0.4);
    await _tts.setVolume(1.0);
    _ttsReady = true;
  }

  Future<void> _toggleSpeak(_ZikrEntry item) async {
    if (_speakingId == item.id) {
      await _tts.stop();
      if (mounted) setState(() => _speakingId = null);
      return;
    }
    try {
      await _ensureTts();
      await _tts.stop();
      if (mounted) setState(() => _speakingId = item.id);
      final r = await _tts.speak(item.text);
      if (r != 1 && mounted) {
        setState(() => _speakingId = null);
        _speakFailed();
      }
    } catch (_) {
      if (mounted) setState(() => _speakingId = null);
      _speakFailed();
    }
  }

  void _speakFailed() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          adhkarTr('تعذّر نطق الذكر؛ تأكد من تثبيت محرك نطق عربي في الجهاز'),
          style: _uiStyle(fontSize: 13.5, color: Colors.white),
        ),
      ),
    );
  }

  static TextStyle _dhikrStyle({
    double fontSize = 22.5,
    double height = 1.95,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textPrimary,
  }) =>
      GoogleFonts.amiri(
        fontSize: fontSize,
        height: height,
        fontWeight: fontWeight,
        color: color,
      );

  static TextStyle _uiStyle({
    double fontSize = 14,
    double height = 1.4,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textPrimary,
  }) =>
      GoogleFonts.cairo(
        fontSize: fontSize,
        height: height,
        fontWeight: fontWeight,
        color: color,
      );

  static const Map<String, String> _categoryNotes = {
    'sleep':
        'وصية: لا تجعل هذه الأذكار مجرد كلمات ترددها بسرعة، بل استحضر أنك تودع يومك وتستودع نفسك لله سبحانه وتعالى.\n\nاللهم باسمك نموت ونحيا، اللهم احفظنا بحفظك، واغفر لنا ذنوبنا، وارحمنا برحمتك، واجعل آخر كلامنا من الدنيا شهادة أن لا إله إلا الله وأن محمدًا رسول الله.',
    'ramadan':
        'أذكار مرتبطة بأوقات اليوم:\n'
        '• بعد الفجر: أذكار الصباح\n'
        '• قبل الإفطار: الدعاء بما تحب\n'
        '• عند الإفطار: ذهب الظمأ وابتلت العروق وثبت الأجر إن شاء الله (رواه أبو داود وحسنه الألباني)\n'
        '• بعد المغرب: أذكار المساء\n'
        '• قبل النوم: أذكار النوم',
  };

  static const List<_AzkarCategory> _categories = [
    _AzkarCategory(
      id: 'morning',
      title: 'أذكار الصباح',
      icon: Icons.wb_sunny_outlined,
    ),
    _AzkarCategory(
      id: 'evening',
      title: 'أذكار المساء',
      icon: Icons.nights_stay_outlined,
    ),
    _AzkarCategory(
      id: 'sleep',
      title: 'أذكار النوم',
      icon: Icons.bedtime_outlined,
    ),
    _AzkarCategory(
      id: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      icon: Icons.mosque_outlined,
    ),
    _AzkarCategory(
      id: 'ramadan',
      title: 'أدعية رمضان',
      icon: Icons.star_border,
    ),
    _AzkarCategory(
      id: 'wake_up',
      title: 'أذكار الاستيقاظ',
      icon: Icons.alarm_on_outlined,
    ),
    _AzkarCategory(
      id: 'opening_takbeer',
      title: 'دعاء الاستفتاح',
      icon: Icons.pan_tool_alt_outlined,
    ),
    _AzkarCategory(
      id: 'tashahhud',
      title: 'أذكار التشهد',
      icon: Icons.airline_seat_recline_normal,
    ),
    _AzkarCategory(
      id: 'ruku',
      title: 'أدعية الركوع',
      icon: Icons.trending_down,
    ),
    _AzkarCategory(
      id: 'sujood',
      title: 'أدعية السجود',
      icon: Icons.self_improvement,
    ),
    _AzkarCategory(
      id: 'between_sujood',
      title: 'بين السجدتين',
      icon: Icons.pause_circle_outline,
    ),
    _AzkarCategory(
      id: 'athan',
      title: 'أذكار سماع الأذان',
      icon: Icons.campaign_outlined,
    ),
    _AzkarCategory(
      id: 'enter_mosque',
      title: 'دخول المسجد',
      icon: Icons.login,
    ),
    _AzkarCategory(
      id: 'leave_mosque',
      title: 'الخروج من المسجد',
      icon: Icons.logout,
    ),
    _AzkarCategory(
      id: 'before_wudu',
      title: 'قبل الوضوء',
      icon: Icons.water_drop_outlined,
    ),
    _AzkarCategory(
      id: 'after_wudu',
      title: 'بعد الوضوء',
      icon: Icons.clean_hands_outlined,
    ),
    _AzkarCategory(
      id: 'food_drink',
      title: 'الطعام والشراب',
      icon: Icons.restaurant_outlined,
    ),
    _AzkarCategory(
      id: 'istikharah',
      title: 'دعاء الاستخارة',
      icon: Icons.auto_awesome_outlined,
    ),
    _AzkarCategory(
      id: 'enter_home',
      title: 'دخول المنزل',
      icon: Icons.home_outlined,
    ),
    _AzkarCategory(
      id: 'leave_home',
      title: 'الخروج من المنزل',
      icon: Icons.directions_walk,
    ),
    _AzkarCategory(
      id: 'new_clothes',
      title: 'لبس الثوب الجديد',
      icon: Icons.checkroom_outlined,
    ),
    _AzkarCategory(
      id: 'dressing',
      title: 'اللبس والخلع',
      icon: Icons.dry_cleaning_outlined,
    ),
    _AzkarCategory(
      id: 'enter_restroom',
      title: 'دخول الخلاء',
      icon: Icons.door_front_door_outlined,
    ),
    _AzkarCategory(
      id: 'leave_restroom',
      title: 'الخروج من الخلاء',
      icon: Icons.exit_to_app,
    ),
    _AzkarCategory(
      id: 'quran_completion',
      title: 'دعاء ختم القرآن',
      icon: Icons.menu_book_outlined,
    ),
  ];
  static const List<_ZikrEntry> _entries = [
    // أذكار الصباح (31 بندًا)
    _ZikrEntry(
      id: 'morning_1',
      categoryId: 'morning',
      text:
          'اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_2',
      categoryId: 'morning',
      text:
          'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ. قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ لَمْ يَلِدْ وَلَمْ يُولَدْ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_3',
      categoryId: 'morning',
      text:
          'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ مِنْ شَرِّ مَا خَلَقَ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_4',
      categoryId: 'morning',
      text:
          'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ إِلَهِ النَّاسِ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ مِنَ الْجِنَّةِ وَالنَّاسِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_5',
      categoryId: 'morning',
      text:
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ. رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_6',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_7',
      categoryId: 'morning',
      text:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_8',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.',
      sanad: '4 مرات',
      target: 4,
    ),
    _ZikrEntry(
      id: 'morning_9',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ، فَمِنْكَ وَحْدَكَ لا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_10',
      categoryId: 'morning',
      text:
          'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
      sanad: '7 مرات',
      target: 7,
    ),
    _ZikrEntry(
      id: 'morning_11',
      categoryId: 'morning',
      text:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_12',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_13',
      categoryId: 'morning',
      text:
          'أَصْبَحْنَا عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_14',
      categoryId: 'morning',
      text:
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_15',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_16',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_17',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ. اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي اللَّهُمَّ اسْتُرْ عَوْرَاتِي وَآمِنْ رَوْعَاتِي، وَاحْفَظْنِي مِنْ بَيْنِ يَدَيَّ وَمِنْ خَلْفِي وَعَنْ يَمِينِي وَعَنْ شِمَالِي وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_18',
      categoryId: 'morning',
      text:
          'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_19',
      categoryId: 'morning',
      text:
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذَا الْيَوْمِ : فَتْحَهُ، وَنَصْرَهُ، وَنُورَهُ، وَبَرَكَتَهُ، وَهُدَاهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهِ وَشَرِّ مَا بَعْدَهُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_20',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_21',
      categoryId: 'morning',
      text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_22',
      categoryId: 'morning',
      text: 'اللَّهُمَّ صَلَّ وَسَلَّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
      sanad: '10 مرات',
      target: 10,
    ),
    _ZikrEntry(
      id: 'morning_23',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنَّا نَعُوذُ بِكَ مِنْ أَنْ نُشْرِكَ بِكَ شَيْئًا نَعْلَمُهُ، وَنَسْتَغْفِرُكَ لِمَا لَا نَعْلَمُهُ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_24',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَأَعُوذُ بِكَ مِنَ الْعَجْزِ وَالْكَسَلِ، وَأَعُوذُ بِكَ مِنَ الْجُبْنِ وَالْبُخْلِ، وَأَعُوذُ بِكَ مِنْ غَلَبَةِ الدِّيْنِ وَقَهْرِ الرِّجَالِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_25',
      categoryId: 'morning',
      text:
          'أَسْتَغْفِرُ اللهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_26',
      categoryId: 'morning',
      text:
          'يَا رَبِّ، لَكَ الْحَمْدُ كَمَا يَنْبَغِي لِجَلَالِ وَجْهِكَ وَلِعَظِيمِ سُلْطَانِكَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_27',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_28',
      categoryId: 'morning',
      text:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، عَلَيْكَ تَوَكَّلْتُ، وَأَنْتَ رَبُّ الْعَرْشِ الْعَظِيمِ، مَا شَاءَ اللَّهُ كَانَ، وَمَا لَمْ يَشَأْ لَمْ يَكُنْ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ، أَعْلَمُ أَنَّ اللَّهَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، وَأَنَّ اللَّهَ قَدْ أَحَاطَ بِكُلِّ شَيْءٍ عِلْمًا، اللهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ كُلِّ دَابَّةٍ أَنْتَ آخِذُ بِنَاصِيَتِهَا، إِنَّ رَبِّي عَلَى صِرَاطٍ مُسْتَقِيمٍ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_29',
      categoryId: 'morning',
      text:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      sanad: '100 مرة',
      target: 100,
    ),
    _ZikrEntry(
      id: 'morning_30',
      categoryId: 'morning',
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      sanad: '100 مرة',
      target: 100,
    ),
    _ZikrEntry(
      id: 'morning_31',
      categoryId: 'morning',
      text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.',
      sanad: '100 مرة',
      target: 100,
    ),
    // أذكار المساء (35 بندًا)
    _ZikrEntry(
      id: 'evening_1',
      categoryId: 'evening',
      text:
          'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_2',
      categoryId: 'evening',
      text:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_3',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ بِكَ أَمْسَيْنَا وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_4',
      categoryId: 'evening',
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      sanad: '100 مرة',
      target: 100,
    ),
    _ZikrEntry(
      id: 'evening_5',
      categoryId: 'evening',
      text:
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_6',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ : أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_7',
      categoryId: 'evening',
      text: 'اللَّهُمَّ صَلَّ وَسَلَّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_8',
      categoryId: 'evening',
      text:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      sanad: '10 مرات',
      target: 10,
    ),
    _ZikrEntry(
      id: 'evening_9',
      categoryId: 'evening',
      text:
          'أَمْسَيْنَا عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_10',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ، فَمِنْكَ وَحْدَكَ لا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_11',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_12',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنَّا نَعُوذُ بِكَ مِنْ أَنْ نُشْرِكَ بِكَ شَيْئًا نَعْلَمُهُ، وَنَسْتَغْفِرُكَ لِمَا لَا نَعْلَمُهُ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_13',
      categoryId: 'evening',
      text:
          'أَسْتَغْفِرُ اللهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_15',
      categoryId: 'evening',
      text:
          'يَا حَيُّ يَا قَيُّومُ، بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_16',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَشَرِّ الشَّيْطَانِ وَشِرْكِهِ.',
      sanad: 'صباحًا ومساءً وعند النوم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_17',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، لَا إِلَهَ إِلَّا أَنْتَ رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_18',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدِّيْنِ، وَغَلَبَةِ الرِّجَالِ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_19',
      categoryId: 'evening',
      text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_20',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي، وَآمِنْ رَوْعَاتِي، وَاحْفَظْنِي مِنْ بَيْنِ يَدَيَّ وَمِنْ خَلْفِي وَعَنْ يَمِينِي وَعَنْ شِمَالِي وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.',
      sanad: 'لم يحدد المقال عددًا',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_21',
      categoryId: 'evening',
      text:
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_22',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_23',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذِهِ اللَّيْلَةِ : فَتْحَهَا، وَنَصْرَهَا، وَنُورَهَا، وَبَرَكَتَهَا، وَهُدَاهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهَا وَشَرِّ مَا بَعْدَهَا.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_24',
      categoryId: 'evening',
      text:
          'آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ وَالْمُؤْمِنُونَ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِنْ رُسُلِهِ وَقَالُوا سَمِعْنَا وَأَطَعْنَا غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ رَبَّنَا لَا تُؤَاخِذْنَا إِنْ نَسِينَا أَوْ أَخْطَأْنَا رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِنْ قَبْلِنَا رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا أَنْتَ مَوْلَانَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_25',
      categoryId: 'evening',
      text:
          'اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_26',
      categoryId: 'evening',
      text:
          'تقرأ السور الثلاث كاملة : سورة الإخلاص، ثم سورة الفلق، ثم سورة الناس، وتُكرر المجموعة ثلاث مرات.',
      sanad: '3 مرات لكل سورة',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_27',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنَ الْخَيْرِ كُلِّهِ، عَاجِلِهِ وَآجِلِهِ، مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ، وَأَعُوذُ بِكَ مِنَ الشَّرِّ كُلِّهِ، عَاجِلِهِ وَآجِلِهِ، مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنَ الْخَيْرِ مَا سَأَلَكَ عَبْدُكَ وَنَبِيُّكَ، وَأَعُوذُ بِكَ مِنَ الشَّرِّ مَا عَاذَ بِهِ عَبْدُكَ وَنَبِيُّكَ، وَأَسْأَلُكَ الْجَنَّةَ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ وَعَمَلٍ، وَأَعُوذُ بِكَ مِنَ النَّارِ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ وَعَمَلٍ، وَأَسْأَلُكَ أَنْ تَجْعَلَ كُلَّ قَضَاءٍ قَضَيْتَهُ لِي خَيْرًا.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
        ),
    _ZikrEntry(
      id: 'evening_28',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي عَبْدُكَ، وَابْنُ عَبْدِكَ، وَابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ، أَسْأَلُكَ بِكُلِّ اسْمٍ هُوَ لَكَ سَمَّيْتَ بِهِ نَفْسَكَ، أَوْ أَنْزَلْتَهُ فِي كِتَابِكَ، أَوْ عَلَّمْتَهُ أَحَدًا مِنْ خَلْقِكَ، أَوِ اسْتَأْثَرْتَ بِهِ فِي عِلْمِ الْغَيْبِ عِنْدَكَ، أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجَلَاءَ حُزْنِي، وَذَهَابَ هَمِّي.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_29',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ خَيْرِ مَا سَأَلَكَ مِنْهُ نَبِيُّكَ مُحَمَّدٌ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا اسْتَعَاذَ مِنْهُ نَبِيُّكَ مُحَمَّدٌ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَأَنْتَ الْمُسْتَعَانُ وَعَلَيْكَ الْبَلَاغُ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_30',
      categoryId: 'evening',
      text:
          'يَا رَبِّ فِي هَذَا الْمَسَاءِ نَسْأَلُكَ جَمِيعَ الرَّحْمَةِ وَالْمَغْفِرَةِ، أَصْلِحْ ذُرِّيَّاتِنَا وَنِيَّاتِنَا، وَأَلِّفْ بَيْنَ قُلُوبِنَا، وَاسْتُرْ عَوْرَاتِنَا، وَفَرِّجْ هُمُومَنَا، وَاشْفِ مَرْضَانَا، وَارْحَمْ مَوْتَانَا، وَأَعِزَّ دِينَنَا، وَوَسّعْ أَرْزَاقَنَا، وَمُدَّ فِي آجَالِنَا عَلَى صِحَّةٍ وَعَافِيَةٍ وَطَاعَةٍ وَعَمَلٍ صَالِحٍ، وَاجْعَلْ قُبُورَ أَمْوَاتِنَا رَوْضَةً مِنْ رِيَاضِ الْجَنَّةِ.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_31',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، عَلَيْكَ تَوَكَّلْتُ، وَأَنْتَ رَبُّ الْعَرْشِ الْعَظِيمِ، مَا شَاءَ اللَّهُ كَانَ، وَمَا لَمْ يَشَأْ لَمْ يَكُنْ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ، أَعْلَمُ أَنَّ اللَّهَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، وَأَنَّ اللَّهَ قَدْ أَحَاطَ بِكُلِّ شَيْءٍ عِلْمًا، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ كُلِّ دَابَّةٍ أَنْتَ آخِذُ بِنَاصِيَتِهَا، إِنَّ رَبِّي عَلَى صِرَاطٍ مُسْتَقِيمٍ.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_32',
      categoryId: 'evening',
      text:
          'اللَّهُمَّ رَبَّ السَّمَاوَاتِ السَّبْعِ وَمَا أَظَلَّتْ، وَرَبَّ الْأَرَضِينَ وَمَا أَقَلَّتْ، وَرَبَّ الشَّيَاطِينِ وَمَا أَضَلَّتْ، كُنْ لِي جَارًا مِنْ خَلْقِكَ كُلِّهِمْ جَمِيعًا، أَنْ يَفْرُطَ عَلَيَّ أَحَدٌ مِنْهُمْ أَوْ يَبْغِيَ عَلَيَّ، عَزَّ جَارُكَ، وَجَلَّ ثَنَاؤُكَ، وَلَا إِلَهَ غَيْرُكَ، وَلَا إِلَهَ إِلَّا أَنْتَ.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_33',
      categoryId: 'evening',
      text:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ مِنْ غَضَبِهِ وَعِقَابِهِ وَشَرِّ عِبَادِهِ، وَمِنْ هَمَزَاتِ الشَّيَاطِينِ وَأَنْ يَحْضُرُونِ.',
      sanad: 'دعاء عام بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_34',
      categoryId: 'evening',
      text: 'تقرأ سورة الدخان كاملة من المصحف.',
      sanad: 'قراءة السورة بلا عدد محدد',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_35',
      categoryId: 'evening',
      text: 'تقرأ سورة الواقعة كاملة من المصحف.',
      sanad: 'قراءة السورة بلا عدد محدد',
      target: 1,
    ),

    // أذكار النوم (21 بندًا)
    _ZikrEntry(
      id: 'sleep_1',
      categoryId: 'sleep',
      text: 'اللَّهُمَّ بِاسْمِكَ أَمُوتُ وَأَحْيَا.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_2',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ أَنْتَ خَلَقْتَ نَفْسِي وَأَنْتَ تَوَفَّاهَا، لَكَ مَمَاتُهَا وَمَحْيَاهَا، اللَّهُمَّ إِنْ تَوَفَّيْتَهَا فَاغْفِرْ لَهَا، وَإِنْ أَحْيَيْتَهَا فَاحْفَظْهَا، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_3',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ رَبَّ السَّمَاوَاتِ وَرَبَّ الْأَرْضِ وَرَبَّ الْعَرْشِ الْعَظِيمِ، رَبَّنَا وَرَبَّ كُلِّ شَيْءٍ، فَالِقَ الْحَبِّ وَالنَّوَى، وَمُنْزِلَ التَّوْرَاةِ وَالْإِنْجِيلِ وَالْفُرْقَانِ، أَعُوذُ بِكَ مِنْ شَرِّ كُلِّ شَيْءٍ أَنْتَ آخِذُ بِنَاصِيَتِهِ. أَنْتَ الْأَوَّلُ فَلَيْسَ قَبْلَكَ شَيْءٌ، وَأَنْتَ الْآخِرُ فَلَيْسَ بَعْدَكَ شَيْءٌ، وَأَنْتَ الظَّاهِرُ فَلَيْسَ فَوْقَكَ شَيْءٌ، وَأَنْتَ الْبَاطِنُ فَلَيْسَ دُونَكَ شَيْءٌ، اقْضِ عَنَّا الدَّيْنَ وَأَغْنِنَا مِنَ الْفَقْرِ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_4',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِوَجْهِكَ الْكَرِيمِ، وَكَلِمَاتِكَ التَّامَّةِ، مِنْ شَرِّ مَا أَنْتَ آخِذٌ بِنَاصِيَتِهِ اللَّهُمَّ أَنْتَ تَكْشِفُ الْمَغْرَمَ وَالْمَأْثَمَ اللَّهُمَّ لَا يُهْزَمُ جُنْدُكَ، وَلَا يُخْلَفُ وَعْدُكَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ، سُبْحَانَكَ وَبِحَمْدِكَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_5',
      categoryId: 'sleep',
      text:
          'باسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، إِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_6',
      categoryId: 'sleep',
      text:
          'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا، وَكَفَانَا وَآوَانَا، فَكَمْ مِمَّنْ لَا كَافِيَ لَهُ وَلَا مُؤْوِيَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_7',
      categoryId: 'sleep',
      text: 'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sleep_8',
      categoryId: 'sleep',
      text:
          'سُبْحَانَ اللَّهِ 33 مرة. الْحَمْدُ لِلَّهِ 33 مرة. اللَّهُ أَكْبَرُ 34 مرة.',
      sanad: '33، 33، 34 مرة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_9',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ إِنِّي أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ وَنَبِيِّكَ الَّذِي أَرْسَلْتَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_10',
      categoryId: 'sleep',
      text:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. الْحَمْدُ لِلَّهِ، وَسُبْحَانَ اللَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_11',
      categoryId: 'sleep',
      text:
          'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ لَمْ يَلِدْ وَلَمْ يُولَدْ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sleep_12',
      categoryId: 'sleep',
      text:
          'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ مِنْ شَرِّ مَا خَلَقَ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sleep_13',
      categoryId: 'sleep',
      text:
          'قُلْ أَعُوذُ بِرَبِّ النَّاسِ مَلِكِ النَّاسِ إِلَهِ النَّاسِ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ مِنَ الْجِنَّةِ وَالنَّاسِ.',
      sanad: '3 مرات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sleep_14',
      categoryId: 'sleep',
      text:
          'قُلْ يَا أَيُّهَا الْكَافِرُونَ لَا أَعْبُدُ مَا تَعْبُدُونَ وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ وَلَا أَنَا عَابِدٌ مَا عَبَدْتُمْ وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ لَكُمْ دِينُكُمْ وَلِيَ دِينِ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_15',
      categoryId: 'sleep',
      text:
          'اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_16',
      categoryId: 'sleep',
      text:
          'آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ وَالْمُؤْمِنُونَ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِنْ رُسُلِهِ وَقَالُوا سَمِعْنَا وَأَطَعْنَا غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ رَبَّنَا لَا تُؤَاخِذْنَا إِنْ نَسِينَا أَوْ أَخْطَأْنَا رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِنْ قَبْلِنَا رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا أَنْتَ مَوْلَانَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ.',
      sanad: 'مرة واحدة',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_17',
      categoryId: 'sleep',
      text:
          'لَا إِلَهَ إِلَّا اللَّهُ الْوَاحِدُ الْقَهَّارُ، رَبُّ السَّمَاوَاتِ وَالْأَرْضِ وَمَا بَيْنَهُمَا الْعَزِيزُ الْغَفَّارُ.',
      sanad: 'عند التقلب',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_18',
      categoryId: 'sleep',
      text:
          'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، وَإِلَيْهِ النُّشُورُ.',
      sanad: 'عند الاستيقاظ',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_19',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ، اللَّهُمَّ أَسْتَغْفِرُكَ لِذَنْبِي وَأَسْأَلُكَ رَحْمَتَكَ، اللَّهُمَّ زِدْنِي عِلْمًا وَلَا تُزِغْ قَلْبِي بَعْدَ إِذْ هَدَيْتَنِي، وَهَبْ لِي مِنْ لَدُنْكَ رَحْمَةً إِنَّكَ أَنْتَ الْوَهَّابُ.',
      sanad: 'عند الاستيقاظ',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_20',
      categoryId: 'sleep',
      text:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ غَضَبِهِ وَعِقَابِهِ وَشَرِّ عِبَادِهِ، وَمِنْ هَمَزَاتِ الشَّيَاطِينِ وَأَنْ يَحْضُرُونِ.',
      sanad: 'عند الفزع',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_21',
      categoryId: 'sleep',
      text:
          'اللَّهُمَّ رَبَّ السَّمَاوَاتِ السَّبْعِ وَمَا أَظَلَّتْ، وَرَبَّ الْأَرَضِينَ وَمَا أَقَلَّتْ، وَرَبَّ الشَّيَاطِينِ وَمَا أَضَلَّتْ، كُنْ لِي جَارًا مِنْ شَرِّ خَلْقِكَ أَجْمَعِينَ، أَنْ يَفْرُطَ عَلَيَّ أَحَدٌ مِنْهُمْ أَوْ يَطْغَى عَزَّ جَارُكَ، وَتَبَارَكَ اسْمُكَ.',
      sanad: 'عند الأرق',
      target: 1,
    ),
    // أذكار بعد الصلاة
    _ZikrEntry(
      id: 'prayer_1',
      categoryId: 'after_prayer',
      text: 'أستغفر الله.',
      sanad: 'رواه مسلم من حديث ثوبان رضي الله عنه',
      target: 3,
    ),
    _ZikrEntry(
      id: 'prayer_2',
      categoryId: 'after_prayer',
      text: 'اللهم أنت السلام ومنك السلام، تباركت يا ذا الجلال والإكرام.',
      sanad: 'رواه مسلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_3',
      categoryId: 'after_prayer',
      text:
          'اللهم لا مانع لما أعطيت، ولا معطي لما منعت، ولا ينفع ذا الجد منك الجد.',
      sanad: 'متفق عليه من حديث المغيرة بن شعبة رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_4',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، لا حول ولا قوة إلا بالله، لا إله إلا الله ولا نعبد إلا إياه، له النعمة وله الفضل وله الثناء الحسن، لا إله إلا الله مخلصين له الدين ولو كره الكافرون.',
      sanad: 'رواه مسلم من حديث عبد الله بن الزبير رضي الله عنهما',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_5',
      categoryId: 'after_prayer',
      text: 'سبحان الله.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_6',
      categoryId: 'after_prayer',
      text: 'الحمد لله.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_7',
      categoryId: 'after_prayer',
      text: 'الله أكبر.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_8',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
      sanad: 'رواه مسلم (تمام المائة بعد التسبيح والتحميد والتكبير)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_9',
      categoryId: 'after_prayer',
      text: 'قراءة آية الكرسي (البقرة: ٢٥٥).',
      sanad: 'رواه النسائي وصححه الألباني (دبر كل صلاة مكتوبة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_10',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الإخلاص.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_11',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الفلق.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_12',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الناس.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_13',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، يحيي ويميت وهو على كل شيء قدير.',
      sanad: 'رواه أحمد والترمذي وحسنه (عشر مرات بعد الفجر والمغرب)',
      target: 10,
    ),

    // أدعية رمضان
    _ZikrEntry(
      id: 'ramadan_1',
      categoryId: 'ramadan',
      text: 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار.',
      sanad: 'سورة البقرة: ٢٠١ — من أدعية القرآن الجامعة',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_2',
      categoryId: 'ramadan',
      text: 'رب اشرح لي صدري ويسر لي أمري.',
      sanad: 'سورة طه: ٢٥–٢٦ — دعاء موسى عليه السلام',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_3',
      categoryId: 'ramadan',
      text: 'اللهم أعني على ذكرك وشكرك وحسن عبادتك.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_4',
      categoryId: 'ramadan',
      text: 'اللهم تقبل صيامي وقيامي واغفر ذنبي.',
      sanad: 'دعاء عام، وليس نصاً صحيحاً عن النبي ﷺ',
      target: 10,
    ),

    // أذكار الاستيقاظ
    _ZikrEntry(
      id: 'wake_1',
      categoryId: 'wake_up',
      text: 'الحمد لله الذي أحيانا بعدما أماتنا وإليه النشور.',
      sanad: 'رواه البخاري ومسلم من حديث حذيفة رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'wake_2',
      categoryId: 'wake_up',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر، ولا حول ولا قوة إلا بالله، ثم قال: اللهم اغفر لي.',
      sanad: 'رواه البخاري من حديث عبادة بن الصامت رضي الله عنه',
      target: 1,
    ),

    // دعاء الاستفتاح
    _ZikrEntry(
      id: 'opening_1',
      categoryId: 'opening_takbeer',
      text: 'سبحانك اللهم وبحمدك، وتبارك اسمك، وتعالى جدك، ولا إله غيرك.',
      sanad: 'رواه أبو داود والترمذي والنسائي وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'opening_2',
      categoryId: 'opening_takbeer',
      text:
          'اللهم باعد بيني وبين خطاياي كما باعدت بين المشرق والمغرب، اللهم نقني من خطاياي كما ينقى الثوب الأبيض من الدنس.',
      sanad: 'متفق عليه من حديث أبي هريرة رضي الله عنه',
      target: 1,
    ),

    // أذكار التشهد
    _ZikrEntry(
      id: 'tashahhud_1',
      categoryId: 'tashahhud',
      text:
          'التحيات لله والصلوات والطيبات، السلام عليك أيها النبي ورحمة الله وبركاته، السلام علينا وعلى عباد الله الصالحين، أشهد أن لا إله إلا الله وأشهد أن محمداً عبده ورسوله.',
      sanad: 'متفق عليه من حديث ابن مسعود رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'tashahhud_2',
      categoryId: 'tashahhud',
      text:
          'اللهم صل على محمد وعلى آل محمد كما صليت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد، وبارك على محمد وعلى آل محمد كما باركت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد.',
      sanad: 'متفق عليه (الصلاة الإبراهيمية في التشهد الأخير)',
      target: 1,
    ),

    // أدعية الركوع
    _ZikrEntry(
      id: 'ruku_1',
      categoryId: 'ruku',
      text: 'سبحان ربي العظيم.',
      sanad: 'رواه أبو داود والترمذي والنسائي وأحمد',
      target: 3,
    ),
    _ZikrEntry(
      id: 'ruku_2',
      categoryId: 'ruku',
      text: 'سبحانك اللهم ربنا وبحمدك، اللهم اغفر لي.',
      sanad: 'متفق عليه من حديث عائشة رضي الله عنها',
      target: 1,
    ),

    // أدعية السجود
    _ZikrEntry(
      id: 'sujood_1',
      categoryId: 'sujood',
      text: 'سبحان ربي الأعلى.',
      sanad: 'رواه أبو داود والترمذي والنسائي وأحمد',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sujood_2',
      categoryId: 'sujood',
      text: 'سبحانك اللهم ربنا وبحمدك، اللهم اغفر لي.',
      sanad: 'متفق عليه من حديث عائشة رضي الله عنها',
      target: 1,
    ),

    // بين السجدتين
    _ZikrEntry(
      id: 'between_sujood_1',
      categoryId: 'between_sujood',
      text: 'رب اغفر لي، رب اغفر لي.',
      sanad: 'رواه أبو داود وابن ماجه وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'between_sujood_2',
      categoryId: 'between_sujood',
      text: 'اللهم اغفر لي، وارحمني، واهدني، واجبرني، وعافني، وارزقني.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وحسنه الألباني',
      target: 1,
    ),

    // أذكار سماع الأذان
    _ZikrEntry(
      id: 'athan_1',
      categoryId: 'athan',
      text: 'يقول مثل ما يقول المؤذن، ثم يصلي على النبي ﷺ.',
      sanad: 'رواه مسلم (ترديد الأذان والصلاة على النبي ﷺ)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'athan_2',
      categoryId: 'athan',
      text:
          'اللهم رب هذه الدعوة التامة والصلاة القائمة، آت محمداً الوسيلة والفضيلة، وابعثه مقاماً محموداً الذي وعدته.',
      sanad: 'رواه البخاري من حديث جابر رضي الله عنه',
      target: 1,
    ),

    // دخول المسجد
    _ZikrEntry(
      id: 'enter_mosque_1',
      categoryId: 'enter_mosque',
      text:
          'بسم الله والصلاة والسلام على رسول الله، اللهم افتح لي أبواب رحمتك.',
      sanad: 'رواه مسلم وأبو داود وصححه الألباني',
      target: 1,
    ),

    // الخروج من المسجد
    _ZikrEntry(
      id: 'leave_mosque_1',
      categoryId: 'leave_mosque',
      text: 'بسم الله والصلاة والسلام على رسول الله، اللهم إني أسألك من فضلك.',
      sanad: 'رواه مسلم وأبو داود وصححه الألباني',
      target: 1,
    ),

    // قبل الوضوء
    _ZikrEntry(
      id: 'before_wudu_1',
      categoryId: 'before_wudu',
      text: 'بسم الله.',
      sanad: 'رواه أبو داود وابن ماجه وأحمد وحسنه الألباني',
      target: 1,
    ),

    // بعد الوضوء
    _ZikrEntry(
      id: 'after_wudu_1',
      categoryId: 'after_wudu',
      text:
          'أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمداً عبده ورسوله.',
      sanad: 'رواه مسلم من حديث عمر بن الخطاب رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'after_wudu_2',
      categoryId: 'after_wudu',
      text: 'اللهم اجعلني من التوابين، واجعلني من المتطهرين.',
      sanad: 'رواه الترمذي وصححه الألباني',
      target: 1,
    ),

    // الطعام والشراب
    _ZikrEntry(
      id: 'food_1',
      categoryId: 'food_drink',
      text: 'بسم الله.',
      sanad: 'رواه البخاري ومسلم (فإذا نسي فليقل: بسم الله في أوله وآخره)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'food_2',
      categoryId: 'food_drink',
      text: 'الحمد لله الذي أطعمني هذا ورزقنيه من غير حول مني ولا قوة.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وحسنه الألباني',
      target: 1,
    ),
    // دعاء الاستخارة
    _ZikrEntry(
      id: 'istikharah_1',
      categoryId: 'istikharah',
      text:
          'اللهم إني أستخيرك بعلمك، وأستقدرك بقدرتك، وأسألك من فضلك العظيم، فإنك تقدر ولا أقدر، وتعلم ولا أعلم، وأنت علام الغيوب.',
      sanad: 'رواه البخاري من حديث جابر رضي الله عنه',
      target: 1,
    ),

    // دخول المنزل
    _ZikrEntry(
      id: 'enter_home_1',
      categoryId: 'enter_home',
      text:
          'بسم الله ولجنا، وبسم الله خرجنا، وعلى الله ربنا توكلنا، ثم ليسلم على أهله.',
      sanad: 'رواه أبو داود وحسنه الألباني',
      target: 1,
    ),

    // الخروج من المنزل
    _ZikrEntry(
      id: 'leave_home_1',
      categoryId: 'leave_home',
      text: 'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله.',
      sanad: 'رواه أبو داود والترمذي وصححه الألباني',
      target: 1,
    ),

    // لبس الثوب الجديد
    _ZikrEntry(
      id: 'new_clothes_1',
      categoryId: 'new_clothes',
      text:
          'اللهم لك الحمد أنت كسوتنيه، أسألك من خيره وخير ما صنع له، وأعوذ بك من شره وشر ما صنع له.',
      sanad: 'رواه أبو داود والترمذي وصححه الألباني',
      target: 1,
    ),

    // اللبس والخلع

    // دخول الخلاء
    _ZikrEntry(
      id: 'enter_restroom_1',
      categoryId: 'enter_restroom',
      text: 'بسم الله، اللهم إني أعوذ بك من الخبث والخبائث.',
      sanad: 'متفق عليه وزيادة التسمية رواها سعيد بن منصور وصححها الألباني',
      target: 1,
    ),

    // الخروج من الخلاء
    _ZikrEntry(
      id: 'leave_restroom_1',
      categoryId: 'leave_restroom',
      text: 'غفرانك.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وصححه الألباني',
      target: 1,
    ),

    // دعاء ختم القرآن
    _ZikrEntry(
      id: 'quran_completion_1',
      categoryId: 'quran_completion',
      text:
          'اللهم ارحمني بالقرآن واجعله لي إماماً ونوراً وهدى ورحمة، اللهم ذكرني منه ما نسيت وعلمني منه ما جهلت وارزقني تلاوته آناء الليل وأطراف النهار واجعله لي حجة يا رب العالمين.',
      sanad: 'دعاء عام عند ختم القرآن، وليس نصاً صحيحاً عن النبي ﷺ',
      target: 1,
    ),
  ];
  String _selectedCategoryId = 'morning';
  final Map<String, int> _counts = {};
  final Set<String> _bookmarkedIds = {};
  final ScrollController _categoryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    _categoryScrollController.dispose();
    unawaited(_tts.stop());
    super.dispose();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final item in _entries) {
        final saved = prefs.getInt('azkar_count_${item.id}') ?? 0;
        _counts[item.id] = saved.clamp(0, item.target).toInt();
        if (prefs.getBool('azkar_bookmark_${item.id}') ?? false) {
          _bookmarkedIds.add(item.id);
        }
      }
    });
  }

  Future<void> _saveCount(String id, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('azkar_count_$id', value);
  }

  Future<void> _toggleBookmark(String id) async {
    final next = !_bookmarkedIds.contains(id);
    setState(() {
      if (next) {
        _bookmarkedIds.add(id);
      } else {
        _bookmarkedIds.remove(id);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('azkar_bookmark_$id', next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          next
              ? adhkarTr('تم حفظ الذكر في الإشارات المرجعية')
              : adhkarTr('تمت إزالة الإشارة المرجعية'),
          style: _uiStyle(fontSize: 13.5, color: Colors.white),
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _incrementZikr(_ZikrEntry item) {
    final current = _counts[item.id] ?? 0;
    if (current >= item.target) {
      HapticFeedback.selectionClick();
      return;
    }

    final next = current + 1;
    HapticFeedback.lightImpact();
    setState(() {
      _counts[item.id] = next;
    });
    _saveCount(item.id, next);
  }

  void _resetZikrCycle(_ZikrEntry item) {
    setState(() {
      _counts[item.id] = 0;
    });
    _saveCount(item.id, 0);
  }

  void _resetCurrentCategoryCycle() {
    final currentList =
        _entries.where((e) => e.categoryId == _selectedCategoryId).toList();
    setState(() {
      for (final item in currentList) {
        _counts[item.id] = 0;
      }
    });
    for (final item in currentList) {
      _saveCount(item.id, 0);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          adhkarTr('تمت إعادة ضبط عدادات القسم الحالي'),
          style: _uiStyle(fontSize: 13.5, color: Colors.white),
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showCategoryOptionsSheet() {
    final list =
        _entries.where((e) => e.categoryId == _selectedCategoryId).toList();
    final completedCount =
        list.where((e) => (_counts[e.id] ?? 0) >= e.target).length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.goldBorder),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                adhkarTr('إحصائيات وخيارات القسم'),
                textAlign: TextAlign.center,
                style: _uiStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.goldLight,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppLang.isEn
                    ? 'Completed in this section: $completedCount of ${list.length}'
                    : 'المكتمل في هذا القسم: $completedCount من ${list.length}',
                textAlign: TextAlign.right,
                style: _uiStyle(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                AppLang.isEn
                    ? 'Bookmarked adhkar: ${_bookmarkedIds.length}'
                    : 'الأذكار المحفوظة كإشارة مرجعية: ${_bookmarkedIds.length}',
                textAlign: TextAlign.right,
                style: _uiStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldPrimary,
                  foregroundColor: AppColors.textOnGold,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _resetCurrentCategoryCycle();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(
                  adhkarTr('إعادة ضبط جميع عدادات القسم'),
                  style: _uiStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textOnGold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScreenBackground() {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _FallbackMosqueCanvasPainter()),
          Image.asset(
            'assets/images/adhkar_bg.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const ArabesqueBackground(
              child: SizedBox.expand(),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.14),
                  const Color(0xFF0A2419).withValues(alpha: 0.45),
                  const Color(0xFF081C13).withValues(alpha: 0.68),
                ],
                stops: const [0.0, 0.28, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface.withValues(alpha: 0.78),
              border: Border.all(color: AppColors.goldBorder, width: 1.2),
            ),
            child: IconButton(
              tooltip: adhkarTr('إعادة دورة القسم'),
              onPressed: _resetCurrentCategoryCycle,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.goldLight,
                size: 22,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                adhkarTr('الأذكار والأدعية'),
                style: _uiStyle(
                  fontSize: 22,
                  height: 1.3,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface.withValues(alpha: 0.78),
              border: Border.all(color: AppColors.goldBorder, width: 1.2),
            ),
            child: IconButton(
              tooltip: adhkarTr('إحصائيات القسم وخياراته'),
              onPressed: _showCategoryOptionsSheet,
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.goldLight,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoldDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1.1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppColors.goldPrimary.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.filter_vintage_outlined,
              size: 18,
              color: AppColors.goldLight,
            ),
          ),
          Expanded(
            child: Container(
              height: 1.1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.goldPrimary.withValues(alpha: 0.85),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        controller: _categoryScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final selected = cat.id == _selectedCategoryId;

          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryId = cat.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.goldLight,
                          AppColors.goldPrimary,
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          AppColors.surface.withValues(alpha: 0.88),
                          AppColors.surfaceElevated.withValues(alpha: 0.82),
                        ],
                      ),
                border: Border.all(
                  color: selected ? AppColors.goldLight : AppColors.goldBorder,
                  width: selected ? 1.6 : 1.1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.goldPrimary.withValues(alpha: 0.42),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(
                      Icons.check,
                      size: 17,
                      color: AppColors.textOnGold,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    cat.icon,
                    size: 18,
                    color:
                        selected ? AppColors.textOnGold : AppColors.goldLight,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    adhkarTr(cat.title),
                    style: _uiStyle(
                      fontSize: 14,
                      height: 1.25,
                      color: selected
                          ? AppColors.textOnGold
                          : AppColors.textPrimary,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.w600,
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

  Widget _buildSectionSummaryBar(
    _AzkarCategory currentCategory,
    int totalCount,
    int completedCount,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
      child: Row(
        children: [
          Text(
            AppLang.isEn
                ? '$totalCount adhkar • $completedCount completed'
                : '$totalCount أذكار • $completedCount مكتمل',
            style: _uiStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          Container(
            height: 20,
            width: 1.2,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: AppColors.goldBorder.withValues(alpha: 0.7),
          ),
          const Spacer(),
          Text(
            adhkarTr(currentCategory.title),
            style: _uiStyle(
              color: AppColors.goldLight,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            currentCategory.icon,
            color: AppColors.goldLight,
            size: 24,
          ),
        ],
      ),
    );
  }

  String _copyText(_ZikrEntry item) {
    final translit = zikrTranslitOf(item.id);
    final meaning = zikrMeaningOf(item.id);
    if (translit == null && meaning == null) return item.text;
    return [
      item.text,
      if (translit != null) translit,
      if (meaning != null) meaning,
    ].join('\n\n');
  }

  List<Widget> _buildEnglishLines(_ZikrEntry item) {
    final translit = zikrTranslitOf(item.id);
    final meaning = zikrMeaningOf(item.id);
    if (translit == null && meaning == null) return const [];
    return [
      if (translit != null) ...[
        const SizedBox(height: 10),
        m.Text(
          translit,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: GoogleFonts.cairo(
            fontSize: 15,
            height: 1.6,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
            color: AppColors.goldLight,
          ),
        ),
      ],
      if (meaning != null) ...[
        const SizedBox(height: 8),
        m.Text(
          meaning,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: GoogleFonts.cairo(
            fontSize: 14,
            height: 1.55,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ];
  }

  Widget _buildCardActionStrip({
    required _ZikrEntry item,
    required int current,
    required bool completed,
  }) {
    final bookmarked = _bookmarkedIds.contains(item.id);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.goldBorder.withValues(alpha: 0.75),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _resetZikrCycle(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    adhkarTr('إعادة الدورة'),
                    style: _uiStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: AppColors.goldLight,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
            decoration: BoxDecoration(
              color: completed
                  ? AppColors.goldPrimary
                  : AppColors.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: completed ? AppColors.goldLight : AppColors.goldPrimary,
                width: 1.4,
              ),
            ),
            child: Text(
              completed
                  ? '✓ ${item.target} / $current'
                  : '${item.target} / $current',
              style: _uiStyle(
                color: completed ? AppColors.textOnGold : AppColors.goldLight,
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
              ),
            ),
          ),
          const Spacer(),
          if (_soundId == item.id || _speakingId == item.id)
            IconButton(
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              tooltip: _speakingId == item.id
                  ? adhkarTr('إيقاف الصوت')
                  : adhkarTr('استماع للذكر'),
              onPressed: () => _toggleSpeak(item),
              icon: Icon(
                _speakingId == item.id
                    ? Icons.stop_circle_rounded
                    : Icons.volume_up_rounded,
                color: AppColors.goldLight,
                size: 24,
              ),
            ),
          GestureDetector(
            onLongPress: () {
              Clipboard.setData(ClipboardData(text: _copyText(item)));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    adhkarTr('تم نسخ الذكر'),
                    style: _uiStyle(fontSize: 13.5, color: Colors.white),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: IconButton(
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              tooltip: adhkarTr('حفظ كإشارة مرجعية (ضغط مطول للنسخ)'),
              onPressed: () => _toggleBookmark(item.id),
              icon: Icon(
                bookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: AppColors.goldLight,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentCategory = _categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => _categories.first,
    );
    final categoryEntries =
    _entries.where((e) => e.categoryId == _selectedCategoryId).toList();

final completedEntriesCount =
    categoryEntries.where((e) => (_counts[e.id] ?? 0) >= e.target).length;

final rawNote = _categoryNotes[_selectedCategoryId];
final noteText = rawNote == null ? null : adhkarTr(rawNote);

return Directionality(
  textDirection: AppLang.dir,
  child: Scaffold(
    backgroundColor: Colors.transparent,
    body: Stack(
      children: [
        _buildScreenBackground(),
        SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              _buildGoldDivider(),
              _buildCategoryTabs(),
              _buildSectionSummaryBar(
                currentCategory,
                categoryEntries.length,
                completedEntriesCount,
              ),
              Expanded(
                child: ListView.separated(
                  key: ValueKey(_selectedCategoryId),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                  itemCount:
                      categoryEntries.length + (noteText != null ? 1 : 0),
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    if (noteText != null &&
                        index == categoryEntries.length) {
                      return _KeepAliveZikrCard(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated
                                .withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.goldPrimary
                                  .withValues(alpha: 0.75),
                              width: 1.3,
                            ),
                          ),
                          child: Text(
                            noteText,
                            textAlign: AppLang.isEn
                                ? TextAlign.left
                                : TextAlign.right,
                            style: _dhikrStyle(
                              fontSize: 18,
                              height: 1.9,
                              color: AppColors.goldLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }

                    final item = categoryEntries[index];
                    final current = _counts[item.id] ?? 0;
                    final completed = current >= item.target;

                    return _KeepAliveZikrCard(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _incrementZikr(item),
                        onLongPress: () => setState(() => _soundId = item.id),
                        child: CustomPaint(
                          painter: _OrnamentalZikrFramePainter(
                            completed: completed,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                                16, 22, 16, 14),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                m.Text(
                                  item.text,
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: _dhikrStyle(),
                                ),
                                ..._buildEnglishLines(item),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated
                                          .withValues(alpha: 0.85),
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.goldBorder
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                    child: Text(
                                      adhkarTr(item.sanad),
                                      textAlign: AppLang.isEn
                                          ? TextAlign.left
                                          : TextAlign.right,
                                      style: _uiStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildCardActionStrip(
                                  item: item,
                                  current: current,
                                  completed: completed,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
  }
}
