import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen>
    with SingleTickerProviderStateMixin {
  static const String _bgAssetPath = 'assets/images/adhkar_bg.png';

  int _counter = 10;
  int _target = 33;
  int _round = 1;

  final List<String> _azkarList = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'لا حول ولا قوة إلا بالله',
    'اللهم صلِّ وسلم على نبينا محمد',
  ];
  int _currentZekrIndex = 0;

  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  static const Color bgDarkGreen = Color(0xFF0E2920);
  static const Color bgMidGreen = Color(0xFF163D30);
  static const Color goldLight = Color(0xFFF3D58D);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color cardFill = Color(0xFF14352A);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _incrementCounter() {
    HapticFeedback.lightImpact();
    _pulseController.forward().then((_) => _pulseController.reverse());

    setState(() {
      _counter++;
      if (_counter > _target) {
        HapticFeedback.heavyImpact();
        _counter = 1;
        _round++;
      }
    });
  }

  void _resetCounter() {
    HapticFeedback.mediumImpact();
    setState(() {
      _counter = 0;
      _round = 1;
    });
  }

  void _selectZekrAt(int index) {
    setState(() {
      _currentZekrIndex = index % _azkarList.length;
      _counter = 0;
      _round = 1;
    });
  }

  void _nextZekr() {
    _selectZekrAt(_currentZekrIndex + 1);
  }

  void _showZekrPickerSheet() {
    final customController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgDarkGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: goldPrimary, width: 1.1),
      ),
      builder: (sheetContext) {
        return Directionality(
          textDirection: AppLang.dir,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: goldLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'اختر الذكر للتسبيح',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: goldLight,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.42,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _azkarList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final zekr = _azkarList[index];
                      final isSelected = index == _currentZekrIndex;

                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          _selectZekrAt(index);
                          Navigator.pop(sheetContext);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: isSelected
                                ? goldPrimary.withValues(alpha: 0.22)
                                : cardFill.withValues(alpha: 0.85),
                            border: Border.all(
                              color: isSelected
                                  ? goldLight
                                  : goldPrimary.withValues(alpha: 0.35),
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  zekr,
                                  textAlign: TextAlign.right,
                                  style: GoogleFonts.amiri(
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? goldLight : Colors.white,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: goldLight,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customController,
                        style: GoogleFonts.cairo(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: tr('أضف ذكرًا مخصصًا...'),
                          hintStyle: GoogleFonts.cairo(
                            color: Colors.white54,
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: cardFill,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: goldPrimary.withValues(alpha: 0.45),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: goldLight),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goldPrimary,
                        foregroundColor: bgDarkGreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        final text = customController.text.trim();
                        if (text.isEmpty) return;
                        setState(() {
                          _azkarList.add(text);
                          _currentZekrIndex = _azkarList.length - 1;
                          _counter = 0;
                          _round = 1;
                        });
                        Navigator.pop(sheetContext);
                      },
                      child: Text(
                        'إضافة',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() => customController.dispose());
  }

  void _showTargetDialog() {
    final targets = [33, 99, 100, 500, 1000];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: bgDarkGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: goldPrimary, width: 1),
      ),
      builder: (context) {
        return Directionality(
          textDirection: AppLang.dir,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'اختر الهدف المطلوب',
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: goldLight,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: targets.map((t) {
                    final isSelected = _target == t;
                    return ChoiceChip(
                      label: Text(
                        '$t',
                        style: GoogleFonts.cairo(
                          color: isSelected ? bgDarkGreen : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: goldPrimary,
                      backgroundColor: cardFill,
                      side: const BorderSide(color: goldPrimary),
                      onSelected: (_) {
                        setState(() {
                          _target = t;
                          _counter = 0;
                          _round = 1;
                        });
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double progress = (_counter / _target).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: bgDarkGreen,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              _bgAssetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.35),
                    radius: 1.1,
                    colors: [
                      Color(0xFF215241),
                      bgMidGreen,
                      bgDarkGreen,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              color: bgDarkGreen.withValues(alpha: 0.35),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                _buildHeader(),
                const SizedBox(height: 24),
                _buildZekrCard(),
                const Spacer(),
                _buildTasbeehRing(progress),
                const Spacer(),
                _buildActionButtons(),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildTopIconButton(Icons.tune_rounded, onTap: _showTargetDialog),
          Row(
            children: [
              Text(
                'المسبحة الإلكترونية',
                style: GoogleFonts.cairo(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: const [
                    Shadow(
                      color: Colors.black45,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.nightlight_round,
                color: goldLight.withValues(alpha: 0.9),
                size: 24,
              ),
            ],
          ),
          _buildTopIconButton(Icons.list_alt_rounded, onTap: _showZekrPickerSheet),
        ],
      ),
    );
  }

  Widget _buildTopIconButton(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: cardFill.withValues(alpha: 0.80),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: goldPrimary.withValues(alpha: 0.55),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: goldLight, size: 20),
      ),
    );
  }

  Widget _buildZekrCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF285847).withValues(alpha: 0.92),
            const Color(0xFF183B2E).withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: goldPrimary.withValues(alpha: 0.78),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              onTap: _showZekrPickerSheet,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: goldLight,
                  size: 24,
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: _showZekrPickerSheet,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    _azkarList[_currentZekrIndex],
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: _resetCounter,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.replay_rounded,
                  color: goldLight,
                  size: 21,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildTasbeehRing(double progress) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: _incrementCounter,
        child: Container(
          width: 285,
          height: 285,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: goldPrimary.withValues(alpha: 0.18),
                blurRadius: 32,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(285, 285),
                painter: OrnateRingPainter(
                  progress: progress,
                  goldLight: goldLight,
                  goldPrimary: goldPrimary,
                  bgFill: const Color(0xFF133328),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [goldLight, goldPrimary],
                    ).createShader(bounds),
                    child: Text(
                      '$_counter',
                      style: GoogleFonts.cairo(
                        fontSize: 60,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'الهدف: $_target',
                        style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.track_changes,
                        color: goldLight,
                        size: 17,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'الدورة الحالية: $_round',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.refresh_rounded,
                        color: goldLight,
                        size: 17,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFE5C46B),
                          Color(0xFFB58E36),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: goldLight, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'اضغط للتسبيح',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildPillButton(
              label: tr('إعادة ضبط'),
              icon: Icons.refresh_rounded,
              onTap: _resetCounter,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _buildPillButton(
              label: tr('تغيير الهدف'),
              icon: Icons.flag_outlined,
              onTap: _showTargetDialog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF234B3D),
              Color(0xFF143127),
            ],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: goldPrimary.withValues(alpha: 0.75),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: goldLight, size: 20),
          ],
        ),
      ),
    );
  }
}

