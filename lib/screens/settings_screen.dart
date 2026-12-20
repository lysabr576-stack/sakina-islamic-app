import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/main.dart';
import 'package:sakina/screens/azan_customization_screen.dart';
import 'package:sakina/screens/azan_settings_screen.dart';
import 'package:sakina/screens/islamic_content_screens.dart';
import 'package:sakina/services/azan_service.dart';
import 'package:sakina/services/content_service.dart';
import 'package:sakina/services/prayer_service.dart';
import 'package:sakina/widgets/adhkar_background.dart';
import 'package:sakina/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kAppVersion = '1.0.0';
const String kIssuesUrl =
    'https://github.com/lysabr576-stack/sakina-islamic-app/issues';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onAzanConfigUpdated;

  const SettingsScreen({super.key, this.onAzanConfigUpdated});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _remindPrayers = true;
  bool _remindMorning = true;

  @override
  void initState() {
    super.initState();
    AzanService.instance.init();
    () async {
      final p = await ReminderService.prayersEnabled();
      final m = await ReminderService.morningEnabled();
      if (mounted) {
        setState(() {
          _remindPrayers = p;
          _remindMorning = m;
        });
      }
    }();
  }
  static const Color bgDark = Color(0xFF0A1E15);
  static const Color cardTop = Color(0xFF1F4737);
  static const Color cardBottom = Color(0xFF122B20);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE8CE82);

  static const List<(String, double)> _fontSizes = [
    ('صغير', 0.9),
    ('متوسط', 1.0),
    ('كبير', 1.15),
    ('كبير جداً', 1.3),
  ];

  // ───────── تحديث إعدادات الأذان ─────────

  Future<void> _saveConfig(AzanGlobalConfig next) async {
    await AzanService.instance.saveConfig(next);
    widget.onAzanConfigUpdated?.call();
  }

  Future<void> _setSound(bool on) async {
    final cfg = AzanService.instance.configNotifier.value;
    final prefs = await SharedPreferences.getInstance();
    if (!on) {
      if (cfg.volume > 0) {
        await prefs.setDouble('sakina_prev_volume', cfg.volume);
      }
      await _saveConfig(cfg.copyWith(volume: 0.0));
    } else {
      final prev = prefs.getDouble('sakina_prev_volume') ?? 0.85;
      await _saveConfig(cfg.copyWith(volume: prev > 0 ? prev : 0.85));
    }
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

  void _push(Widget screen) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  // ───────── نوافذ ─────────

  Future<void> _pickSheet<T>({
    required String title,
    required List<(String, T, bool)> options,
    required T current,
    required ValueChanged<T> onPick,
    String? note,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBottom,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    color: goldBright,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                for (final o in options)
                  ListTile(
                    enabled: o.$3,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      o.$1,
                      style: GoogleFonts.cairo(
                        color: o.$3 ? Colors.white : Colors.white38,
                        fontSize: 15,
                      ),
                    ),
                    trailing: o.$2 == current
                        ? const Icon(Icons.check_circle_rounded,
                            color: goldBright)
                        : null,
                    onTap: o.$3
                        ? () {
                            Navigator.of(ctx).pop();
                            onPick(o.$2);
                          }
                        : null,
                  ),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      note,
                      style: GoogleFonts.cairo(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showText(String title, String body, {List<Widget>? actions}) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: cardBottom,
          title: Text(
            title,
            style: GoogleFonts.cairo(
              color: goldBright,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              body,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 13.5,
                height: 1.8,
              ),
            ),
          ),
          actions: [
            ...?actions,
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('حسناً', style: GoogleFonts.cairo(color: goldBright)),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg, style: GoogleFonts.cairo()),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _resetSettings() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: cardBottom,
          title: Text(
            'إعادة ضبط الإعدادات',
            style: GoogleFonts.cairo(color: goldBright, fontSize: 17),
          ),
          content: Text(
            'ستعود الإعدادات (المؤذن، الصوت، حجم الخط…) إلى قيمها الأصلية. لن تُحذف أذكارك ولا سجل صلواتك.',
            style: GoogleFonts.cairo(color: Colors.white, height: 1.7),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('إعادة الضبط',
                  style: GoogleFonts.cairo(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final app = SakinaApp.of(context);
    await app.setFontScale(1.0);
    await app.setDark(true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sakina_prev_volume');
    await _saveConfig(AzanGlobalConfig.initial());
    if (!mounted) return;
    setState(() {});
    _toast('تمت إعادة ضبط الإعدادات');
  }

  // ───────── البناء ─────────

  @override
  Widget build(BuildContext context) {
    final app = SakinaApp.of(context);
    final scaleName = _fontSizes
        .firstWhere(
          (e) => (e.$2 - app.fontScale).abs() < 0.01,
          orElse: () => _fontSizes[1],
        )
        .$1;

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bgDark,
        body: AdhkarBackground(
          child: ValueListenableBuilder<AzanGlobalConfig>(
          valueListenable: AzanService.instance.configNotifier,
          builder: (_, cfg, __) {
            final activeAzan = AzanService.globalAudios.firstWhere(
              (a) => a.id == cfg.defaultAzanId,
              orElse: () => AzanService.globalAudios.first,
            );
            final statusText = cfg.autoAzanEnabled
                ? 'الأذان التلقائي، مفعّل · ${activeAzan.title}'
                : 'الأذان التلقائي متوقف';

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                const _SettingsHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Card(
                        glow: false,
                        borderAlpha: 0.7,
                        children: [
                          _Row(
                            icon: Icons.mosque_rounded,
                            title: 'المؤذن والأذان والإقامة',
                            subtitle: statusText,
                            big: true,
                            onTap: _openAzanCustomization,
                          ),
                        ],
                      ),
                      const _SectionTitle('عام', Icons.settings_rounded),
                      _Card(children: [
                        _Row(
                          icon: Icons.language_rounded,
                          title: 'اللغة',
                          subtitle: 'العربية',
                          onTap: () => _pickSheet<String>(
                            title: 'اللغة',
                            current: 'ar',
                            options: const [
                              ('العربية', 'ar', true),
                              ('English (قريباً)', 'en', false),
                            ],
                            note: 'التطبيق متاح بالعربية حالياً.',
                            onPick: (_) {},
                          ),
                        ),
                        _Row(
                          icon: Icons.text_fields_rounded,
                          title: 'الخط وحجم النص',
                          subtitle: scaleName,
                          onTap: () => _pickSheet<double>(
                            title: 'حجم النص',
                            current: _fontSizes
                                .firstWhere(
                                  (e) => (e.$2 - app.fontScale).abs() < 0.01,
                                  orElse: () => _fontSizes[1],
                                )
                                .$2,
                            options: [
                              for (final f in _fontSizes) (f.$1, f.$2, true),
                            ],
                            onPick: (v) async {
                              await app.setFontScale(v);
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                        _SwitchRow(
                          icon: Icons.notifications_rounded,
                          title: 'إظهار الإشعارات',
                          value: cfg.showCountdownTimer,
                          onChanged: (v) async {
                            await AzanService.instance
                                .setCountdownTimerVisible(v);
                            widget.onAzanConfigUpdated?.call();
                          },
                        ),
                        _SwitchRow(
                          icon: Icons.volume_up_rounded,
                          title: 'تشغيل الصوت',
                          value: cfg.volume > 0,
                          onChanged: _setSound,
                        ),
                      ]),
                      const _SectionTitle(
                        'الأذان والتنبيهات',
                        Icons.notifications_active_rounded,
                      ),
                      _Card(children: [
                        _Row(
                          icon: Icons.access_time_rounded,
                          title: 'أوقات الأذان',
                          subtitle: 'حسب موقعك',
                          onTap: () => _push(const PrayerTimesSettingsScreen()),
                        ),
                        _Row(
                          icon: Icons.music_note_rounded,
                          title: 'تنبيهات الأذان',
                          subtitle: 'صوت + إشعار',
                          onTap: () => _push(AzanSettingsScreen(
                            onConfigChanged: widget.onAzanConfigUpdated,
                          )),
                        ),
                        _SwitchRow(
                          icon: Icons.mosque_outlined,
                          title: 'تنبيه عند دخول وقت الصلاة',
                          value: cfg.autoAzanEnabled,
                          onChanged: (v) =>
                              _saveConfig(cfg.copyWith(autoAzanEnabled: v)),
                        ),
                        _SwitchRow(
                          icon: Icons.favorite_outline_rounded,
                          title: 'تذكير بعد كل صلاة بفضلها',
                          value: _remindPrayers,
                          onChanged: (v) async {
                            setState(() => _remindPrayers = v);
                            await ReminderService.setPrayersEnabled(v);
                            await AzanService.instance.rescheduleReminders();
                          },
                        ),
                        _SwitchRow(
                          icon: Icons.wb_sunny_outlined,
                          title: 'أذكار الصباح كل يوم',
                          value: _remindMorning,
                          onChanged: (v) async {
                            setState(() => _remindMorning = v);
                            await ReminderService.setMorningEnabled(v);
                            await AzanService.instance.rescheduleReminders();
                          },
                        ),
                      ]),
                      const _SectionTitle(
                        'محتوى إسلامي',
                        Icons.menu_book_rounded,
                        highlighted: true,
                      ),
                      _Card(glow: true, children: [
                        _Row(
                          icon: Icons.auto_stories_rounded,
                          title: 'قصص السيرة',
                          subtitle: 'قصص نبوية مؤثرة',
                          onTap: () => _push(const SeerahScreen()),
                        ),
                        _Row(
                          icon: Icons.description_rounded,
                          title: 'الأحاديث النبوية',
                          subtitle: 'أحاديث صحيحة مختارة',
                          onTap: () => _push(const HadithBooksScreen()),
                        ),
                        _Row(
                          icon: Icons.menu_book_rounded,
                          title: 'التفسير',
                          subtitle: 'تفسير مبسط للقرآن الكريم',
                          onTap: () => _push(const TafsirScreen()),
                        ),
                        _Row(
                          icon: Icons.groups_rounded,
                          title: 'قصص الصحابة والتابعين',
                          subtitle: 'سير أعلام الصحابة والتابعين',
                          onTap: () => _push(const SeerahScreen(
                            onlyEras: [
                              SeerahRepo.eraSahaba,
                              SeerahRepo.eraTabiun,
                            ],
                            title: 'قصص الصحابة والتابعين',
                          )),
                        ),
                      ]),
                      const _SectionTitle(
                        'الخصوصية والأمان',
                        Icons.verified_user_rounded,
                      ),
                      _Card(children: [
                        _Row(
                          icon: Icons.lock_rounded,
                          title: 'سياسة الخصوصية',
                          onTap: () => _showText('سياسة الخصوصية', _privacyText),
                        ),
                        _Row(
                          icon: Icons.share_rounded,
                          title: 'مشاركة البيانات',
                          subtitle: 'معطّلة',
                          onTap: () => _showText(
                            'مشاركة البيانات',
                            'مشاركة البيانات معطّلة دائماً: التطبيق لا يرسل أي بيانات عنك إلى أي جهة، ولا يستخدم إعلانات ولا أدوات تتبّع.',
                          ),
                        ),
                      ]),
                      const _SectionTitle(
                        'حول التطبيق',
                        Icons.info_rounded,
                      ),
                      _Card(children: [
                        _Row(
                          icon: Icons.mosque_rounded,
                          title: 'حول التطبيق',
                          subtitle: 'الإصدار $kAppVersion',
                          onTap: () => _showText(
                            'سكينة · الإصدار $kAppVersion',
                            'تطبيق سكينة: مواقيت الصلاة والأذان، القرآن الكريم، الأذكار، المسبحة، القبلة، والمحتوى الإسلامي.\n\n'
                            'مصادر المحتوى الأونلاين:\n'
                            '• الأحاديث: مشروع hadith-api (fawazahmed0)\n'
                            '• التفسير: مشروع tafsir_api (spa5k)\n'
                            '• السيرة: ويكيبيديا العربية (CC BY-SA)\n'
                            '• مكتبة الأذان: أرشيف الإنترنت (archive.org)',
                          ),
                        ),
                        _Row(
                          icon: Icons.mail_rounded,
                          title: 'تواصل معنا',
                          onTap: () => _showText(
                            'تواصل معنا',
                            'للإبلاغ عن مشكلة أو اقتراح ميزة، افتح بلاغاً في صفحة المشروع على GitHub:\n$kIssuesUrl',
                            actions: [
                              TextButton(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    const ClipboardData(text: kIssuesUrl),
                                  );
                                  _toast('تم نسخ الرابط');
                                },
                                child: Text(
                                  'نسخ الرابط',
                                  style: GoogleFonts.cairo(color: goldBright),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 18),
                      Center(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: goldBright,
                            side: BorderSide(
                              color: gold.withValues(alpha: 0.7),
                              width: 1.2,
                            ),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 26,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _resetSettings,
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          label: Text(
                            'إعادة ضبط الإعدادات',
                            style: GoogleFonts.cairo(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          ),
        ),
      ),
    );
  }

  static const String _privacyText =
      'خصوصيتك أمانة عندنا.\n\n'
      '• لا حسابات ولا تسجيل دخول، ولا نجمع أي بيانات شخصية.\n'
      '• الموقع: يُستخدم على جهازك فقط لحساب مواقيت الصلاة واتجاه القبلة، ولا يُرسل إلى أي خادم تابع للتطبيق. قد يستعمل جهازك خدمة النظام لمعرفة اسم المدينة.\n'
      '• الإنترنت: يُستخدم فقط لتحميل المحتوى العام (الأحاديث والتفسير والسيرة ومكتبة الأذان) من مصادر مفتوحة، ويُحفظ على جهازك للقراءة لاحقاً بدون اتصال.\n'
      '• لا إعلانات ولا أدوات تحليل أو تتبّع.\n'
      '• إعداداتك وسجل صلواتك وأذكارك تبقى على جهازك، ويمكنك مسحها بإعادة ضبط الإعدادات أو بحذف التطبيق.\n'
      '• الأذونات (الإشعارات، المنبّهات الدقيقة، العرض فوق التطبيقات) تُطلب فقط ليعمل الأذان في وقته.';
}

// ═════════════════ مكوّنات الواجهة ═════════════════

class _SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool highlighted;
  const _SectionTitle(this.text, this.icon, {this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    const goldBright = _SettingsScreenState.goldBright;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Icon(icon, color: goldBright, size: highlighted ? 26 : 22),
          const SizedBox(width: 8),
          Text(
            text,
            style: GoogleFonts.cairo(
              color: goldBright,
              fontSize: highlighted ? 19 : 16.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (highlighted) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 1.4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      goldBright.withValues(alpha: 0.8),
                      goldBright.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  final bool glow;
  final double borderAlpha;
  const _Card({
    required this.children,
    this.glow = false,
    this.borderAlpha = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    const gold = _SettingsScreenState.gold;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i != children.length - 1) {
        items.add(Divider(
          height: 1,
          thickness: 1,
          indent: 14,
          endIndent: 14,
          color: gold.withValues(alpha: 0.16),
        ));
      }
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _SettingsScreenState.cardTop,
            _SettingsScreenState.cardBottom,
          ],
        ),
        border: Border.all(
          color: gold.withValues(alpha: glow ? 0.95 : borderAlpha),
          width: glow ? 1.6 : 1.2,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: gold.withValues(alpha: 0.38),
                  blurRadius: 16,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: items),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final bool big;
  const _IconBox(this.icon, {this.big = false});

  @override
  Widget build(BuildContext context) {
    const goldBright = _SettingsScreenState.goldBright;
    if (big) {
      return Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _SettingsScreenState.gold.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: goldBright.withValues(alpha: 0.7)),
        ),
        child: Icon(icon, color: goldBright, size: 28),
      );
    }
    return SizedBox(
      width: 40,
      child: Icon(icon, color: goldBright, size: 26),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool big;
  const _Row({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.big = false,
  });

  @override
  Widget build(BuildContext context) {
    const goldBright = _SettingsScreenState.goldBright;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: big ? 14 : 9,
        ),
        child: Row(
          children: [
            _IconBox(icon, big: big),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: big ? 18 : 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: GoogleFonts.cairo(
                        color: big
                            ? goldBright.withValues(alpha: 0.9)
                            : Colors.white.withValues(alpha: 0.62),
                        fontSize: big ? 13 : 11.5,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: goldBright),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: Row(
          children: [
            _IconBox(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFF34C759),
              inactiveThumbColor: Colors.white70,
              inactiveTrackColor: Colors.black38,
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════ الترويسة (قوس + هلال + مسجد) ═════════════════

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final height = 236.0 + top;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeaderPainter(top: top)),
          ),
          Positioned(
            top: top + 44,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  'الإعدادات',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _line(),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.brightness_7_rounded,
                        color: _SettingsScreenState.goldBright,
                        size: 22,
                      ),
                    ),
                    _line(reverse: true),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'اضبط تجربتك في التطبيق بكل سهولة',
                  style: GoogleFonts.cairo(
                    color: _SettingsScreenState.goldBright,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line({bool reverse = false}) => Container(
        width: 70,
        height: 1.6,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: reverse ? Alignment.centerLeft : Alignment.centerRight,
            end: reverse ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              _SettingsScreenState.goldBright,
              _SettingsScreenState.goldBright.withValues(alpha: 0.0),
            ],
          ),
        ),
      );
}

class _HeaderPainter extends CustomPainter {
  final double top;
  const _HeaderPainter({required this.top});

  Path _arch(Size s, {double dy = 0}) {
    final w = s.width;
    final h = s.height;
    final shoulder = h * 0.36 + dy;
    final p = Path()
      ..moveTo(0, h)
      ..lineTo(0, shoulder)
      ..cubicTo(w * 0.14, shoulder, w * 0.30, h * 0.30 + dy, w * 0.40,
          h * 0.13 + dy)
      ..cubicTo(w * 0.44, h * 0.06 + dy, w * 0.47, h * 0.02 + dy, w * 0.5, dy)
      ..cubicTo(w * 0.53, h * 0.02 + dy, w * 0.56, h * 0.06 + dy, w * 0.60,
          h * 0.13 + dy)
      ..cubicTo(w * 0.70, h * 0.30 + dy, w * 0.86, shoulder, w, shoulder)
      ..lineTo(w, h);
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // خلفية القوس
    final fill = Path.from(_arch(size))..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF16402F), Color(0xFF0C2A1E), Color(0xFF0A1E15)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // نجوم صغيرة
    final star = Paint()..color = Colors.white.withValues(alpha: 0.5);
    final rnd = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final x = rnd.nextDouble() * w;
      final y = h * 0.25 + rnd.nextDouble() * h * 0.45;
      canvas.drawCircle(Offset(x, y), 0.7 + rnd.nextDouble() * 0.8, star);
    }

    // هلال
    final moonC = Offset(w * 0.17, h * 0.50);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moonC, radius: 21)),
      Path()
        ..addOval(Rect.fromCircle(center: moonC.translate(9, -5), radius: 18)),
    );
    canvas.drawPath(
      moon,
      Paint()
        ..color = const Color(0xFFF3DC95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 1.2),
    );

    _mosque(canvas, size);

    // إطار القوس الذهبي المزدوج
    canvas.drawPath(
      _arch(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFFE8CE82),
    );
    canvas.drawPath(
      _arch(size, dy: 9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFFD9BE6B).withValues(alpha: 0.45),
    );
  }

  void _mosque(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h * 0.80;
    final cx = w * 0.80;
    final body = Paint()..color = const Color(0xFF071A12);
    final window = Paint()..color = const Color(0xFFFFC857);

    // الجبال
    final hills = Path()
      ..moveTo(w * 0.52, base)
      ..quadraticBezierTo(w * 0.66, base - 36, w * 0.80, base - 14)
      ..quadraticBezierTo(w * 0.92, base - 40, w, base - 18)
      ..lineTo(w, base)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF0B2A1D));

    // القاعدة
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 58, base - 34, 116, 34),
      const Radius.circular(3),
    );
    canvas.drawRRect(r, body);
    // القبة الرئيسية
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, base - 34), radius: 26),
      math.pi,
      math.pi,
      true,
      body,
    );
    canvas.drawRect(Rect.fromLTWH(cx - 1, base - 70, 2, 12), body);
    // قبتان جانبيتان
    for (final dx in [-38.0, 38.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx + dx, base - 34), radius: 13),
        math.pi,
        math.pi,
        true,
        body,
      );
    }
    // المآذن
    for (final dx in [-72.0, 72.0, -96.0, 96.0]) {
      final x = cx + dx;
      final mh = dx.abs() > 80 ? 64.0 : 84.0;
      canvas.drawRect(Rect.fromLTWH(x - 4, base - mh, 8, mh), body);
      canvas.drawRect(Rect.fromLTWH(x - 6, base - mh + 14, 12, 4), body);
      final tip = Path()
        ..moveTo(x - 5, base - mh)
        ..lineTo(x, base - mh - 16)
        ..lineTo(x + 5, base - mh)
        ..close();
      canvas.drawPath(tip, body);
    }
    // نوافذ مضاءة
    for (var i = -4; i <= 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + i * 12 - 2, base - 22, 4, 11),
          const Radius.circular(2),
        ),
        window,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderPainter old) => old.top != top;
}

