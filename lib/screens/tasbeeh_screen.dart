import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  int count = 0;
  int target = 33;
  int completedCycles = 0;
  String phrase = 'سبحان الله';
  bool _showPhraseList = false;

  final List<String> phrases = [
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'أستغفر الله',
    'لا إله إلا الله',
    'سبحان الله وبحمده',
    'سبحان الله العظيم',
    'لا حول ولا قوة إلا بالله',
    'اللهم صل وسلم على نبينا محمد',
    'حسبي الله ونعم الوكيل',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPhrases = prefs.getStringList('tasbeeh_custom_phrases') ?? [];
    final savedPhrase = prefs.getString('tasbeeh_phrase');

    if (!mounted) return;

    setState(() {
      for (final item in savedPhrases) {
        if (!phrases.contains(item)) {
          phrases.add(item);
        }
      }
      count = prefs.getInt('tasbeeh_count') ?? 0;
      target = prefs.getInt('tasbeeh_target') ?? 33;
      completedCycles = prefs.getInt('tasbeeh_cycles') ?? 0;
      if (count >= target) {
        count = 0;
      }
      if (savedPhrase != null && phrases.contains(savedPhrase)) {
        phrase = savedPhrase;
      }
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbeeh_count', count);
    await prefs.setInt('tasbeeh_target', target);
    await prefs.setInt('tasbeeh_cycles', completedCycles);
    await prefs.setString('tasbeeh_phrase', phrase);
  }

  Future<void> _addCustomPhrase() async {
    final controller = TextEditingController();
    final newPhrase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'إضافة ذكر جديد',
          style: TextStyle(color: AppColors.goldPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: ui.TextDirection.rtl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'اكتب الذكر هنا...',
            hintStyle: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'إلغاء',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.goldPrimary,
              foregroundColor: AppColors.textOnGold,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );

    if (newPhrase != null && newPhrase.isNotEmpty) {
      setState(() {
        if (!phrases.contains(newPhrase)) {
          phrases.add(newPhrase);
        }
        phrase = newPhrase;
      });
      final prefs = await SharedPreferences.getInstance();
      final currentCustom =
          prefs.getStringList('tasbeeh_custom_phrases') ?? <String>[];
      if (!currentCustom.contains(newPhrase)) {
        currentCustom.add(newPhrase);
        await prefs.setStringList('tasbeeh_custom_phrases', currentCustom);
      }
      await _save();
    }
  }

  Future<void> _changeTarget() async {
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) {
        final c = TextEditingController(text: '$target');
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'تحديد الهدف',
            style: TextStyle(color: AppColors.goldPrimary),
          ),
          content: TextField(
            controller: c,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'عدد التسبيحات',
              hintStyle: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'إلغاء',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.goldPrimary,
                foregroundColor: AppColors.textOnGold,
              ),
              onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)),
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );

    if (value != null && value > 0) {
      setState(() {
        target = value;
        if (count >= target) {
          count = 0;
        }
      });
      await _save();
    }
  }

  void _resetCounter() {
    setState(() {
      count = 0;
      completedCycles = 0;
    });
    _save();
  }

  void _incrementTasbeeh() {
    setState(() {
      if (count + 1 >= target) {
        count = 0;
        completedCycles++;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'أتممت الدورة رقم $completedCycles ($target تسبيحة) — بدأت دورة جديدة',
            ),
          ),
        );
      } else {
        count++;
      }
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ArabesqueBackground(
          child: SafeArea(
            child: Column(
              children: [
                _buildTopHeader(),
                Expanded(
                  child: _showPhraseList
                      ? _buildPhraseListView()
                      : _buildCounterView(),
                ),
                _buildBottomActionRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }
    Widget _buildTopHeader() {
    return SizedBox(
      height: 172,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TasbeehHeaderPainter(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderActionButton(
                  tooltip: _showPhraseList ? 'إضافة ذكر' : 'قائمة الأذكار',
                  onPressed: _showPhraseList
                      ? _addCustomPhrase
                      : () => setState(() => _showPhraseList = true),
                  icon: _showPhraseList
                      ? Icons.add_rounded
                      : Icons.tune_rounded,
                ),
                const Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 6),
                      Text(
                        'المسبحة الإلكترونية',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      SizedBox(
                        width: 120,
                        height: 12,
                        child: CustomPaint(
                          painter: _TasbeehGoldDividerPainter(),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showPhraseList)
                  _buildHeaderActionButton(
                    tooltip: 'العودة للتسبيح',
                    onPressed: () => setState(() => _showPhraseList = false),
                    icon: Icons.arrow_forward_rounded,
                  )
                else
                  const SizedBox(width: 44),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActionButton({
    required String tooltip,
    required VoidCallback onPressed,
    required IconData icon,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF143426).withValues(alpha: 0.85),
          border: Border.all(
            color: AppColors.goldLight.withValues(alpha: 0.8),
            width: 1.4,
          ),
        ),
        child: Icon(
          icon,
          color: AppColors.goldLight,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildCounterView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF193E2F),
                  Color(0xFF0E251B),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.goldPrimary.withValues(alpha: 0.7),
                width: 1.2,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: phrase,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.goldLight,
                  size: 26,
                ),
                dropdownColor: const Color(0xFF132E22),
                style: const TextStyle(color: Colors.white),
                items: phrases
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        alignment: Alignment.centerRight,
                        child: Text(
                          e,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => phrase = v);
                    _save();
                  }
                },
                selectedItemBuilder: (context) => phrases
                    .map(
                      (e) => Align(
                        alignment: Alignment.centerRight,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'اختر الذكر',
                              style: TextStyle(
                                color: AppColors.goldLight.withValues(alpha: 0.85),
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              e,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 62,
            width: double.infinity,
            child: CustomPaint(
              painter: _PhraseCartouchePainter(),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(
                    phrase,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 274,
            height: 274,
            child: CustomPaint(
              painter: _TasbeehRingPainter(),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 62,
                        height: 1.05,
                        fontWeight: FontWeight.bold,
                        color: AppColors.goldLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'الهدف: $target',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.track_changes_rounded,
                          color: AppColors.goldLight,
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'الدورة الحالية: ${completedCycles + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.refresh_rounded,
                          color: AppColors.goldLight,
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 48,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF1F4B38),
                              Color(0xFF0E251B),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.85),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.goldPrimary.withValues(alpha: 0.25),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: _incrementTasbeeh,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.touch_app_rounded,
                                    color: AppColors.goldLight,
                                    size: 24,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'اضغط للتسبيح',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhraseListView() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      itemCount: phrases.length,
      itemBuilder: (context, index) {
        final item = phrases[index];
        final isSelected = item == phrase;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: isSelected
                  ? [
                      const Color(0xFF23533E),
                      const Color(0xFF143426),
                    ]
                  : [
                      const Color(0xFF183A2C),
                      const Color(0xFF0E251B),
                    ],
            ),
            border: Border.all(
              color: isSelected
                  ? AppColors.goldLight
                  : AppColors.goldPrimary.withValues(alpha: 0.65),
              width: isSelected ? 1.5 : 1.1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: _MosqueWatermarkPainter(),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                onTap: () {
                  setState(() {
                    phrase = item;
                    _showPhraseList = false;
                  });
                  _save();
                },
                title: Text(
                  item,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                leading: const Icon(
                  Icons.toll_rounded,
                  color: AppColors.goldLight,
                  size: 26,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomActionRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: _buildGoldPillButton(
              label: 'إعادة ضبط',
              icon: Icons.refresh_rounded,
              onPressed: _resetCounter,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildGoldPillButton(
              label: 'تغيير الهدف',
              icon: Icons.flag_outlined,
              onPressed: _changeTarget,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoldPillButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF193D2E),
            Color(0xFF0D231A),
          ],
        ),
        border: Border.all(
          color: AppColors.goldLight.withValues(alpha: 0.8),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                icon,
                color: AppColors.goldLight,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _TasbeehHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgGlow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, size.height * 0.55),
        size.width * 0.65,
        [
          const Color(0xFF2F7A53).withValues(alpha: 0.45),
          Colors.transparent,
        ],
      );
    canvas.drawRect(Offset.zero & size, bgGlow);

    // الهلال الذهبي
    final crescentCenter = Offset(size.width * 0.78, 52);
    canvas.drawCircle(
      crescentCenter,
      14,
      Paint()..color = AppColors.goldLight.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      crescentCenter.translate(5, -2),
      12.5,
      Paint()..color = const Color(0xFF122C21),
    );

    // مشهد المسجد والقباب والمآذن
    final domePaint = Paint()
      ..color = const Color(0xFF091B13).withValues(alpha: 0.82);
    final midX = size.width * 0.5;
    final baseY = size.height;

    canvas.drawRect(
      Rect.fromLTWH(midX - 88, baseY - 46, 176, 46),
      domePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(midX, baseY - 46),
        width: 82,
        height: 68,
      ),
      math.pi,
      math.pi,
      true,
      domePaint,
    );

    for (final offset in [-68.0, 68.0]) {
      canvas.drawRect(
        Rect.fromLTWH(midX + offset - 5, baseY - 92, 10, 92),
        domePaint,
      );
      final spire = Path()
        ..moveTo(midX + offset - 7, baseY - 92)
        ..lineTo(midX + offset, baseY - 108)
        ..lineTo(midX + offset + 7, baseY - 92)
        ..close();
      canvas.drawPath(spire, domePaint);
    }

    // القنديلان الجانبيان
    _drawLantern(canvas, Offset(24, 58));
    _drawLantern(canvas, Offset(size.width - 24, 58));
  }

  void _drawLantern(Canvas canvas, Offset top) {
    final stroke = Paint()
      ..color = AppColors.goldLight.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final fill = Paint()
      ..color = AppColors.goldLight.withValues(alpha: 0.25);

    canvas.drawLine(Offset(top.dx, 0), top, stroke);
    final body = Rect.fromCenter(
      center: Offset(top.dx, top.dy + 18),
      width: 16,
      height: 28,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(6)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(6)),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TasbeehGoldDividerPainter extends CustomPainter {
  const _TasbeehGoldDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final midX = size.width / 2;
    final line = Paint()
      ..color = AppColors.goldLight.withValues(alpha: 0.85)
      ..strokeWidth = 1.2;

    canvas.drawLine(Offset(8, midY), Offset(midX - 9, midY), line);
    canvas.drawLine(Offset(midX + 9, midY), Offset(size.width - 8, midY), line);

    final diamond = Path()
      ..moveTo(midX, midY - 4)
      ..lineTo(midX + 5, midY)
      ..lineTo(midX, midY + 4)
      ..lineTo(midX - 5, midY)
      ..close();
    canvas.drawPath(diamond, Paint()..color = AppColors.goldLight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhraseCartouchePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 4, size.width - 20, size.height - 8),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 62),
          const [Color(0xFF1B4332), Color(0xFF0E251B)],
        ),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.goldLight.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TasbeehRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;

    final glowPaint = Paint()
      ..color = AppColors.goldPrimary.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(center, radius, glowPaint);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFF122C21).withValues(alpha: 0.92)
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.goldLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    canvas.drawCircle(
      center,
      radius - 7,
      Paint()
        ..color = AppColors.goldPrimary.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MosqueWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.goldPrimary.withValues(alpha: 0.08);
    final domeCenter = Offset(size.width * 0.2, size.height);
    canvas.drawArc(
      Rect.fromCenter(center: domeCenter, width: 70, height: 64),
      math.pi,
      math.pi,
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
