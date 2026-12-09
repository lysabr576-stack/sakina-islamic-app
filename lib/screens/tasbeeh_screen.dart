import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const MasbahaApp());
}

class MasbahaApp extends StatelessWidget {
  const MasbahaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'المسبحة الإلكترونية',
      theme: ThemeData(
        brightness: Brightness.dark,
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MasbahaScreen(),
      ),
    );
  }
}

class MasbahaScreen extends StatefulWidget {
  const MasbahaScreen({super.key});

  @override
  State<MasbahaScreen> createState() => _MasbahaScreenState();
}

class _MasbahaScreenState extends State<MasbahaScreen>
    with SingleTickerProviderStateMixin {
  int _counter = 10;
  int _target = 33;
  int _round = 1;
  int _selectedNavIndex = 3;

  final List<String> _azkarList = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'لا حول ولا قوة إلا بالله',
  ];
  int _currentZekrIndex = 0;

  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  static const Color bgDarkGreen = Color(0xFF0E2920);
  static const Color bgMidGreen = Color(0xFF163D30);
  static const Color goldLight = Color(0xFFF3D58D);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldDark = Color(0xFF9E7B2F);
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

  void _nextZekr() {
    setState(() {
      _currentZekrIndex = (_currentZekrIndex + 1) % _azkarList.length;
      _counter = 0;
      _round = 1;
    });
  }

  void _showTargetDialog() {
    final targets = [33, 99, 100, 500, 1000];
    showModalBottomSheet(
      context: context,
      backgroundColor: bgDarkGreen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: goldPrimary, width: 1),
      ),
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'اختر الهدف المطلوب',
                  style: TextStyle(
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
                        style: TextStyle(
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
          Container(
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
            child: CustomPaint(
              painter: IslamicPatternPainter(),
              size: Size.infinite,
            ),
          ),
          Positioned(
            top: 85,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 155,
              child: CustomPaint(
                painter: MosqueSilhouettePainter(),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                _buildHeader(),
                const SizedBox(height: 115),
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
      bottomNavigationBar: _buildBottomNav(),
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
              const Text(
                'المسبحة الإلكترونية',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 2)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.nightlight_round,
                color: goldLight.withOpacity(0.9),
                size: 24,
              ),
            ],
          ),
          _buildTopIconButton(Icons.swap_vert_rounded, onTap: _nextZekr),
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
          color: cardFill.withOpacity(0.75),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: goldPrimary.withOpacity(0.5), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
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
    return GestureDetector(
      onTap: _nextZekr,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF285847).withOpacity(0.92),
              const Color(0xFF183B2E).withOpacity(0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: goldPrimary.withOpacity(0.75), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Icons.compare_arrows_rounded, color: goldLight, size: 22),
            Expanded(
              child: Text(
                _azkarList[_currentZekrIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            GestureDetector(
              onTap: _resetCounter,
              child: Icon(Icons.replay_rounded, color: goldLight, size: 22),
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
                color: goldPrimary.withOpacity(0.18),
                blurRadius: 32,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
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
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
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
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.track_changes, color: goldLight, size: 17),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'الدورة الحالية: $_round',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.refresh_rounded, color: goldLight, size: 17),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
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
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.touch_app_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'اضغط للتسبيح',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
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
              label: 'إعادة ضبط',
              icon: Icons.refresh_rounded,
              onTap: _resetCounter,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _buildPillButton(
              label: 'تغيير الهدف',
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
          border: Border.all(color: goldPrimary.withOpacity(0.75), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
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
              style: const TextStyle(
                fontSize: 16,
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

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.home_outlined, 'label': 'الرئيسية'},
      {'icon': Icons.menu_book_outlined, 'label': 'القرآن'},
      {'icon': Icons.wb_sunny_outlined, 'label': 'الأذكار'},
      {'icon': Icons.fingerprint_rounded, 'label': 'المسبحة'},
      {'icon': Icons.settings_outlined, 'label': 'الإعدادات'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B211A),
        border: Border(
          top: BorderSide(color: goldPrimary.withOpacity(0.25), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (index) {
            final isSelected = _selectedNavIndex == index;
            return GestureDetector(
              onTap: () => setState(() => _selectedNavIndex = index),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? goldPrimary.withOpacity(0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected
                          ? Border.all(color: goldPrimary.withOpacity(0.8), width: 1.2)
                          : null,
                    ),
                    child: Icon(
                      items[index]['icon'] as IconData,
                      color: isSelected ? goldLight : Colors.white70,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    items[index]['label'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? goldLight : Colors.white70,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
class IslamicPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD4AF37).withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double step = 75.0;
    for (double x = 0; x < size.width + step; x += step) {
      for (double y = 0; y < size.height + step; y += step) {
        _drawEightPointStar(canvas, Offset(x, y), 24, paint);
      }
    }
  }

  void _drawEightPointStar(Canvas canvas, Offset center, double radius, Paint paint) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final rect = Rect.fromCenter(center: Offset.zero, width: radius * 1.4, height: radius * 1.4);
    canvas.drawRect(rect, paint);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MosqueSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final starPaint = Paint()..color = const Color(0xFFF3D58D).withOpacity(0.75);
    final starPositions = [
      Offset(w * 0.18, h * 0.25),
      Offset(w * 0.25, h * 0.12),
      Offset(w * 0.36, h * 0.28),
      Offset(w * 0.65, h * 0.22),
      Offset(w * 0.78, h * 0.10),
      Offset(w * 0.86, h * 0.32),
    ];
    for (final pos in starPositions) {
      canvas.drawCircle(pos, 1.8, starPaint);
    }

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFF3D58D).withOpacity(0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.5, h * 0.45), radius: 95));
    canvas.drawCircle(Offset(w * 0.5, h * 0.45), 95, glowPaint);

    final mosquePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF2B634F),
          Color(0xFF102B22),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final path = Path();
    path.addRect(Rect.fromLTWH(w * 0.22, h * 0.58, w * 0.56, h * 0.42));
    path.addOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.52), width: 88, height: 82));
    path.addOval(Rect.fromCenter(center: Offset(w * 0.35, h * 0.60), width: 46, height: 42));
    path.addOval(Rect.fromCenter(center: Offset(w * 0.65, h * 0.60), width: 46, height: 42));
    path.addRect(Rect.fromLTWH(w * 0.26, h * 0.28, 12, h * 0.45));
    path.addRect(Rect.fromLTWH(w * 0.74 - 12, h * 0.28, 12, h * 0.45));

    canvas.drawPath(path, mosquePaint);

    final windowPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF3D58D), Color(0xFF9E7B2F)],
      ).createShader(Rect.fromLTWH(0, h * 0.5, w, h * 0.5));

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.82), width: 28, height: 42),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      windowPaint,
    );

    for (int i = -1; i <= 1; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.35 + (i * 11), h * 0.80), width: 6, height: 18),
          const Radius.circular(3),
        ),
        windowPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.65 + (i * 11), h * 0.80), width: 6, height: 18),
          const Radius.circular(3),
        ),
        windowPaint,
      );
    }

    final crescentPaint = Paint()..color = const Color(0xFFF3D58D);
    canvas.drawLine(
      Offset(w * 0.5, h * 0.16),
      Offset(w * 0.5, h * 0.24),
      crescentPaint..strokeWidth = 1.8,
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.14), 4.5, crescentPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
      ..color = goldPrimary.withOpacity(0.32)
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
      ..color = goldPrimary.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, innerRadius, innerBorderPaint);

    final outerBorderPaint = Paint()
      ..color = goldPrimary.withOpacity(0.35)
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
