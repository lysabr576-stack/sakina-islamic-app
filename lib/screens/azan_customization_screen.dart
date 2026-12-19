import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/screens/azan_permissions_sheet.dart';
import 'package:sakina/services/azan_service.dart';

class AzanCustomizationScreen extends StatefulWidget {
  final VoidCallback? onConfigChanged;

  const AzanCustomizationScreen({super.key, this.onConfigChanged});

  @override
  State<AzanCustomizationScreen> createState() =>
      _AzanCustomizationScreenState();
}

class _AzanCustomizationScreenState extends State<AzanCustomizationScreen>
    with SingleTickerProviderStateMixin {
  static const Color bgDark = Color(0xFF0A1E15);
  static const Color cardTop = Color(0xFF1F4737);
  static const Color cardBottom = Color(0xFF122B20);
  static const Color gold = Color(0xFFD9BE6B);
  static const Color goldBright = Color(0xFFE8CE82);

  late final TabController _tabController;
  AzanGlobalConfig _config = AzanGlobalConfig.initial();
  bool _loading = true;
  String _searchQuery = '';
  String _filterMode = 'all'; // all | azan | iqamah | fav

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    AzanService.libraryVersion.addListener(_onLibraryChanged);
    _load();
  }

  void _onLibraryChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AzanService.libraryVersion.removeListener(_onLibraryChanged);
    _tabController.dispose();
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

  Future<void> _updateConfig(AzanGlobalConfig next) async {
    setState(() => _config = next);
    await AzanService.instance.saveConfig(next);
    widget.onConfigChanged?.call();
  }

  Future<void> _updatePrayerRule(String prayerKey, PrayerCustomRule rule) async {
    final nextRules = Map<String, PrayerCustomRule>.from(_config.prayerRules)
      ..[prayerKey] = rule;
    await _updateConfig(_config.copyWith(prayerRules: nextRules));
  }

  Future<void> _runAzanTest() async {
    final error = await AzanService.instance.scheduleTestAzan(seconds: 15);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ??
              'سيُؤذَّن بعد 15 ثانية. أغلق الشاشة أو اخرج من التطبيق الآن لتجرب.',
          style: GoogleFonts.cairo(),
        ),
      ),
    );
  }

  Future<void> _simulatePrayerNow() async {
    final text = await AzanService.instance.simulatePrayerNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, style: GoogleFonts.cairo())),
    );
  }

  Future<void> _showDiagnostics() async {
    final report = await AzanService.instance.diagnosticsReport();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          title: Text('تشخيص الأذان', style: GoogleFonts.cairo()),
          content: SingleChildScrollView(
            child: SelectableText(
              report,
              style: GoogleFonts.cairo(fontSize: 12.5, height: 1.6),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('إغلاق', style: GoogleFonts.cairo()),
            ),
          ],
        ),
      ),
    );
  }

  void _showAudioError(BuildContext ctx, String? fallbackMsg) {
    final msg = AzanService.instance.lastErrorNotifier.value ??
        fallbackMsg ??
        'تعذّر تشغيل الصوت';
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          textDirection: ui.TextDirection.rtl,
          style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cardTop, cardBottom],
        ),
        border: Border.all(color: gold.withValues(alpha: 0.48), width: 1.2),
      );

  List<GlobalAudioOption> get _filteredAudios {
    return AzanService.globalAudios.where((item) {
      if (_filterMode == 'azan' && !item.supportsAzan) return false;
      if (_filterMode == 'iqamah' && !item.supportsIqamah) return false;
      if (_filterMode == 'fav' && !_config.favoriteIds.contains(item.id)) {
        return false;
      }

      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();
      return item.title.toLowerCase().contains(q) ||
          item.region.toLowerCase().contains(q) ||
          item.styleTag.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final azanCount =
        AzanService.globalAudios.where((a) => a.supportsAzan).length;
    final iqamahCount =
        AzanService.globalAudios.where((a) => a.supportsIqamah).length;

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bgDark,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D261B),
          foregroundColor: goldBright,
          title: Text(
            'الأذان والإقامة ($azanCount أذان · $iqamahCount إقامة)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            ValueListenableBuilder<bool>(
              valueListenable: AzanService.instance.isPlayingNotifier,
              builder: (_, playing, __) {
                if (!playing) return const SizedBox.shrink();
                return IconButton(
                  tooltip: 'إيقاف التشغيل',
                  icon: const Icon(Icons.stop_circle_outlined, color: goldBright),
                  onPressed: () => AzanService.instance.stopAudio(),
                );
              },
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: goldBright,
            labelColor: goldBright,
            unselectedLabelColor: Colors.white70,
            labelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            unselectedLabelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            tabs: const [
              Tab(text: 'مكتبة الأصوات (40)'),
              Tab(text: 'الإعدادات العامة'),
              Tab(text: 'تخصيص الصلوات'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: goldBright))
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildCatalogTab(),
                  _buildGeneralTab(),
                  _buildPerPrayerTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildCatalogTab() {
    final items = _filteredAudios;
    final azanCount =
        AzanService.globalAudios.where((a) => a.supportsAzan).length;
    final iqamahCount =
        AzanService.globalAudios.where((a) => a.supportsIqamah).length;

    final filters = [
      ('all', 'الكل (${AzanService.globalAudios.length})'),
      ('azan', 'أذان ($azanCount)'),
      ('iqamah', 'إقامة ($iqamahCount)'),
      ('fav', 'المفضلة (${_config.favoriteIds.length})'),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'ابحث باسم المؤذن أو الإقامة أو البلد...',
              hintStyle:
                  GoogleFonts.cairo(color: Colors.white54, fontSize: 12.5),
              prefixIcon: const Icon(Icons.search_rounded, color: goldBright),
              filled: true,
              fillColor: cardBottom,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: gold.withValues(alpha: 0.45)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: goldBright),
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: filters.map((f) {
              final active = _filterMode == f.$1;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(
                    f.$2,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? bgDark : Colors.white,
                    ),
                  ),
                  selected: active,
                  selectedColor: goldBright,
                  backgroundColor: cardBottom,
                  side: BorderSide(color: gold.withValues(alpha: 0.5)),
                  onSelected: (_) => setState(() => _filterMode = f.$1),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final audio = items[index];
              final isFav = _config.favoriteIds.contains(audio.id);
              final isSelectedAzan = _config.defaultAzanId == audio.id;
              final isSelectedIqamah = _config.defaultIqamahId == audio.id;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}. ${audio.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${audio.region} · ${audio.styleTag}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  color: goldBright.withValues(alpha: 0.9),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: isFav ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                          icon: Icon(
                            isFav
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: goldBright,
                          ),
                          onPressed: () async {
                            await AzanService.instance.toggleFavorite(audio.id);
                            if (!mounted) return;
                            setState(() {
                              _config = AzanService.instance.configNotifier.value;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ValueListenableBuilder<String?>(
                          valueListenable:
                              AzanService.instance.activeAudioIdNotifier,
                          builder: (_, activeId, __) {
                            final playingThis = activeId == audio.id;
                            return OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: goldBright,
                                side: BorderSide(
                                  color: gold.withValues(alpha: 0.55),
                                ),
                              ),
                              onPressed: () async {
                                if (playingThis) {
                                  await AzanService.instance.stopAudio();
                                  return;
                                }
                                final ok = await AzanService.instance
                                    .previewAudio(audio.id);
                                if (!ok && mounted) {
                                  _showAudioError(context, null);
                                }
                              },
                              icon: Icon(
                                playingThis
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(
                                playingThis ? 'إيقاف' : 'معاينة',
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                        if (audio.supportsAzan)
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  isSelectedAzan ? goldBright : cardTop,
                              foregroundColor:
                                  isSelectedAzan ? bgDark : Colors.white,
                            ),
                            onPressed: () => _updateConfig(
                              _config.copyWith(defaultAzanId: audio.id),
                            ),
                            child: Text(
                              isSelectedAzan ? 'مؤذن الأذان ✓' : 'تعيين للأذان',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (audio.supportsIqamah)
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  isSelectedIqamah ? goldBright : cardTop,
                              foregroundColor:
                                  isSelectedIqamah ? bgDark : Colors.white,
                            ),
                            onPressed: () => _updateConfig(
                              _config.copyWith(defaultIqamahId: audio.id),
                            ),
                            child: Text(
                              isSelectedIqamah
                                  ? 'صوت الإقامة ✓'
                                  : 'تعيين للإقامة',
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg, textDirection: ui.TextDirection.rtl),
        behavior: SnackBarBehavior.floating,
      ));
  }

  /// نافذة إدخال اسم الأذان (والرابط عند الحاجة). تعيد (الاسم، الرابط).
  Future<(String, String)?> _promptCustomAzan({
    required bool withUrl,
    String initialTitle = '',
  }) async {
    final titleCtrl = TextEditingController(text: initialTitle);
    final urlCtrl = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: cardBottom,
          title: Text(
            withUrl ? 'إضافة أذان من رابط' : 'اسم الأذان',
            style: GoogleFonts.cairo(color: goldBright, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: GoogleFonts.cairo(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'اسم الأذان',
                  labelStyle: GoogleFonts.cairo(color: Colors.white70),
                ),
              ),
              if (withUrl)
                TextField(
                  controller: urlCtrl,
                  keyboardType: TextInputType.url,
                  textDirection: ui.TextDirection.ltr,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'رابط الصوت المباشر (mp3)',
                    labelStyle: GoogleFonts.cairo(color: Colors.white70),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.white70)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx)
                  .pop((titleCtrl.text.trim(), urlCtrl.text.trim())),
              child: Text('إضافة', style: GoogleFonts.cairo(color: goldBright)),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    urlCtrl.dispose();
    return result;
  }

  Future<void> _addCustomFromDevice({bool iqamah = false}) async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.audio);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.single;
      final path = f.path;
      if (path == null) {
        _toast('تعذّر قراءة الملف المختار.');
        return;
      }
      final dot = f.name.lastIndexOf('.');
      final base = dot > 0 ? f.name.substring(0, dot) : f.name;
      final input =
          await _promptCustomAzan(withUrl: false, initialTitle: base);
      if (input == null) return;
      final err = await AzanService.instance
          .addCustomAzanFromFile(input.$1.isEmpty ? base : input.$1, path,
              iqamah: iqamah);
      _toast(err ??
          (iqamah
              ? 'تمت إضافة الإقامة. اختَرها من قائمة صوت الإقامة.'
              : 'تمت إضافة الأذان. اختره من قائمة المؤذنين.'));
    } catch (e) {
      _toast('تعذّر فتح الملفات: $e');
    }
  }

  Future<void> _addCustomFromUrl({bool iqamah = false}) async {
    final input = await _promptCustomAzan(withUrl: true);
    if (input == null) return;
    final err = await AzanService.instance
        .addCustomAzanFromUrl(input.$1, input.$2, iqamah: iqamah);
    _toast(err ??
        (iqamah
            ? 'تمت إضافة الإقامة. اختَرها من قائمة صوت الإقامة.'
            : 'تمت إضافة الأذان. اختره من قائمة المؤذنين.'));
  }

  Widget _buildCustomAzanCard() {
    final customs = AzanService.customAudios;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'أذانك وإقامتك الخاصة',
            style: GoogleFonts.cairo(
              color: goldBright,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'أضف أذاناً أو إقامة (مثل إقامة كاملة بصوت الشيخ مشاري أو جملة «قد قامت الصلاة») من ملف في جهازك أو من رابط مباشر، ثم اخترها من القوائم.',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: goldBright,
                  side: BorderSide(color: goldBright.withValues(alpha: 0.6)),
                ),
                onPressed: () => _addCustomFromDevice(),
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: Text('أذان من الجهاز', style: GoogleFonts.cairo(fontSize: 12)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: goldBright,
                  side: BorderSide(color: goldBright.withValues(alpha: 0.6)),
                ),
                onPressed: () => _addCustomFromUrl(),
                icon: const Icon(Icons.link_rounded, size: 18),
                label: Text('أذان من رابط', style: GoogleFonts.cairo(fontSize: 12)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: goldBright,
                  side: BorderSide(color: goldBright.withValues(alpha: 0.6)),
                ),
                onPressed: () => _addCustomFromDevice(iqamah: true),
                icon: const Icon(Icons.mic_rounded, size: 18),
                label: Text('إقامة من الجهاز',
                    style: GoogleFonts.cairo(fontSize: 12)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: goldBright,
                  side: BorderSide(color: goldBright.withValues(alpha: 0.6)),
                ),
                onPressed: () => _addCustomFromUrl(iqamah: true),
                icon: const Icon(Icons.add_link_rounded, size: 18),
                label: Text('إقامة من رابط',
                    style: GoogleFonts.cairo(fontSize: 12)),
              ),
            ],
          ),
          for (final a in customs)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                a.title,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
              ),
              subtitle: Text(
                a.region,
                style: GoogleFonts.cairo(color: Colors.white60, fontSize: 11),
              ),
              leading: IconButton(
                tooltip: 'معاينة',
                icon: const Icon(Icons.play_circle_rounded, color: goldBright),
                onPressed: () async {
                  final ok = await AzanService.instance.previewAudio(a.id);
                  if (!ok) {
                    _toast(AzanService.instance.lastErrorNotifier.value ??
                        'تعذّر تشغيل الأذان.');
                  }
                },
              ),
              trailing: IconButton(
                tooltip: 'حذف',
                icon: const Icon(Icons.delete_outline_rounded,
                    color: Colors.redAccent),
                onPressed: () async {
                  await AzanService.instance.removeCustomAzan(a.id);
                  if (!mounted) return;
                  setState(() {
                    _config = AzanService.instance.configNotifier.value;
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGeneralTab() {
    final azanOptions =
        AzanService.globalAudios.where((a) => a.supportsAzan).toList();
    final iqamahOptions =
        AzanService.globalAudios.where((a) => a.supportsIqamah).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        AzanPermissionsBanner(enabled: _config.autoAzanEnabled),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              SwitchListTile(
                value: _config.autoAzanEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'الأذان التلقائي عند دخول الوقت',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (v) async {
                  if (v && !await ensureAzanPermissions(context)) return;
                  if (!mounted) return;
                  await _updateConfig(_config.copyWith(autoAzanEnabled: v));
                },
              ),
              SwitchListTile(
                value: _config.autoIqamahEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'الإقامة التلقائية بعد الأذان',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (v) =>
                    _updateConfig(_config.copyWith(autoIqamahEnabled: v)),
              ),
              SwitchListTile(
                value: _config.showCountdownTimer,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'إشعار العد التنازلي الدائم',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'إظهار أو إخفاء إشعار الوقت المتبقي على الصلاة القادمة',
                  style: GoogleFonts.cairo(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
                onChanged: (v) async {
                  await AzanService.instance.setCountdownTimerVisible(v);
                  if (!mounted) return;
                  setState(() {
                    _config = AzanService.instance.configNotifier.value;
                  });
                  widget.onConfigChanged?.call();
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: goldBright,
                        side: BorderSide(
                          color: goldBright.withValues(alpha: 0.6),
                        ),
                      ),
                      onPressed: _runAzanTest,
                      icon: const Icon(Icons.alarm_on_rounded, size: 18),
                      label: Text(
                        'اختبار الأذان بعد 15 ثانية',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: goldBright,
                        side: BorderSide(
                          color: goldBright.withValues(alpha: 0.6),
                        ),
                      ),
                      onPressed: _simulatePrayerNow,
                      icon: const Icon(Icons.play_circle_rounded, size: 18),
                      label: Text(
                        'محاكاة وقت الأذان الآن',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: goldBright,
                        side: BorderSide(
                          color: goldBright.withValues(alpha: 0.6),
                        ),
                      ),
                      onPressed: _showDiagnostics,
                      icon: const Icon(Icons.fact_check_rounded, size: 18),
                      label: Text(
                        'تشخيص الأذان',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: goldBright,
                        side: BorderSide(
                          color: goldBright.withValues(alpha: 0.6),
                        ),
                      ),
                      onPressed: AzanService.instance.openAutoStartSettings,
                      icon: const Icon(
                        Icons.power_settings_new_rounded,
                        size: 18,
                      ),
                      label: Text(
                        'السماح بالتشغيل التلقائي',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildCustomAzanCard(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'المؤذن الأساسي للأذان (من ${azanOptions.length} أذان)',
                style: GoogleFonts.cairo(
                  color: goldBright,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _config.defaultAzanId,
                isExpanded: true,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                decoration: InputDecoration(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                                items: azanOptions
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.title} (${a.region})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontSize: 12.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    _updateConfig(_config.copyWith(defaultAzanId: v));
                  }
                },
              ),
              const SizedBox(height: 14),
              Text(
                'صوت الإقامة (الافتراضي: جملة «قد قامت الصلاة» منطوقة)',
                style: GoogleFonts.cairo(
                  color: goldBright,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _config.defaultIqamahId,
                isExpanded: true,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                decoration: InputDecoration(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: iqamahOptions
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.title} (${a.region})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(fontSize: 12.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    _updateConfig(_config.copyWith(defaultIqamahId: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _config.useSeparateFajrAzan,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'تخصيص مؤذن مستقل لصلاة الفجر',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (v) =>
                    _updateConfig(_config.copyWith(useSeparateFajrAzan: v)),
              ),
              if (_config.useSeparateFajrAzan) ...[
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: _config.fajrAzanId,
                  isExpanded: true,
                  dropdownColor: cardBottom,
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: azanOptions
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.title} (${a.region})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(fontSize: 12.5),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(_config.copyWith(fajrAzanId: v));
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'مستوى الصوت العام',
                    style: GoogleFonts.cairo(
                      color: goldBright,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${(_config.volume * 100).round()}%',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _config.volume,
                activeColor: goldBright,
                inactiveColor: Colors.white24,
                onChanged: (v) => _updateConfig(_config.copyWith(volume: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPerPrayerTab() {
    final azanOptions =
        AzanService.globalAudios.where((a) => a.supportsAzan).toList();
    final iqamahOptions =
        AzanService.globalAudios.where((a) => a.supportsIqamah).toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      itemCount: AzanService.prayerArabicNames.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, index) {
        final entry = AzanService.prayerArabicNames.entries.elementAt(index);
        final prayerKey = entry.key;
        final prayerName = entry.value;
        final rule = _config.prayerRules[prayerKey] ??
            const PrayerCustomRule(
              azanEnabled: true,
              iqamahEnabled: true,
              iqamahDelayMinutes: 15,
            );
        final resolvedAzan = AzanService.instance
            .resolveAudioFor(prayerKey, RecitationKind.azan);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'تخصيص صلاة $prayerName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        color: goldBright,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: goldBright,
                      foregroundColor: bgDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _openPrayerQuickCustomizeSheet(
                      prayerKey: prayerKey,
                      prayerName: prayerName,
                      initialRule: rule,
                      azanOptions: azanOptions,
                      iqamahOptions: iqamahOptions,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(
                      'تخصيص الأذان',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: rule.azanEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'أذان $prayerName',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onChanged: (v) =>
                    _updatePrayerRule(prayerKey, rule.copyWith(azanEnabled: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: rule.iqamahEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'إقامة $prayerName',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onChanged: (v) => _updatePrayerRule(
                  prayerKey,
                  rule.copyWith(iqamahEnabled: v),
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                value: rule.azanAudioId,
                isExpanded: true,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  labelText: 'صوت الأذان لهذه الصلاة',
                  labelStyle: GoogleFonts.cairo(
                    color: goldBright.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'حسب الإعداد العام / الفجر',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 12.5),
                    ),
                  ),
                  ...azanOptions.map(
                    (a) => DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text(
                        '${a.title} · ${a.region}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => _updatePrayerRule(
                  prayerKey,
                  v == null
                      ? rule.copyWith(clearAzanAudio: true)
                      : rule.copyWith(azanAudioId: v),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: goldBright),
                  onPressed: () async {
                    final ok =
                        await AzanService.instance.previewAudio(resolvedAzan.id);
                    if (!mounted) return;
                    if (!ok) {
                      _showAudioError(context, null);
                    }
                  },
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(
                    'معاينة الأذان (${resolvedAzan.title})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                value: rule.iqamahAudioId,
                isExpanded: true,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  labelText: 'صوت الإقامة لهذه الصلاة',
                  labelStyle: GoogleFonts.cairo(
                    color: goldBright.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: gold.withValues(alpha: 0.4)),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'حسب الإقامة العامة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 12.5),
                    ),
                  ),
                  ...iqamahOptions.map(
                    (a) => DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text(
                        '${a.title} · ${a.region}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => _updatePrayerRule(
                  prayerKey,
                  v == null
                      ? rule.copyWith(clearIqamahAudio: true)
                      : rule.copyWith(iqamahAudioId: v),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'وقت الإقامة بعد الأذان',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${rule.iqamahDelayMinutes} دقيقة',
                    style: GoogleFonts.cairo(
                      color: goldBright,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                min: 1,
                max: 60,
                divisions: 59,
                value: rule.iqamahDelayMinutes.toDouble(),
                activeColor: goldBright,
                inactiveColor: Colors.white24,
                onChanged: (v) => _updatePrayerRule(
                  prayerKey,
                  rule.copyWith(iqamahDelayMinutes: v.round()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPrayerQuickCustomizeSheet({
    required String prayerKey,
    required String prayerName,
    required PrayerCustomRule initialRule,
    required List<GlobalAudioOption> azanOptions,
    required List<GlobalAudioOption> iqamahOptions,
  }) async {
    var draft = initialRule;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardBottom,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final previewId = draft.azanAudioId ??
                AzanService.instance
                    .resolveAudioFor(prayerKey, RecitationKind.azan)
                    .id;
            return Directionality(
              textDirection: ui.TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  16,
                  18,
                  MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تخصيص الأذان — صلاة $prayerName',
                      style: GoogleFonts.cairo(
                        color: goldBright,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: draft.azanAudioId,
                      isExpanded: true,
                      dropdownColor: cardTop,
                      style:
                          GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                      decoration: InputDecoration(
                        labelText: 'مؤذن الأذان',
                        labelStyle: GoogleFonts.cairo(color: Colors.white70),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'الافتراضي العام / الفجر',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(fontSize: 12.5),
                                                    ),
                        ),
                        ...azanOptions.map(
                          (a) => DropdownMenuItem<String?>(
                            value: a.id,
                            child: Text(
                              '${a.title} · ${a.region}',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(fontSize: 12.5),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setSheetState(
                        () => draft = v == null
                            ? draft.copyWith(clearAzanAudio: true)
                            : draft.copyWith(azanAudioId: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: goldBright,
                              side:
                                  BorderSide(color: gold.withValues(alpha: 0.6)),
                            ),
                            onPressed: () async {
                              final ok = await AzanService.instance
                                  .previewAudio(previewId);
                              if (!ok && ctx.mounted) {
                                _showAudioError(ctx, 'تعذّر تشغيل الصوت');
                              }
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              'معاينة الأذان',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: goldBright,
                              foregroundColor: bgDark,
                            ),
                            onPressed: () async {
                              await _updatePrayerRule(prayerKey, draft);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                            child: Text(
                              'حفظ التخصيص',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
