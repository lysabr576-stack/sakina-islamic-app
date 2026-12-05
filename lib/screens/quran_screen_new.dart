import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

const Color _green = AppColors.background;
const Color _deepGreen = AppColors.surfaceElevated;
const Color _gold = AppColors.goldPrimary;
const Color _cream = AppColors.background;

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
    'basit': 'عبد الباسط عبد الصمد',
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
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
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

  Future<void> _downloadOrPlayAudio() async {
    if (_downloading) return;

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

      if (await file.exists()) {
        await _audioPlayer.setFilePath(file.path);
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

      final selectedName = _reciters[_selectedReciter];
      Map<String, dynamic>? selected;

      for (final item in reciters) {
        if (item is! Map) continue;

        final name = item['name']?.toString() ?? '';
        if (name.contains(selectedName ?? '')) {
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

      Map<String, dynamic>? selectedMoshaf;

      for (final item in moshafs) {
        if (item is! Map) continue;

        final surahList = item['surah_list']?.toString() ?? '';
        final available = surahList
            .split(',')
            .map((e) => e.trim())
            .contains(_surah.toString());

        if (available) {
          selectedMoshaf = Map<String, dynamic>.from(item);
          break;
        }
      }

      selectedMoshaf ??= Map<String, dynamic>.from(moshafs.first);

      final server = selectedMoshaf['server']?.toString() ?? '';
      if (server.isEmpty) {
        throw Exception('رابط التلاوة غير متاح');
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
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _deepGreen,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: _gold.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر الجزء',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _gold,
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
                            color: _gold.withValues(alpha: 0.4),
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

    ();
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final results = _searching ? _search(_query) : <_AyahResult>[];

    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'القرآن الكريم',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'الأجزاء',
            onPressed: _showJuzPicker,
            icon: const Icon(Icons.menu_book_rounded),
          ),
          IconButton(
            tooltip: 'المفضلة',
            onPressed: _showBookmarks,
            icon: const Icon(Icons.bookmark_rounded),
          ),
        ],
      ),
      body: ArabesqueBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildDraggableHeader(),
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
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ['السور', 'الأجزاء', 'المحفوظات'];

    return Row(
      children: List.generate(tabs.length, (index) {
        final isSelected = _selectedTab == index;

        return Expanded(
          child: InkWell(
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
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected
                    ? _gold.withValues(alpha: 0.14)
                    : Colors.transparent,
                border: Border(
                  bottom: BorderSide(
                    color: isSelected ? _gold : Colors.white12,
                    width: isSelected ? 2.5 : 1,
                  ),
                ),
              ),
              child: Text(
                tabs[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? _gold : Colors.white70,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: TextField(
        controller: _searchController,
        textDirection: TextDirection.rtl,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'ابحث في آيات القرآن الكريم',
          hintStyle: const TextStyle(color: Colors.white60, fontSize: 13.5),
          prefixIcon: const Icon(Icons.search, color: _gold),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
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
          fillColor: _deepGreen,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _gold.withValues(alpha: 0.25)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _gold, width: 1.2),
          ),
        ),
        onChanged: (value) {
          setState(() {
            _query = value;
            _searching = false;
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
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];

        return ListTile(
          title: Text(
            item.text,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 20,
              height: 1.8,
              color: Color(0xFFF6F3EB),
            ),
          ),
          subtitle: Text(
            '${quran.getSurahNameArabic(item.surah)} · الآية ${item.ayah}',
            style: const TextStyle(color: _gold),
          ),
          onTap: () {
            _openSurah(item.surah, ayah: item.ayah);
          },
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
          icon: const Icon(Icons.menu_book),
          label: const Text('اختر الجزء'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: _green,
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
      children: entries.map((entry) {
        final parts = entry.split(':');
        final surah = int.tryParse(parts[0]) ?? 1;
        final ayah = int.tryParse(parts[1]) ?? 1;

        return ListTile(
          leading: const Icon(Icons.bookmark, color: _gold),
          title: Text(
            quran.getSurahNameArabic(surah),
            style: const TextStyle(color: Colors.white),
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
                  height: 52,
                  width: double.infinity,
                  color: _deepGreen,
                  child: const Center(
                    child: Text(
                      '⌄ إظهار مشغل التلاوة',
                      style: TextStyle(
                        color: _gold,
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _deepGreen,
            _green,
          ],
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(26),
        ),
        border: Border(
          bottom: BorderSide(color: _gold.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'رحلتك مع القرآن الكريم',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _deepGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold.withValues(alpha: 0.55)),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: _gold,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: _deepGreen,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _gold.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.menu_book, color: _gold, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'متابعة القراءة',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      'الآية $_lastAyah من ${quran.getVerseCount(_lastSurah)}',
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  quran.getSurahNameArabic(_lastSurah),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await _loadSavedState();
                      _resumeReading();
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text(
                      'استكمال من آخر موضع',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _green,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'سورة $surahName',
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              Text(
                '${quran.getVerseCount(_surah)} آية',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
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
              const SizedBox(width: 10),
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
                            style: const TextStyle(fontSize: 13),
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
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _deepGreen,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: _gold.withValues(alpha: 0.4),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _gold.withValues(alpha: 0.08),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.headphones, color: _gold),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'استماع للتلاوة',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _downloading ? null : _downloadOrPlayAudio,
                      icon: Icon(
                        _downloading
                            ? Icons.downloading
                            : Icons.download_rounded,
                        color: _gold,
                      ),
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
                        color: _gold,
                      ),
                    ),
                    DropdownButton<double>(
                      value: _playbackSpeed,
                      dropdownColor: _deepGreen,
                      underline: const SizedBox.shrink(),
                      iconEnabledColor: _gold,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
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
                  activeColor: _gold,
                  inactiveColor: Colors.white24,
                  thumbColor: _gold,
                  overlayColor: WidgetStatePropertyAll(
                    _gold.withValues(alpha: 0.15),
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
                      _formatDuration(_audioPosition),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    Text(
                      _formatDuration(_audioDuration),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                                     Text(
                      _formatDuration(_audioDuration),
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                if (_audioMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _audioMessage!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (_downloading)
                  LinearProgressIndicator(
                    value: _downloadProgress,
                    color: _gold,
                    backgroundColor: Colors.white24,
                  ),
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withValues(alpha: 0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: _deepGreen,
          iconEnabledColor: _gold,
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
        Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  _readingMode = false;
                });
              },
              icon: const Icon(Icons.arrow_back, color: _gold),
            ),
            const Text(
              'القرآن الكريم',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Expanded(child: _buildAyahList()),
      ],
    );
  }

  Widget _buildAyahList() {
    final count = quran.getVerseCount(_surah);

    return ListView.builder(
      key: ValueKey('surah-$_surah-$_startAyah'),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      itemCount: count - _startAyah + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF112E24),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _gold.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 2,
                    color: _gold,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    quran.getSurahNameArabic(_surah),
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF6F3EB),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 70,
                    height: 2,
                    color: _gold,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${quran.getPlaceOfRevelation(_surah) == 'Makkah' ? 'مكية' : 'مدنية'} · ${quran.getVerseCount(_surah)} آيات',
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_surah != 1 && _surah != 9)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.8,
                          color: Color(0xFFF6F3EB),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        final ayah = _startAyah + index - 1;
        final isBookmarked = _bookmarks.contains(_key(_surah, ayah));

        return Card(
          color: const Color(0xFF112E24),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: _gold.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: 0.16),
                        border: Border.all(
                          color: _gold.withValues(alpha: 0.55),
                          width: 1,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$ayah',
                        style: const TextStyle(
                          color: _gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'حفظ علامة',
                      onPressed: () => _toggleBookmark(_surah, ayah),
                      icon: Icon(
                        isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                        color: isBookmarked ? _gold : Colors.white70,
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
                      icon: const Icon(
                        Icons.my_location_outlined,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                Text(
                  quran.getVerse(
                    _surah,
                    ayah,
                    verseEndSymbol: true,
                  ),
                                    textAlign: TextAlign.justify,
                  style: const TextStyle(
                    fontSize: 23,
                    height: 2.05,
                    fontFamily: 'quran',
                    color: Color(0xFFF6F3EB),
                  ),
                ),
                if (quran.isSajdahVerse(_surah, ayah))
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(label: Text('آية سجدة')),
                  ),
                
                const Divider(
                  color: Color(0x59C59B27),
                  thickness: 0.7,
                  height: 1,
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
