import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/screens/azan_permissions_sheet.dart';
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

  AzanGlobalConfig _config = AzanGlobalConfig.initial();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    AzanService.instance.stopAudio();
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

  Future<void> _update(AzanGlobalConfig next) async {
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
    final azanOptions =
        AzanService.globalAudios.where((a) => a.supportsAzan).toList();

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
                  onPressed: () => AzanService.instance.stopAudio(),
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
                  AzanPermissionsBanner(enabled: _config.autoAzanEnabled),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: _cardDecoration(),
                    child: Column(
                      children: [
                        SwitchListTile(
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
                          onChanged: (v) async {
                            if (v && !await ensureAzanPermissions(context)) {
                              return;
                            }
                            if (!mounted) return;
                            await _update(_config.copyWith(autoAzanEnabled: v));
                          },
                        ),
                        const Divider(color: Colors.white12),
                        SwitchListTile(
                          value: _config.showCountdownTimer,
                          activeThumbColor: goldBright,
                          activeTrackColor: gold.withValues(alpha: 0.45),
                          title: Text(
                            'إشعار العد التنازلي الدائم',
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'إظهار أو إخفاء إشعار الوقت المتبقي على الصلاة القادمة',
                            style: GoogleFonts.cairo(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          onChanged: (v) async {
                            await AzanService.instance
                                .setCountdownTimerVisible(v);
                            if (!mounted) return;
                            setState(() {
                              _config =
                                  AzanService.instance.configNotifier.value;
                            });
                            widget.onConfigChanged?.call();
                          },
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
                          'المؤذن الافتراضي للصلوات',
                          style: GoogleFonts.cairo(
                            color: goldBright,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: _config.defaultAzanId,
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
                          items: azanOptions
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            _update(_config.copyWith(defaultAzanId: val));
                          },
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: goldBright,
                              side: BorderSide(
                                color: gold.withValues(alpha: 0.6),
                              ),
                            ),
                            onPressed: () => AzanService.instance
                                .previewAudio(_config.defaultAzanId),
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
                          value: _config.useSeparateFajrAzan,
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
                            _config.copyWith(useSeparateFajrAzan: v),
                          ),
                        ),
                        if (_config.useSeparateFajrAzan) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _config.fajrAzanId,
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
                            items: azanOptions
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m.id,
                                    child: Text(
                                      m.title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              _update(_config.copyWith(fajrAzanId: val));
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
                          final rule = _config.prayerRules[key] ??
                              const PrayerCustomRule(
                                azanEnabled: true,
                                iqamahEnabled: true,
                                iqamahDelayMinutes: 15,
                              );

                          return SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: rule.azanEnabled,
                            activeThumbColor: goldBright,
                            activeTrackColor: gold.withValues(alpha: 0.45),
                            title: Text(
                              'صلاة $label',
                              style: GoogleFonts.cairo(color: Colors.white),
                            ),
                            onChanged: (val) {
                              final updatedRules =
                                  Map<String, PrayerCustomRule>.from(
                                _config.prayerRules,
                              )..[key] = rule.copyWith(azanEnabled: val);
                              _update(
                                _config.copyWith(prayerRules: updatedRules),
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
