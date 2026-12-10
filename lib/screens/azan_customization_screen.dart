import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
    _load();
  }

  @override
  void dispose() {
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
    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bgDark,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D261B),
          foregroundColor: goldBright,
          title: Text(
            'الأذان والإقامة والتخصيص (${AzanService.globalAudios.length} صوت)',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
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
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
            tabs: const [
              Tab(text: '20 صوتًا عالميًا'),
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
    final filters = [
      ('all', 'الكل (${AzanService.globalAudios.length})'),
      ('azan', 'أذان'),
      ('iqamah', 'إقامة'),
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
              hintText: 'ابحث باسم المؤذن أو البلد أو المقام...',
              hintStyle: GoogleFonts.cairo(color: Colors.white54, fontSize: 12.5),
              prefixIcon: const Icon(Icons.search_rounded, color: goldBright),
              filled: true,
              fillColor: cardBottom,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                      fontWeight: FontWeight.bold,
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
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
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
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${audio.region} · ${audio.styleTag}',
                                style: GoogleFonts.cairo(
                                  color: goldBright.withValues(alpha: 0.9),
                                  fontSize: 12,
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
                              onPressed: () => playingThis
                                  ? AzanService.instance.stopAudio()
                                  : AzanService.instance.previewAudio(audio.id),
                              icon: Icon(
                                playingThis
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(
                                playingThis ? 'إيقاف' : 'معاينة',
                                style: GoogleFonts.cairo(fontSize: 12),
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
                                fontWeight: FontWeight.bold,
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
                                fontWeight: FontWeight.bold,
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

  Widget _buildGeneralTab() {
    final azanOptions =
        AzanService.globalAudios.where((a) => a.supportsAzan).toList();
    final iqamahOptions =
        AzanService.globalAudios.where((a) => a.supportsIqamah).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onChanged: (v) =>
                    _updateConfig(_config.copyWith(autoAzanEnabled: v)),
              ),
              SwitchListTile(
                value: _config.autoIqamahEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'الإقامة التلقائية بعد الأذان',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onChanged: (v) =>
                    _updateConfig(_config.copyWith(autoIqamahEnabled: v)),
              ),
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
              Text(
                'المؤذن الأساسي للأذان',
                style: GoogleFonts.cairo(
                  color: goldBright,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _config.defaultAzanId,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                items: azanOptions
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.title} (${a.region})'),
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
                'الصوت الأساسي للإقامة',
                style: GoogleFonts.cairo(
                  color: goldBright,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _config.defaultIqamahId,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                items: iqamahOptions
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.title} (${a.region})'),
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onChanged: (v) =>
                    _updateConfig(_config.copyWith(useSeparateFajrAzan: v)),
              ),
              if (_config.useSeparateFajrAzan) ...[
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _config.fajrAzanId,
                  dropdownColor: cardBottom,
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  items: azanOptions
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.title} (${a.region})'),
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
      padding: const EdgeInsets.all(14),
      itemCount: AzanService.prayerArabicNames.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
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

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تخصيص صلاة $prayerName',
                style: GoogleFonts.cairo(
                  color: goldBright,
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: rule.azanEnabled,
                activeThumbColor: goldBright,
                activeTrackColor: gold.withValues(alpha: 0.45),
                title: Text(
                  'أذان $prayerName',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13.5),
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
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13.5),
                ),
                onChanged: (v) => _updatePrayerRule(
                  prayerKey,
                  rule.copyWith(iqamahEnabled: v),
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                initialValue: rule.azanAudioId,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'صوت الأذان لهذه الصلاة',
                  labelStyle: GoogleFonts.cairo(color: Colors.white70),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text('حسب الإعداد العام / الفجر'),
                  ),
                  ...azanOptions.map(
                    (a) => DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text('${a.title} · ${a.region}'),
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
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: rule.iqamahAudioId,
                dropdownColor: cardBottom,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'صوت الإقامة لهذه الصلاة',
                  labelStyle: GoogleFonts.cairo(color: Colors.white70),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text('حسب الإقامة العامة'),
                  ),
                  ...iqamahOptions.map(
                    (a) => DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text('${a.title} · ${a.region}'),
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
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'وقت الإقامة بعد الأذان',
                    style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  ),
                  Text(
                    '${rule.iqamahDelayMinutes} دقيقة',
                    style: GoogleFonts.cairo(
                      color: goldBright,
                      fontWeight: FontWeight.bold,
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
}
