import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

const _green = Color(0xFF123D32);
const _gold = Color(0xFFC8A45D);

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final _searchController = TextEditingController();
  final _audioPlayer = AudioPlayer();
  String _selectedReciter = 'afs';
  int _selectedTopTab = 0;

final Map<String, String> _reciters = {
  'afs': 'مشاري العفاسي',
  'maher': 'ماهر المعيقلي',
  'yasser': 'ياسر الدوسري',
  'minshawi': 'محمد صديق المنشاوي',
  'basit': 'عبد الباسط عبد الصمد',
};
  int _surah = 1;
  int _startAyah = 1;
  int _lastSurah = 1;
  int _lastAyah = 1;
  String _query = '';
  bool _searching = false;
  bool _downloading = false;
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
  _audioPlayer.positionStream.listen((position) {
    if (mounted) {
      setState(() => _audioPosition = position);
    }
  });

  _audioPlayer.durationStream.listen((duration) {
    if (mounted && duration != null) {
      setState(() => _audioDuration = duration);
    }
  });
  }
  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('quran_bookmarks') ?? [];
    if (!mounted) return;
    setState(() {
      _lastSurah = prefs.getInt('quran_last_surah') ?? 1;
      _lastAyah = prefs.getInt('quran_last_ayah') ?? 1;
      _surah = _lastSurah.clamp(1, quran.totalSurahCount).toInt();
      _startAyah = _lastAyah.clamp(1, quran.getVerseCount(_surah)).toInt();
      _bookmarks.addAll(saved);
    });
  }

  Future<void> _savePosition(int surah, int ayah) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_last_surah', surah);
    await prefs.setInt('quran_last_ayah', ayah);
    if (!mounted) return;
    setState(() {
      _lastSurah = surah;
      _lastAyah = ayah;
    });
  }

  String _key(int surah, int ayah) => '$surah:$ayah';

  Future<void> _toggleBookmark(int surah, int ayah) async {
    final key = _key(surah, ayah);
    setState(() {
      if (!_bookmarks.add(key)) _bookmarks.remove(key);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quran_bookmarks', _bookmarks.toList());
  }

  void _openSurah(int number, {int ayah = 1}) {
    setState(() {
      _surah = number;
      _startAyah = ayah.clamp(1, quran.getVerseCount(number)).toInt();
      _query = '';
      _searchController.clear();
      _searching = false;
    });
    _savePosition(number, _startAyah);
  }

  List<_AyahResult> _search(String value) {
    final needle = _normalize(value);
    if (needle.isEmpty) return [];
    final results = <_AyahResult>[];
    for (var s = 1; s <= quran.totalSurahCount; s++) {
      final count = quran.getVerseCount(s);
      for (var a = 1; a <= count; a++) {
        final text = quran.getVerse(s, a, verseEndSymbol: false);
        if (_normalize(text).contains(needle)) {
          results.add(_AyahResult(s, a, text));
          if (results.length == 100) return results;
        }
      }
    }
    return results;
  }

  String _normalize(String value) => value
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll('أ', 'ا').replaceAll('إ', 'ا').replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  
Future<void> _downloadOrPlayAudio() async {
  final dir = await getApplicationDocumentsDirectory();
  final audioDir = Directory('${dir.path}/quran_audio');

  if (!await audioDir.exists()) {
    await audioDir.create(recursive: true);
  }

  final surahNumber = _surah.toString().padLeft(3, '0');
  final file = File(
    '${audioDir.path}/${_selectedReciter}_$surahNumber.mp3',
  );

  try {
    if (await file.exists()) {
      await _audioPlayer.setFilePath(file.path);
      await _audioPlayer.play();
      if (mounted) {
        setState(() => _audioMessage = 'تم تشغيل التلاوة المحفوظة');
      }
      return;
    }

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _audioMessage = 'جارٍ البحث عن القارئ وتحميل السورة...';
    });

    final response = await Dio().get(
      'https://www.mp3quran.net/api/v3/reciters?language=ar',
    );

    final reciters = response.data['reciters'] as List;

    final selectedName = _reciters[_selectedReciter] ?? '';

    final matches = reciters.where(
      (r) => r['name'].toString().contains(selectedName),
    ).toList();

    if (matches.isEmpty) {
      throw Exception('القارئ غير موجود');
    }

    final moshafs = matches.first['moshaf'] as List;

    if (moshafs.isEmpty) {
      throw Exception('لا يوجد مصحف صوتي');
    }

    final available = moshafs.where((m) {
      final surahs = m['surah_list'].toString().split(',');
      return surahs.contains(_surah.toString());
    }).toList();

    if (available.isEmpty) {
      throw Exception('السورة غير متاحة لهذا القارئ');
    }

    final server = available.first['server'].toString();
    final url = '$server$surahNumber.mp3';

    await Dio().download(
      url,
      file.path,
      onReceiveProgress: (received, total) {
        if (total > 0 && mounted) {
          setState(() {
            _downloadProgress = received / total;
          });
        }
      },
    );

    await _audioPlayer.setFilePath(file.path);
    await _audioPlayer.play();

    if (mounted) {
      setState(() {
        _audioMessage = 'تم تحميل السورة وتشغيلها بنجاح';
      });
    }
  } catch (e) {
    if (mounted) {
      setState(() {
        _audioMessage = 'تعذر تشغيل التلاوة. تحقق من الإنترنت وحاول مجددًا.';
      });
    }
  } finally {
    if (mounted) {
      setState(() => _downloading = false);
    }
  }
}
  

  Future<void> _showJuzPicker() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('اختر الجزء'),
        children: List.generate(30, (i) => SimpleDialogOption(
          onPressed: () => Navigator.pop(context, i + 1),
          child: Text('الجزء ${i + 1}'),
        )),
      ),
    );
    if (selected == null) return;
    final position = quran.getSurahAndVersesFromJuz(selected);
    final s = (position['surah'] ?? position['surahNumber'] ?? 1) as int;
    final a = (position['verse'] ?? position['verseNumber'] ?? 1) as int;
    _openSurah(s, ayah: a);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = _searching ? _search(_query) : const <_AyahResult>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('القرآن الكريم'),
        actions: [
          IconButton(tooltip: 'الأجزاء', onPressed: _showJuzPicker, icon: const Icon(Icons.view_list_rounded)),
          IconButton(tooltip: 'العلامات المرجعية', onPressed: _showBookmarks, icon: const Icon(Icons.bookmarks_outlined)),
        ],
      ),
      body: Column(children: [
        _buildHeader(),
        _buildTopTabs(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: TextField(
            controller: _searchController,
            textDirection: TextDirection.rtl,
            decoration: InputDecoration(
              hintText: 'ابحث في آيات القرآن الكريم',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(icon: const Icon(Icons.close), onPressed: () {
                _searchController.clear(); setState(() { _query = ''; _searching = false; });
              }),
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            onChanged: (value) => setState(() { _query = value; _searching = false; }),
            onSubmitted: (value) => setState(() { _query = value; _searching = value.trim().isNotEmpty; }),
          ),
        ),
        if (_searching)
          Expanded(child: results.isEmpty
              ? const Center(child: Text('لا توجد نتائج مطابقة'))
              : ListView.builder(itemCount: results.length, itemBuilder: (context, index) {
                  final item = results[index];
                  return ListTile(
                    title: Text(item.text, textAlign: TextAlign.right, style: const TextStyle(fontSize: 20, height: 1.8)),
                    subtitle: Text('${quran.getSurahNameArabic(item.surah)} · الآية ${item.ayah}'),
                    onTap: () => _openSurah(item.surah, ayah: item.ayah),
                  );
                }))
        else
          Expanded(child: _buildAyahList()),
      ]),
    );
  }

  Widget _buildHeader() {
    final saved = '${quran.getSurahNameArabic(_lastSurah)} · الآية $_lastAyah';
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_green, Color(0xFF1C5748)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('المصحف الشريف', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Text(quran.getSurahNameArabic(_surah), style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('${quran.getPlaceOfRevelation(_surah) == 'Makkah' ? 'مكية' : 'مدنية'} · ${quran.getVerseCount(_surah)} آية', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        DropdownButton<int>(
          value: _surah,
          isExpanded: true,
          dropdownColor: const Color(0xFF19483B),
          style: const TextStyle(color: Colors.white, fontSize: 16),
          underline: Container(height: 1, color: Colors.white38),
          iconEnabledColor: _gold,
          items: List.generate(quran.totalSurahCount, (i) => DropdownMenuItem(
            value: i + 1,
            child: Text('${i + 1}. ${quran.getSurahNameArabic(i + 1)}'),
          )),
          onChanged: (value) { if (value != null) _openSurah(value); },
        ),
        const SizedBox(height: 8),
DropdownButton<String>(
  value: _selectedReciter,
isExpanded: true,
dropdownColor: const Color(0xFF19483B),
style: const TextStyle(color: Colors.white, fontSize: 14),
iconEnabledColor: _gold,
items: _reciters.entries.map((entry) {
  return DropdownMenuItem<String>(
    value: entry.key,
    child: Text(entry.value),
  );
}).toList(),
onChanged: (value) {
  if (value != null) {
    setState(() {
      _selectedReciter = value;
      _audioMessage = 'تم اختيار القارئ: ${_reciters[value]}';
    });
  }
},
),
const SizedBox(height: 8),
Row(children: [
          Expanded(child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
            onPressed: () => _openSurah(_lastSurah, ayah: _lastAyah),
            icon: const Icon(Icons.bookmark_outline), label: Text('متابعة: $saved', overflow: TextOverflow.ellipsis),
          )),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'تحميل/تشغيل تلاوة السورة',
            style: IconButton.styleFrom(backgroundColor: _gold, foregroundColor: _green),
            onPressed: _downloading ? null : _downloadOrPlayAudio,
            icon: Icon(_downloading ? Icons.downloading : Icons.headphones),
          ),
        ]),
        if (_downloading) ...[
          const SizedBox(height: 8), LinearProgressIndicator(value: _downloadProgress, color: _gold, backgroundColor: Colors.white24),
        ],
        if (_audioMessage != null) Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_audioMessage!, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ),
        if (_audioDuration > Duration.zero) ...[
  const SizedBox(height: 12),
  Slider(
    value: _audioPosition.inSeconds
        .clamp(0, _audioDuration.inSeconds)
        .toDouble(),
    max: _audioDuration.inSeconds.toDouble(),
    activeColor: _gold,
    inactiveColor: Colors.white30,
    onChanged: (value) {
      _audioPlayer.seek(
        Duration(seconds: value.round()),
      );
    },
  ),
  Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        '${_audioPosition.inMinutes}:${_audioPosition.inSeconds.remainder(60).toString().padLeft(2, '0')}',
        style: const TextStyle(color: Colors.white70),
      ),
      Row(
        children: [
          IconButton(
            onPressed: () {
              final target = _audioPosition - const Duration(seconds: 10);
              _audioPlayer.seek(
                target < Duration.zero ? Duration.zero : target,
              );
            },
            icon: const Icon(Icons.replay_10, color: Colors.white),
          ),
                    IconButton(
            onPressed: () {
              if (_audioPlayer.playing) {
                _audioPlayer.pause();
              } else {
                _audioPlayer.play();
              }
            },
            icon: Icon(
              _audioPlayer.playing ? Icons.pause_circle : Icons.play_circle,
              color: Colors.white,
              size: 32,
            ),
          ),
          IconButton(
            onPressed: () {
              final target = _audioPosition + const Duration(seconds: 10);
              _audioPlayer.seek(
                target > _audioDuration ? _audioDuration : target,
              );
            },
            icon: const Icon(Icons.forward_10, color: Colors.white),
          ),
        ],
      ),
      Text(
        '${_audioDuration.inMinutes}:${_audioDuration.inSeconds.remainder(60).toString().padLeft(2, '0')}',
        style: const TextStyle(color: Colors.white70),
      ),
    ],
  ),
],
      ]),
    );
  }

   Widget _buildTopTabs() {
    final tabs = ['السور', 'الأجزاء', 'المفضلة'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (index) {
          final selected = _selectedTopTab == index;

          return GestureDetector(
            onTap: () => setState(() => _selectedTopTab = index),
            child: Column(
              children: [
                Text(
                  tabs[index],
                  style: TextStyle(
                    color: selected ? _gold : Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 3,
                  width: 35,
                  color: selected ? _gold : Colors.transparent,
                ),
              ],
            ),
          );
        }),
      ),
    );
   }
  Widget _buildAyahList() {
    final count = quran.getVerseCount(_surah);
    return ListView.builder(
      key: ValueKey('surah-$_surah'),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      itemCount: count + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Text(quran.getSurahNameArabic(_surah), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: _green)),
              if (_surah != 1 && _surah != 9)
                const Padding(padding: EdgeInsets.only(top: 10), child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', style: TextStyle(fontSize: 22, height: 1.8))),
            ]),
          );
        }
        final ayah = index;
        final isBookmarked = _bookmarks.contains(_key(_surah, ayah));
        return Card(
          margin: const EdgeInsets.only(bottom: 9),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(width: 32, height: 32, alignment: Alignment.center, decoration: BoxDecoration(color: _green.withOpacity(.09), shape: BoxShape.circle), child: Text('$ayah', style: const TextStyle(color: _green, fontWeight: FontWeight.bold))),
                const Spacer(),
                IconButton(visualDensity: VisualDensity.compact, tooltip: 'حفظ علامة', onPressed: () => _toggleBookmark(_surah, ayah), icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: isBookmarked ? _gold : null)),
                IconButton(visualDensity: VisualDensity.compact, tooltip: 'حفظ موضع القراءة', onPressed: () => _savePosition(_surah, ayah), icon: const Icon(Icons.my_location_outlined)),
              ]),
              Text(quran.getVerse(_surah, ayah, verseEndSymbol: true), textAlign: TextAlign.justify, style: const TextStyle(fontSize: 23, height: 2.05, fontFamily: 'serif')),
              if (quran.isSajdahVerse(_surah, ayah)) const Align(alignment: Alignment.centerLeft, child: Chip(label: Text('آية سجدة'))),
              if (ayah == _startAyah) const Align(alignment: Alignment.centerLeft, child: Text('موضع القراءة المحدد', style: TextStyle(color: _gold, fontSize: 11))),
            ]),
          ),
        );
      },
    );
  }

  void _showBookmarks() {
    final entries = _bookmarks.toList()..sort();
    showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(
      child: SizedBox(height: 420, child: Column(children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('العلامات المرجعية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
        Expanded(child: entries.isEmpty
            ? const Center(child: Text('لم تحفظ علامات بعد'))
            : ListView(children: entries.map((entry) {
                final parts = entry.split(':');
                final s = int.parse(parts[0]); final a = int.parse(parts[1]);
                return ListTile(
                  leading: const Icon(Icons.bookmark, color: _gold),
                  title: Text(quran.getSurahNameArabic(s)), subtitle: Text('الآية $a'),
                  onTap: () { Navigator.pop(context); _openSurah(s, ayah: a); },
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
                    await _toggleBookmark(s, a); if (context.mounted) Navigator.pop(context); _showBookmarks();
                  }),
                );
              }).toList())),
      ])),
    ));
  }
}

class _AyahResult {
  const _AyahResult(this.surah, this.ayah, this.text);
  final int surah;
  final int ayah;
  final String text;
}
