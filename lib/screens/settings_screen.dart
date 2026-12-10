import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/screens/azan_customization_screen.dart';
import 'package:sakina/services/azan_service.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onAzanConfigUpdated;

  const SettingsScreen({super.key, this.onAzanConfigUpdated});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color bgDark = Color(0xFF0A1E15);
  static const Color cardTop = Color(0xFF1F4737);
  static const Color cardBottom = Color(0xFF122B20);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE8CE82);

  @override
  void initState() {
    super.initState();
    AzanService.instance.init();
  }

  Future<void> _openAzanCustomization() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AzanCustomizationScreen(
          onConfigChanged: widget.onAzanConfigUpdated,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
    widget.onAzanConfigUpdated?.call();
  }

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
            'الإعدادات',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ValueListenableBuilder<AzanGlobalConfig>(
              valueListenable: AzanService.instance.configNotifier,
              builder: (_, cfg, __) {
                final activeAzan = AzanService.globalAudios.firstWhere(
                  (a) => a.id == cfg.defaultAzanId,
                  orElse: () => AzanService.globalAudios.first,
                );
                final statusText = cfg.autoAzanEnabled
                    ? 'الأذان التلقائي مفعّل · ${activeAzan.title}'
                    : 'الأذان التلقائي متوقف';

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [cardTop, cardBottom],
                    ),
                    border: Border.all(
                      color: gold.withValues(alpha: 0.52),
                      width: 1.2,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: goldBright.withValues(alpha: 0.55),
                        ),
                      ),
                      child: const Icon(
                        Icons.mosque_rounded,
                        color: goldBright,
                      ),
                    ),
                    title: Text(
                      'المؤذن والأذان والإقامة',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      statusText,
                      style: GoogleFonts.cairo(
                        color: goldBright.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_left_rounded,
                      color: goldBright,
                    ),
                    onTap: _openAzanCustomization,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
