import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

const Color _green = Color(0xFF0E261C);
const Color _deepGreen = Color(0xFF153628);
const Color _gold = AppColors.goldPrimary;
const Color _goldBright = Color(0xFFE8CE82);
const Color _cream = Color(0xFF0A1B14);
const Color _tashkeelRed = Colors.white;
const String _adhkarBgAssetPath = 'assets/images/adhkar_bg.png';

class QuranScreenNew extends StatefulWidget {
  const QuranScreenNew({super.key});

  @override
  State<QuranScreenNew> createState() => _QuranScreenNewState();
}

class _QuranScreenNewState extends State<QuranScreenNew> {
  bool _headerExpanded = true;
  final TextEditingController _searchController = TextEditingController();
  final AudioPlayer _audioPlayer = AudioPlayer();

  final Map<String, String> _reciters = {
    'afs': 'مشاري العفاسي',
    'maher': 'ماهر المعيقلي',
    'yasser': 'ياسر الدوسري',
    'minshawi': 'محمد صديق المنشاوي',
    'khalid': 'خالد الجليل',
    'hazza': 'هزاع البلوشي',
  };

  String _selectedReciter = 'afs';
  int _selectedTab = 0;

  int _surah = 1;
  int _startAyah = 1;
  int _lastSurah = 1;
  int _lastAyah = 1;
  // ignore: unused_field
  int _selectedJuz = 1;
  bool _readingMode = false;

  String _query = '';
  bool _searching = false;
  bool _downloading = false;
  bool _playing = false;
  double _playbackSpeed = 1.0;

  double _downloadProgress = 0;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;

  String? _audioMessage;
  final Set<String> _bookmarks = {};

  @override
  void initState() {
    super.initState();
    _loadSavedState();
    _listenToAudio();
  }