// ═════════════════ أوقات الأذان حسب الموقع ═════════════════

class PrayerTimesSettingsScreen extends StatefulWidget {
  const PrayerTimesSettingsScreen({super.key});

  @override
  State<PrayerTimesSettingsScreen> createState() =>
      _PrayerTimesSettingsScreenState();
}

class _PrayerTimesSettingsScreenState extends State<PrayerTimesSettingsScreen> {
  PrayerSchedule? _schedule;
  bool _loading = true;
  String? _error;

  static const List<(String, String)> _rows = [
    ('fajr', 'الفجر'),
    ('sunrise', 'الشروق'),
    ('dhuhr', 'الظهر'),
    ('asr', 'العصر'),
    ('maghrib', 'المغرب'),
    ('isha', 'العشاء'),
  ];

  @override
  void initState() {
    super.initState();
    _load(refresh: false);
  }

  Future<void> _load({required bool refresh}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      PrayerSchedule? s;
      if (!refresh) s = await PrayerService.instance.getCachedSchedule();
      s ??= await PrayerService.instance.getTodaySchedule(forceGps: true);
      if (refresh) {
        await AzanService.instance.syncWithExistingPrayerTimes(
          s.times,
          latitude: s.latitude,
          longitude: s.longitude,
        );
      }
      if (!mounted) return;
      setState(() {
        _schedule = s;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذّر تحديد الموقع. فعّل الموقع وأذن للتطبيق ثم أعد المحاولة.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const gold = _SettingsScreenState.gold;
    const goldBright = _SettingsScreenState.goldBright;
    final s = _schedule;
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _SettingsScreenState.bgDark,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D261B),
          foregroundColor: goldBright,
          title: Text(
            'أوقات الأذان',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: goldBright))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: GoogleFonts.cairo(color: Colors.orangeAccent),
                      ),
                    ),
                  if (s != null) ...[
                    _Card(children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_rounded,
                                color: goldBright),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.cityName,
                                    style: GoogleFonts.cairo(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    s.isFromGps
                                        ? 'من موقعك الحالي (GPS)'
                                        : 'موقع افتراضي — فعّل الموقع لدقة أعلى',
                                    style: GoogleFonts.cairo(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _Card(children: [
                      for (final r in _rows)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.$2,
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                s.formattedTime(r.$1),
                                style: GoogleFonts.cairo(
                                  color: goldBright,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ]),
                    const SizedBox(height: 10),
                    Text(
                      'طريقة الحساب: الهيئة المصرية العامة للمساحة · العصر على المذهب الشافعي.',
                      style: GoogleFonts.cairo(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: goldBright,
                        side: BorderSide(color: gold.withValues(alpha: 0.7)),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => _load(refresh: true),
                      icon: const Icon(Icons.my_location_rounded),
                      label: Text(
                        'تحديث الموقع وجدولة الأذان',
                        style: GoogleFonts.cairo(),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
