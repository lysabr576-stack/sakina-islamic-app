import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/azan_service.dart';

class AzanSettingsScreen extends StatefulWidget {
  final VoidCallback? onConfigChanged;

  const AzanSettingsScreen({super.key, this.onConfigChanged});

  @override
  State<AzanSettingsScreen> createState() => _AzanSettingsScreenState();
}

class _AzanSettingsScreenState extends State<AzanSettingsScreen> {
  static const Color bgDark = Color(0xFF0A1E15);
  static const Color cardTop = Color(0xFF1F4737);
  static const Color cardBottom = Color(0xFF122B20);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE8CE82);

  AzanConfig _config = AzanConfig.initial();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    AzanService.instance.stopAzan();
    super.dispose();
  }

  Future<void> _load() async {
    await AzanService.instance.init();
    if (!mounted) return;
    setState(() {
      _config = AzanService.instance.configNotifier.value;
      _loading = false;
    });
  }

  Future<void> _update(AzanConfig next) async {
    setState(() => _config = next);
    await AzanService.instance.saveConfig(next);
    widget.onConfigChanged?.call();
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cardTop, cardBottom],
        ),
        border: Border.all(color: gold.withValues(alpha: 0.50), width: 1.2),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bgDark,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D261B),
          foregroundColor: goldBright,
          title: Text(
            'إعدادات المؤذن والأذان',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            ValueListenableBuilder<bool>(
              valueListenable: AzanService.instance.isPlayingNotifier,
              builder: (_, playing, __) {
                if (!playing) return const SizedBox.shrink();
                return IconButton(
                  tooltip: 'إيقاف الصوت',
                  icon: const Icon(Icons.stop_circle_outlined, color: goldBright),
                  onPressed: () => AzanService.instance.stopAzan(),
                );
              },
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: goldBright))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: _cardDecoration(),
                    child: SwitchListTile(
                      value: _config.autoAzanEnabled,
                      activeThumbColor: goldBright,
                      activeTrackColor: gold.withValues(alpha: 0.45),
                      title: Text(
                        'تشغيل الأذان التلقائي',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'يربط التنبيه تلقائيًا بمواقيت الصلاة الحالية في التطبيق',
                        style: GoogleFonts.cairo(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      onChanged: (v) =>
                          _update(_config.copyWith(autoAzanEnabled: v)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'المؤذن الافتراضي للصلوات',
                          style: GoogleFonts.cairo(
                            color: goldBright,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _config.defaultMuezzinId,
                          dropdownColor: cardBottom,
                          style: GoogleFonts.cairo(color: Colors.white),
                          decoration: InputDecoration(
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: gold.withValues(alpha: 0.45),
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          items: AzanService.muezzins
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(m.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            _update(_config.copyWith(defaultMuezzinId: val));
                          },
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: goldBright,
                              side: BorderSide(color: gold.withValues(alpha: 0.6)),
                            ),
                            onPressed: () => AzanService.instance
                                .previewMuezzin(_config.defaultMuezzinId),
                            icon: const Icon(Icons.volume_up_rounded, size: 18),
                            label: Text(
                              'معاينة الصوت',
                              style: GoogleFonts.cairo(fontSize: 12.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _config.useSeparateFajrMuezzin,
                          activeThumbColor: goldBright,
                          activeTrackColor: gold.withValues(alpha: 0.45),
                          title: Text(
                            'أذان الفجر بصوت مستقل',
                            style: GoogleFonts.cairo(
                              color: goldBright,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'تحديد مؤذن مختلف لصلاة الفجر',
                            style: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          onChanged: (v) => _update(
                            _config.copyWith(useSeparateFajrMuezzin: v),
                          ),
                        ),
                        if (_config.useSeparateFajrMuezzin) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _config.fajrMuezzinId,
                            dropdownColor: cardBottom,
                            style: GoogleFonts.cairo(color: Colors.white),
                            decoration: InputDecoration(
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: gold.withValues(alpha: 0.45),
                                ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            items: AzanService.muezzins
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m.id,
                                    child: Text(m.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              _update(_config.copyWith(fajrMuezzinId: val));
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'مستوى صوت الأذان',
                              style: GoogleFonts.cairo(
                                color: goldBright,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${(_config.volume * 100).round()}%',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _config.volume,
                          activeColor: goldBright,
                          inactiveColor: Colors.white24,
                          onChanged: (v) =>
                              _update(_config.copyWith(volume: v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'تفعيل الأذان لكل صلاة',
                          style: GoogleFonts.cairo(
                            color: goldBright,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...AzanService.prayerArabicNames.entries.map((entry) {
                          final key = entry.key;
                          final label = entry.value;
                          final enabled = _config.enabledPrayers[key] ?? true;

                          return SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: enabled,
                            activeThumbColor: goldBright,
                            activeTrackColor: gold.withValues(alpha: 0.45),
                            title: Text(
                              'صلاة $label',
                              style: GoogleFonts.cairo(color: Colors.white),
                            ),
                            onChanged: (val) {
                              final updatedMap = Map<String, bool>.from(
                                _config.enabledPrayers,
                              )..[key] = val;
                              _update(
                                _config.copyWith(enabledPrayers: updatedMap),
                              );
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
