import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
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
  static const Color bgTop = Color(0xFF143B2C);
  static const Color bgBottom = Color(0xFF071A12);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE8CE82);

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
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [bgTop, bgBottom],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'سكينة',
                        style: GoogleFonts.cairo(
                          color: goldBright,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        tooltip: 'إغلاق',
                        onPressed: _stopAndClose,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: gold.withValues(alpha: 0.14),
                          border: Border.all(
                            color: goldBright.withValues(alpha: 0.75),
                            width: 1.6,
                          ),
                        ),
                        child: const Icon(
                          Icons.mosque_rounded,
                          color: goldBright,
                          size: 46,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'حان الآن وقت $kindLabel',
                        style: GoogleFonts.cairo(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'صلاة $prayerLabel',
                        style: GoogleFonts.cairo(
                          color: goldBright,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _selectedAudio.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_selectedAudio.region} · ${_selectedAudio.styleTag}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          color: goldBright.withValues(alpha: 0.88),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: goldBright,
                            foregroundColor: bgBottom,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _stopAndClose,
                          icon: const Icon(Icons.stop_circle_rounded),
                          label: Text(
                            'إيقاف الصوت وإغلاق',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
