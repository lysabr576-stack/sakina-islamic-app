import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/azan_service.dart';

class AzanFullScreen extends StatefulWidget {
  final String prayerKey;
  final RecitationKind kind;

  /// true عندما يشغّل النظام الصوت (خدمة أندرويد) فلا نشغّله هنا.
  final bool externalPlayback;

  const AzanFullScreen({
    super.key,
    required this.prayerKey,
    required this.kind,
    this.externalPlayback = false,
  });

  @override
  State<AzanFullScreen> createState() => _AzanFullScreenState();
}

class _AzanFullScreenState extends State<AzanFullScreen> {
  static const Color darkGreen = Color(0xFF0D3B27);
  static const Color skyTop = Color(0xFFA2B2AE);
  static const Color skyMid = Color(0xFFE9D9B8);

  late final GlobalAudioOption _selectedAudio;

  @override
  void initState() {
    super.initState();
    _selectedAudio =
        AzanService.instance.resolveAudioFor(widget.prayerKey, widget.kind);
    if (!widget.externalPlayback &&
        !AzanService.instance
            .nativeAudioHandles(widget.prayerKey, widget.kind)) {
      _startPlaybackIfNeeded();
    } else {
      // الصوت يفترض أن يشغّله النظام. إن لم يبدأ خلال ثوانٍ (فشلت الخدمة
      // الأصلية لأي سبب) نشغّله من هنا حتى لا يمر الأذان بصمت.
      _fallbackTimer = Timer(const Duration(seconds: 4), () async {
        if (!mounted || _stopped) return;
        final nativePlaying =
            await AzanService.instance.isNativeAdhanPlaying();
        if (!nativePlaying && !_stopped && mounted) {
          await _startPlaybackIfNeeded();
        }
      });
    }
  }

  Timer? _fallbackTimer;
  bool _stopped = false;

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    super.dispose();
  }

  Future<void> _startPlaybackIfNeeded() async {
    if (await AzanService.instance.isNativeAdhanPlaying()) return;
    if (AzanService.instance.activeAudioIdNotifier.value != _selectedAudio.id ||
        !AzanService.instance.isPlayingNotifier.value) {
      await AzanService.instance.playAudioOption(_selectedAudio);
    }
  }

  Future<void> _stopAndClose() async {
    _stopped = true;
    _fallbackTimer?.cancel();
    await AzanService.instance.stopAudio();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final prayerLabel =
        AzanService.prayerArabicNames[widget.prayerKey] ?? widget.prayerKey;
    final kindLabel = widget.kind == RecitationKind.azan ? 'أذان' : 'إقامة';

    return Directionality(
      textDirection: AppLang.dir,
      child: Scaffold(
        backgroundColor: darkGreen,
        body: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            final photoH = w * 425 / 841 * 1.45;
            final cardTop = h * 0.34;
            final cardH = h * 0.47;
            return Stack(
              fit: StackFit.expand,
              children: [
                // سماء الخلفية (تمتد فوق الصورة بنفس لونها العلوي)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [skyTop, skyMid, darkGreen],
                      stops: [0.0, 0.34, 0.62],
                    ),
                  ),
                ),
                Positioned(
                  top: cardTop - photoH + 70,
                  left: 0,
                  right: 0,
                  height: photoH,
                  child: ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black,
                        Colors.black,
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.22, 0.68, 1.0],
                    ).createShader(r),
                    blendMode: BlendMode.dstIn,
                    child: Image.asset(
                      'assets/images/azan_bg.jpg',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                // الموجة الخضراء السفلية مع الخط الذهبي
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: h - (cardTop + cardH * 0.86),
                  child: CustomPaint(painter: _WavePainter()),
                ),
                // البطاقة المقوّسة
                Positioned(
                  top: cardTop,
                  left: 10,
                  right: 10,
                  height: cardH,
                  child: CustomPaint(
                    painter: _ArchCardPainter(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 58, 20, 12),
                      child: Column(
                        children: [
                          const Icon(Icons.mosque_rounded,
                              color: darkGreen, size: 64),
                          const SizedBox(height: 12),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.kind == RecitationKind.iqamah
                                  ? AzanService.iqamahPhrase
                                  : 'حان الآن وقت $kindLabel',
                              style: GoogleFonts.cairo(
                                color: darkGreen,
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            'صلاة $prayerLabel',
                            style: GoogleFonts.cairo(
                              color: darkGreen,
                              fontSize: 44,
                              height: 1.25,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const _GoldDivider(),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E0CC),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    color: darkGreen, size: 22),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _selectedAudio.title,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      color: darkGreen,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '${_selectedAudio.region} · أذان : ${_selectedAudio.styleTag}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              color: darkGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // الشعار العلوي
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3EEDF).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Text(
                          'سكينة',
                          style: GoogleFonts.cairo(
                            color: darkGreen,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // زر الإيقاف
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 28),
                      child: GestureDetector(
                        onTap: _stopAndClose,
                        child: Container(
                          height: 62,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(31),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF1DB95), Color(0xFFD9B766)],
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.volume_up_rounded,
                                  color: darkGreen, size: 32),
                              const SizedBox(width: 12),
                              Text(
                                'إيقاف الصوت وإغلاق',
                                style: GoogleFonts.cairo(
                                  color: darkGreen,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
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
            );
          },
        ),
      ),
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(color: Color(0xFFC9A24D), thickness: 1.4, height: 1),
    );
    return Row(
      children: [
        line,
        const SizedBox(width: 6),
        Transform.rotate(
          angle: 0.785398,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFC9A24D), width: 2),
            ),
          ),
        ),
        const SizedBox(width: 6),
        line,
      ],
    );
  }
}

Path _archPath(Size size) {
  final w = size.width;
  final h = size.height;
  final p = Path()..moveTo(0, h);
  p.lineTo(0, h * 0.30);
  // الكتف الأيسر ثم القمة المدببة في المنتصف
  p.cubicTo(0, h * 0.20, w * 0.10, h * 0.17, w * 0.20, h * 0.16);
  p.cubicTo(w * 0.34, h * 0.14, w * 0.38, h * 0.07, w * 0.50, 0);
  p.cubicTo(w * 0.62, h * 0.07, w * 0.66, h * 0.14, w * 0.80, h * 0.16);
  p.cubicTo(w * 0.90, h * 0.17, w, h * 0.20, w, h * 0.30);
  p.lineTo(w, h);
  p.close();
  return p;
}

class _ArchCardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _archPath(size);
    canvas.drawShadow(path, Colors.black54, 10, true);
    canvas.drawPath(path, Paint()..color = const Color(0xFFF3EEDF));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1DB95), Color(0xFFC9A24D), Color(0xFFF1DB95)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h * 0.10)
      ..cubicTo(w * 0.25, h * 0.40, w * 0.55, h * 0.30, w, h * 0.02)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14513A), Color(0xFF062417)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.10)
        ..cubicTo(w * 0.25, h * 0.40, w * 0.55, h * 0.30, w, h * 0.02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFD9B766),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