  void _listenToAudio() {
    _audioPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _playing = state.playing;
      });
    });

    _audioPlayer.positionStream.listen((position) {
      if (!mounted) return;
      setState(() {
        _audioPosition = position;
      });
    });

    _audioPlayer.durationStream.listen((duration) {
      if (!mounted) return;
      setState(() {
        _audioDuration = duration ?? Duration.zero;
      });
    });
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _bookmarks
        ..clear()
        ..addAll(prefs.getStringList('quran_bookmarks') ?? []);
      _lastSurah = prefs.getInt('quran_last_surah') ?? 1;
      _lastAyah = prefs.getInt('quran_last_ayah') ?? 1;

      if (_lastSurah < 1 || _lastSurah > quran.totalSurahCount) {
        _lastSurah = 1;
      }

      final count = quran.getVerseCount(_lastSurah);
      if (_lastAyah < 1 || _lastAyah > count) {
        _lastAyah = 1;
      }
    });
  }

  Future<void> _savePosition() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_last_surah', _surah);
    await prefs.setInt('quran_last_ayah', _startAyah);
  }

  String _cleanBasmalaFromVerse(int surah, int ayah, String verseText) {
    // سورة الفاتحة تبدأ بالبسملة، وسورة التوبة لا تُسبق بالبسملة.
    if (ayah != 1 || surah == 1 || surah == 9) return verseText;

    final basmalaWords = _normalize(quran.basmala)
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (basmalaWords.isEmpty) return verseText;

    // اقرأ كلمات الآية العربية الأولى وقارنها بالبسملة بعد حذف التشكيل.
    final matches = RegExp(r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]+')
        .allMatches(verseText)
        .toList();
    if (matches.length < basmalaWords.length) return verseText;

    for (var i = 0; i < basmalaWords.length; i++) {
      final verseWord = _normalize(matches[i].group(0) ?? '');
      if (verseWord != basmalaWords[i]) return verseText;
    }

    final remaining = verseText.substring(matches[basmalaWords.length - 1].end);
    final cleaned = remaining
        .replaceFirst(RegExp(r'^[\s،؛:،.\-—–]+'), '')
        .trimLeft();

    // لا تعرض نصًا فارغًا إذا لم تكن البسملة بادئةً مستقلة للآية.
    return cleaned.isEmpty ? verseText : cleaned;
  }

  TextSpan _buildTashkeelTextSpan(
    String text, {
    required TextStyle baseStyle,
    Color tashkeelColor = _tashkeelRed,
  }) {
    final tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');
    final spans = <TextSpan>[];
    final buffer = StringBuffer();
    bool? currentIsTashkeel;

    void flush() {
      if (buffer.isEmpty || currentIsTashkeel == null) return;
      spans.add(
        TextSpan(
          text: buffer.toString(),
          style: currentIsTashkeel!
              ? baseStyle.copyWith(color: tashkeelColor)
              : baseStyle,
        ),
      );
      buffer.clear();
    }

    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      final isMark = tashkeelRegex.hasMatch(char);
      if (currentIsTashkeel != null && currentIsTashkeel != isMark) {
        flush();
      }
      currentIsTashkeel = isMark;
      buffer.write(char);
    }
    flush();

    return TextSpan(style: baseStyle, children: spans);
  }

  String _key(int surah, int ayah) => '$surah:$ayah';

  Future<void> _toggleBookmark(int surah, int ayah) async {
    final key = _key(surah, ayah);

    setState(() {
      if (_bookmarks.contains(key)) {
        _bookmarks.remove(key);
      } else {
        _bookmarks.add(key);
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks', _bookmarks.toList());
  }

  void _openSurah(int number, {int ayah = 1}) {
    setState(() {
      _surah = number;
      _startAyah = ayah;
      _readingMode = true;
      _selectedTab = 0;
      _searching = false;
      _query = '';
      _searchController.clear();
    });

    _savePosition();
  }

  void _resumeReading() {
    _openSurah(_lastSurah, ayah: _lastAyah);
  }

  String _normalize(String text) {
    return text
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ٱ', 'ا')
        .trim();
  }

  List<_AyahResult> _search(String value) {
    final results = <_AyahResult>[];
    final searchText = _normalize(value);

    if (searchText.isEmpty) return results;

    for (int s = 1; s <= quran.totalSurahCount; s++) {
      final count = quran.getVerseCount(s);

      for (int a = 1; a <= count; a++) {
        final verse = quran.getVerse(s, a);

        if (_normalize(verse).contains(searchText)) {
          results.add(_AyahResult(surah: s, ayah: a, text: verse));
          if (results.length >= 100) return results;
        }
      }
    }

    return results;
  }

  Map<String, dynamic>? _pickBestMoshaf(List moshafs, int surahNumber) {
    final List<Map<String, dynamic>> validMoshafs = [];

    for (final item in moshafs) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final server = map['server']?.toString().trim() ?? '';
      if (server.isEmpty) continue;

      final surahList = map['surah_list']?.toString() ?? '';
      final hasSurah = surahList
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .contains(surahNumber.toString());

      if (hasSurah) {
        validMoshafs.add(map);
      }
    }

    if (validMoshafs.isEmpty) {
      for (final item in moshafs) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          if ((map['server']?.toString().trim() ?? '').isNotEmpty) {
            return map;
          }
        }
      }
      return null;
    }

    for (final m in validMoshafs) {
      final moshafName = m['name']?.toString() ?? '';
      if (moshafName.contains('مرتل')) {
        return m;
      }
    }

    return validMoshafs.first;
  }

  Future<void> _downloadOrPlayAudio() async {
    if (_downloading) return;

    if (!_reciters.containsKey(_selectedReciter)) {
      _selectedReciter = 'afs';
    }

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _audioMessage = 'جاري تجهيز التلاوة...';
    });

    try {
      final directory = await getApplicationDocumentsDirectory();
      final audioDirectory = Directory('${directory.path}/quran_audio');

      if (!await audioDirectory.exists()) {
        await audioDirectory.create(recursive: true);
      }

      final file = File(
        '${audioDirectory.path}/${_selectedReciter}_$_surah.mp3',
      );

      if (await file.exists() && await file.length() > 0) {
        await _audioPlayer.setFilePath(file.path);
        await _audioPlayer.setSpeed(_playbackSpeed);
        await _audioPlayer.play();
        if (!mounted) return;

        setState(() {
          _audioMessage = 'تم تشغيل التلاوة المحفوظة';
        });
        return;
      }

      final response = await Dio().get(
        'https://www.mp3quran.net/api/v3/reciters?language=ar',
      );

      final data = response.data;
      final reciters = data is Map ? data['reciters'] : null;

      if (reciters is! List) {
        throw Exception('تعذر الوصول إلى قائمة القراء');
      }

      final selectedName = _reciters[_selectedReciter] ?? _reciters['afs']!;
      final normalizedTarget = _normalize(selectedName);
      Map<String, dynamic>? selected;

      for (final item in reciters) {
        if (item is! Map) continue;
        final name = item['name']?.toString() ?? '';
        if (name.contains(selectedName) ||
            _normalize(name).contains(normalizedTarget)) {
          selected = Map<String, dynamic>.from(item);
          break;
        }
      }

      if (selected == null) {
        throw Exception('لم يتم العثور على القارئ');
      }

      final moshafs = selected['moshaf'];
      if (moshafs is! List || moshafs.isEmpty) {
        throw Exception('لا توجد تلاوات متاحة لهذا القارئ');
      }

      final selectedMoshaf = _pickBestMoshaf(moshafs, _surah);
      if (selectedMoshaf == null) {
        throw Exception('لا يوجد مصحف مناسب لهذه السورة');
      }

      var server = selectedMoshaf['server']?.toString().trim() ?? '';
      if (!server.endsWith('/')) {
        server = '$server/';
      }

      final url = '$server${_surah.toString().padLeft(3, '0')}.mp3';

      await Dio().download(
        url,
        file.path,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() {
              _downloadProgress = received / total;
              _audioMessage = 'جاري تحميل التلاوة...';
            });
          }
        },
      );

      await _audioPlayer.setFilePath(file.path);
      await _audioPlayer.setSpeed(_playbackSpeed);
      await _audioPlayer.play();

      if (!mounted) return;

      setState(() {
        _audioMessage = 'تم تحميل التلاوة وتشغيلها';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _audioMessage = 'تعذر تشغيل التلاوة. تحقق من الإنترنت وحاول مجددًا.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
        });
      }
    }
  }
  Future<void> _showJuzPicker() async {
    final juz = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _deepGreen,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border.all(color: _gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'اختر الجزء',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _goldBright,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: 30,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemBuilder: (context, index) {
                      final number = index + 1;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.pop(context, number),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.45),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$number',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (juz == null) return;

    try {
      final result = quran.getSurahAndVersesFromJuz(juz);
      final first = result.entries.first;
      final surah = first.key;
      final ayah = first.value.first;

      setState(() {
        _selectedJuz = juz;
      });

      _openSurah(surah, ayah: ayah);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح هذا الجزء')),
      );
    }
  }

  void _showBookmarks() {
    setState(() {
      _selectedTab = 2;
      _readingMode = false;
      _searching = false;
      _query = '';
      _searchController.clear();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _buildScreenBackground() {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ArabesqueBackground(child: SizedBox.expand()),
          Image.asset(
            _adhkarBgAssetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.expand(),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF081C13).withValues(alpha: 0.48),
                  const Color(0xFF0A2419).withValues(alpha: 0.56),
                  const Color(0xFF071710).withValues(alpha: 0.72),
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _searching ? _search(_query) : <_AyahResult>[];

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _cream,
        body: Stack(
          children: [
            _buildScreenBackground(),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  _buildDraggableHeader(),
                  const SizedBox(height: 8),
                  _buildTabs(),
                  _buildSearchField(),
                  Expanded(
                    child: _readingMode
                        ? _buildReaderView()
                        : (_searching
                            ? _buildSearchResults(results)
                            : _buildTabContent()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _TopArchOrnamentPainter(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'المفضلة',
                  onPressed: _showBookmarks,
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _deepGreen.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _gold.withValues(alpha: 0.45)),
                    ),
                    child: const Icon(
                      Icons.bookmark_rounded,
                      color: _goldBright,
                      size: 20,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'الأجزاء',
                  onPressed: _showJuzPicker,
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _deepGreen.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _gold.withValues(alpha: 0.45)),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: _goldBright,
                      size: 20,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'القرآن الكريم',
                        style: GoogleFonts.amiriQuran(
                          color: _goldBright,
                          fontSize: 22,
                          height: 1.4,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const SizedBox(
                        width: 96,
                        height: 12,
                        child: CustomPaint(
                          painter: _GoldDividerPainter(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 84),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = [
      ('السور', Icons.mosque_rounded),
      ('الأجزاء', Icons.menu_book_rounded),
      ('المحفوظات', Icons.star_rounded),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _deepGreen.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: List.generate(tabs.length, (index) {
            final isSelected = _selectedTab == index;

            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    _selectedTab = index;
                    _searching = false;
                    if (index == 1) {
                      _readingMode = false;
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: isSelected
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [_goldBright, _gold, Color(0xFF9C7B32)],
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tabs[index].$2,
                        size: 17,
                        color: isSelected ? _green : _goldBright,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tabs[index].$1,
                        style: TextStyle(
                          color: isSelected ? _green : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: TextField(
        controller: _searchController,
        textDirection: ui.TextDirection.rtl,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'ابحث في آيات القرآن الكريم',
          hintStyle: const TextStyle(color: Colors.white60, fontSize: 13.5),
          prefixIcon: const Icon(Icons.search_rounded, color: _goldBright),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                      _searching = false;
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: _deepGreen.withValues(alpha: 0.95),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: _gold.withValues(alpha: 0.45)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: _goldBright, width: 1.4),
          ),
        ),
        onChanged: (value) {
          setState(() {
            _query = value;
            _searching = value.trim().length >= 2;
          });
        },
        onSubmitted: (value) {
          setState(() {
            _query = value;
            _searching = value.trim().isNotEmpty;
          });
        },
      ),
    );
  }

  Widget _buildSearchResults(List<_AyahResult> results) {
    if (results.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد نتائج مطابقة',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: _deepGreen.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withValues(alpha: 0.35)),
          ),
          child: ListTile(
            title: RichText(
              textAlign: TextAlign.right,
              textDirection: ui.TextDirection.rtl,
              text: _buildTashkeelTextSpan(
                item.text,
                baseStyle: GoogleFonts.amiriQuran(
                  fontSize: 21,
                  height: 2.0,
                  color: Colors.white,
                ),
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${quran.getSurahNameArabic(item.surah)} · الآية ${item.ayah}',
                style: const TextStyle(
                  color: _goldBright,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            onTap: () {
              _openSurah(item.surah, ayah: item.ayah);
            },
          ),
        );
      },
    );
  }

  Widget _buildTabContent() {
    if (_selectedTab == 0) {
      return _buildAyahList();
    }

    if (_selectedTab == 1) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: _showJuzPicker,
          icon: const Icon(Icons.menu_book_rounded),
          label: const Text(
            'اختر الجزء',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _green,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    final entries = _bookmarks.toList()..sort();

    if (entries.isEmpty) {
      return const Center(
        child: Text(
          'لم تحفظ أي آيات بعد',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
      children: entries.map((entry) {
        final parts = entry.split(':');
        final surah = int.tryParse(parts[0]) ?? 1;
        final ayah = int.tryParse(parts[1]) ?? 1;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: _deepGreen.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _gold.withValues(alpha: 0.35)),
          ),
          child: ListTile(
            leading: const Icon(Icons.bookmark_rounded, color: _goldBright),
            title: Text(
              quran.getSurahNameArabic(surah),
              style: GoogleFonts.amiriQuran(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'الآية $ayah',
              style: const TextStyle(color: Colors.white70),
            ),
            onTap: () => _openSurah(surah, ayah: ayah),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white70),
              onPressed: () => _toggleBookmark(surah, ayah),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDraggableHeader() {
    return GestureDetector(
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;

        if (velocity < -100) {
          setState(() => _headerExpanded = false);
        } else if (velocity > 100) {
          setState(() => _headerExpanded = true);
        }
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        child: _headerExpanded
            ? _buildHeader()
            : InkWell(
                onTap: () {
                  setState(() => _headerExpanded = true);
                },
                child: Container(
                  height: 46,
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _deepGreen.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _gold.withValues(alpha: 0.35)),
                  ),
                  child: const Center(
                    child: Text(
                      '⌄ إظهار مشغل التلاوة',
                      style: TextStyle(
                        color: _goldBright,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    final surahName = quran.getSurahNameArabic(_surah);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF173D2E),
            Color(0xFF0F2A1F),
            Color(0xFF0A1D15),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _gold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 158,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    _adhkarBgAssetPath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return CustomPaint(
                        painter: _MosqueScenePainter(),
                      );
                    },
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF0A1D15).withValues(alpha: 0.42),
                          const Color(0xFF0A1D15).withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                                                            padding: const EdgeInsets.fromLTRB(18, 12, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              RichText(
                                textAlign: TextAlign.right,
                                textDirection: ui.TextDirection.rtl,
                                text: _buildTashkeelTextSpan(
                                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                  baseStyle: GoogleFonts.amiriQuran(
                                    color: _goldBright,
                                    fontSize: 19,
                                    height: 1.7,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'رحلتك مع القرآن الكريم',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 88,
                          height: 88,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _StarRosettePainter(),
                                ),
                              ),
                              SizedBox(
                                width: 64,
                                height: 54,
                                child: CustomPaint(
                                  painter: _MoshafBookPainter(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1A3E2F),
                  Color(0xFF10281E),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _goldBright.withValues(alpha: 0.65),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'الآية $_lastAyah من ${quran.getVerseCount(_lastSurah)}',
                      style: const TextStyle(
                        color: _goldBright,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'متابعة القراءة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.menu_book_rounded,
                      color: _goldBright,
                      size: 19,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  quran.getSurahNameArabic(_lastSurah),
                  textAlign: TextAlign.right,
                  style: GoogleFonts.amiriQuran(
                    color: Colors.white,
                    fontSize: 25,
                    height: 1.6,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFF0D78C),
                          Color(0xFFD4B259),
                          Color(0xFF9E7B30),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await _loadSavedState();
                        _resumeReading();
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                      label: const Text(
                        'استكمال من آخر موضع',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: const Color(0xFF14281E),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${quran.getVerseCount(_surah)} آية',
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
              const Expanded(
                child: SizedBox(
                  height: 14,
                  child: CustomPaint(
                    painter: _GoldDividerPainter(),
                  ),
                ),
              ),
              Text(
                'سورة $surahName',
                style: GoogleFonts.amiriQuran(
                  color: _goldBright,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  height: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildDropdown<String>(
                  value: _selectedReciter,
                  items: _reciters.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(
                            e.value,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedReciter = value;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDropdown<int>(
                  value: _surah,
                  items: List.generate(
                    quran.totalSurahCount,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text(
                        quran.getSurahNameArabic(i + 1),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) _openSurah(value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF183A2C),
                  Color(0xFF0E251B),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _gold.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    DropdownButton<double>(
                      value: _playbackSpeed,
                      dropdownColor: _deepGreen,
                      underline: const SizedBox.shrink(),
                      iconEnabledColor: _goldBright,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                      items: [0.75, 1.0, 1.25, 1.5, 2.0]
                          .map(
                            (speed) => DropdownMenuItem<double>(
                              value: speed,
                              child: Text('${speed}x'),
                            ),
                          )
                          .toList(),
                      onChanged: (speed) async {
                        if (speed == null) return;
                        await _audioPlayer.setSpeed(speed);
                        if (!mounted) return;
                        setState(() {
                          _playbackSpeed = speed;
                        });
                      },
                    ),
                    IconButton(
                      onPressed: _playing
                          ? () => _audioPlayer.pause()
                          : (_audioDuration > Duration.zero
                              ? () => _audioPlayer.play()
                              : _downloadOrPlayAudio),
                      icon: Icon(
                        _playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: _goldBright,
                      ),
                    ),
                    IconButton(
                      onPressed: _downloading ? null : _downloadOrPlayAudio,
                      icon: Icon(
                        _downloading
                            ? Icons.downloading
                            : Icons.download_rounded,
                        color: _goldBright,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'استماع للتلاوة',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.headphones_rounded, color: _goldBright),
                  ],
                ),
                Slider(
                  value: _audioDuration.inMilliseconds > 0
                      ? _audioPosition.inMilliseconds
                          .clamp(0, _audioDuration.inMilliseconds)
                          .toDouble()
                      : 0,
                  max: _audioDuration.inMilliseconds > 0
                      ? _audioDuration.inMilliseconds.toDouble()
                      : 1,
                  activeColor: _goldBright,
                  inactiveColor: Colors.white24,
                  thumbColor: _goldBright,
                  overlayColor: WidgetStatePropertyAll(
                    _gold.withValues(alpha: 0.18),
                  ),
                  onChanged: _audioDuration > Duration.zero
                      ? (value) {
                          _audioPlayer.seek(
                            Duration(milliseconds: value.round()),
                          );
                        }
                      : null,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_audioDuration),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                    Text(
                      _formatDuration(_audioPosition),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
                if (_audioMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _audioMessage!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (_downloading) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: _downloadProgress,
                    color: _goldBright,
                    backgroundColor: Colors.white24,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _deepGreen,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withValues(alpha: 0.55)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: _deepGreen,
          iconEnabledColor: _goldBright,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildReaderView() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _readingMode = false;
                  });
                },
                icon: const Icon(Icons.arrow_forward_rounded, color: _goldBright),
              ),
              const Text(
                'القرآن الكريم',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildAyahList()),
      ],
    );
  }

  Widget _buildAyahList() {
    final count = quran.getVerseCount(_surah);

    return ListView.builder(
      key: ValueKey('surah-$_surah-$_startAyah'),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      itemCount: count - _startAyah + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: CustomPaint(
              painter: _SurahBannerOrnamentPainter(),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF163829),
                      Color(0xFF0E251B),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _goldBright.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 110,
                      height: 12,
                      child: CustomPaint(painter: _GoldDividerPainter()),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      quran.getSurahNameArabic(_surah),
                      style: GoogleFonts.amiriQuran(
                        fontSize: 28,
                        height: 1.6,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const SizedBox(
                      width: 110,
                      height: 12,
                      child: CustomPaint(painter: _GoldDividerPainter()),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${quran.getPlaceOfRevelation(_surah) == 'Makkah' ? 'مكية' : 'مدنية'} - ${quran.getVerseCount(_surah)} آية',
                      style: const TextStyle(
                        color: _goldBright,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_surah != 1 && _surah != 9)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: RichText(
                          textAlign: TextAlign.center,
                          textDirection: ui.TextDirection.rtl,
                          text: _buildTashkeelTextSpan(
                            quran.basmala,
                            baseStyle: GoogleFonts.amiriQuran(
                              fontSize: 23,
                              height: 2.0,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        final ayah = _startAyah + index - 1;
        final isBookmarked = _bookmarks.contains(_key(_surah, ayah));
        final rawVerse = quran.getVerse(
          _surah,
          ayah,
          verseEndSymbol: true,
        );
        final displayVerse = _cleanBasmalaFromVerse(_surah, ayah, rawVerse);

        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF143326),
                Color(0xFF0E251B),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _gold.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: CustomPaint(
                        painter: _AyahRosettePainter(),
                        child: Center(
                          child: Text(
                            '$ayah',
                            style: const TextStyle(
                              color: _goldBright,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'حفظ علامة',
                      onPressed: () => _toggleBookmark(_surah, ayah),
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          color: isBookmarked ? _goldBright : Colors.white70,
                          size: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حفظ موضع القراءة',
                      onPressed: () {
                        setState(() {
                          _startAyah = ayah;
                        });
                        _savePosition();
                      },
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Icon(
                          Icons.my_location_outlined,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                RichText(
                  textAlign: TextAlign.justify,
                  textDirection: ui.TextDirection.rtl,
                  text: _buildTashkeelTextSpan(
                    displayVerse,
                    baseStyle: GoogleFonts.amiriQuran(
                      fontSize: 24.5,
                      height: 2.05,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (quran.isSajdahVerse(_surah, ayah))
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(label: Text('آية سجدة')),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AyahResult {
  final int surah;
  final int ayah;
  final String text;

  const _AyahResult({
    required this.surah,
    required this.ayah,
    required this.text,
  });
}

class _MoshafBookPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final auraPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        size.width * 0.56,
        [
          _goldBright.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      );
    canvas.drawCircle(center, size.width * 0.56, auraPaint);

    final coverRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 6, size.width - 8, size.height - 10),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      coverRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF23523D),
            Color(0xFF0F291E),
          ],
        ).createShader(coverRect.outerRect),
    );
    canvas.drawRRect(
      coverRect,
      Paint()
        ..color = _goldBright.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final leftPage = Path()
      ..moveTo(size.width / 2, 12)
      ..quadraticBezierTo(size.width * 0.28, 9, 9, 13)
      ..lineTo(9, size.height - 9)
      ..quadraticBezierTo(size.width * 0.28, size.height - 11, size.width / 2, size.height - 8)
      ..close();

    final rightPage = Path()
      ..moveTo(size.width / 2, 12)
      ..quadraticBezierTo(size.width * 0.72, 9, size.width - 9, 13)
      ..lineTo(size.width - 9, size.height - 9)
      ..quadraticBezierTo(size.width * 0.72, size.height - 11, size.width / 2, size.height - 8)
      ..close();

    final pageFill = Paint()..color = const Color(0xFFF6EED4);
    final pageStroke = Paint()
      ..color = _gold.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawPath(leftPage, pageFill);
    canvas.drawPath(rightPage, pageFill);
    canvas.drawPath(leftPage, pageStroke);
    canvas.drawPath(rightPage, pageStroke);

    canvas.drawLine(
      Offset(size.width / 2, 11),
      Offset(size.width / 2, size.height - 7),
      Paint()
        ..color = _goldBright
        ..strokeWidth = 1.6,
    );

    final linePaint = Paint()
      ..color = _green.withValues(alpha: 0.45)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    for (final ratio in [0.36, 0.50, 0.64]) {
      final y = size.height * ratio;
      canvas.drawLine(Offset(14, y), Offset(size.width * 0.42, y), linePaint);
      canvas.drawLine(
        Offset(size.width * 0.58, y),
        Offset(size.width - 14, y),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TopArchOrnamentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _gold.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..moveTo(0, size.height - 6)
      ..lineTo(size.width * 0.30, size.height - 6)
      ..quadraticBezierTo(
        size.width * 0.40,
        size.height - 6,
        size.width * 0.50,
        4,
      )
      ..quadraticBezierTo(
        size.width * 0.60,
        size.height - 6,
        size.width * 0.70,
        size.height - 6,
      )
      ..lineTo(size.width, size.height - 6);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoldDividerPainter extends CustomPainter {
  const _GoldDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final midX = size.width / 2;
    final linePaint = Paint()
      ..color = _goldBright.withValues(alpha: 0.85)
      ..strokeWidth = 1.2;

    canvas.drawLine(Offset(6, midY), Offset(midX - 8, midY), linePaint);
    canvas.drawLine(
      Offset(midX + 8, midY),
      Offset(size.width - 6, midY),
      linePaint,
    );

    final diamond = Path()
      ..moveTo(midX, midY - 4)
      ..lineTo(midX + 5, midY)
      ..lineTo(midX, midY + 4)
      ..lineTo(midX - 5, midY)
      ..close();

    canvas.drawPath(diamond, Paint()..color = _goldBright);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MosqueScenePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.68, size.height * 0.42),
        size.width * 0.55,
        [
          const Color(0xFF3E8E63).withValues(alpha: 0.38),
          Colors.transparent,
        ],
      );
    canvas.drawRect(Offset.zero & size, glowPaint);

    final crescentCenter = Offset(size.width * 0.22, 26);
    canvas.drawCircle(
      crescentCenter,
      13,
      Paint()..color = _goldBright.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      crescentCenter.translate(5, -2),
      11.5,
      Paint()..color = const Color(0xFF153829),
    );

    final silhouettePaint = Paint()
      ..color = const Color(0xFF0A1D15).withValues(alpha: 0.78);
    final domeCenterX = size.width * 0.68;
    final baseY = size.height;

    canvas.drawRect(
      Rect.fromLTWH(domeCenterX - 65, baseY - 42, 130, 42),
      silhouettePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(domeCenterX, baseY - 42),
        width: 66,
        height: 58,
      ),
      math.pi,
      math.pi,
      true,
      silhouettePaint,
    );

    for (final dx in [-54.0, 54.0]) {
      canvas.drawRect(
        Rect.fromLTWH(domeCenterX + dx - 5, baseY - 82, 10, 82),
        silhouettePaint,
      );
      final cap = Path()
        ..moveTo(domeCenterX + dx - 7, baseY - 82)
        ..lineTo(domeCenterX + dx, baseY - 96)
        ..lineTo(domeCenterX + dx + 7, baseY - 82)
        ..close();
      canvas.drawPath(cap, silhouettePaint);
    }

    _drawLantern(canvas, Offset(16, 46));
    _drawLantern(canvas, Offset(size.width - 16, 46));
  }

  void _drawLantern(Canvas canvas, Offset top) {
    final stroke = Paint()
      ..color = _goldBright.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final glow = Paint()..color = _goldBright.withValues(alpha: 0.28);

    canvas.drawLine(Offset(top.dx, 0), top, stroke);
    final body = Rect.fromCenter(
      center: Offset(top.dx, top.dy + 16),
      width: 14,
      height: 24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(5)),
      glow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(5)),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarRosettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = _goldBright.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (int i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 6);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 52, height: 52),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AyahRosettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2 - 1;
    final inner = outer * 0.78;
    final path = Path();

    for (int i = 0; i < 16; i++) {
      final angle = (i * math.pi) / 8;
      final r = i.isEven ? outer : inner;
      final pt = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()..color = _gold.withValues(alpha: 0.16),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = _goldBright.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SurahBannerOrnamentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _goldBright.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const corner = 24.0;
    canvas.drawArc(
      const Rect.fromLTWH(2, 2, corner * 2, corner * 2),
      math.pi,
      math.pi / 2,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromLTWH(size.width - corner * 2 - 2, 2, corner * 2, corner * 2),
      -math.pi / 2,
      math.pi / 2,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