class OrnateRingPainter extends CustomPainter {
  final double progress;
  final Color goldLight;
  final Color goldPrimary;
  final Color bgFill;

  OrnateRingPainter({
    required this.progress,
    required this.goldLight,
    required this.goldPrimary,
    required this.bgFill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 4;
    final innerRadius = outerRadius - 22;

    final fillPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF1C4637),
          bgFill,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius));
    canvas.drawCircle(center, outerRadius, fillPaint);

    final ornamentPaint = Paint()
      ..color = goldPrimary.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const int petals = 24;
    for (int i = 0; i < petals; i++) {
      final angle = (2 * math.pi / petals) * i;
      final midRadius = (outerRadius + innerRadius) / 2;
      final petalCenter = Offset(
        center.dx + midRadius * math.cos(angle),
        center.dy + midRadius * math.sin(angle),
      );
      canvas.drawCircle(petalCenter, 8.5, ornamentPaint);
    }

    final innerBorderPaint = Paint()
      ..color = goldPrimary.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, innerRadius, innerBorderPaint);

    final outerBorderPaint = Paint()
      ..color = goldPrimary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, outerRadius, outerBorderPaint);

    final progressPaint = Paint()
      ..shader = SweepGradient(
        colors: [goldPrimary, goldLight, goldPrimary],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.5;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant OrnateRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
