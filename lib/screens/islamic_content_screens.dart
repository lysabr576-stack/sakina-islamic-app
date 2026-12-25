
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quran/quran.dart' as quran;
import 'package:sakina/l10n/en_stories.dart';
import 'package:sakina/l10n/lang.dart';
import 'package:sakina/services/content_service.dart';

const Color _bgDark = Color(0xFF0A1E15);
const Color _cardTop = Color(0xFF1F4737);
const Color _cardBottom = Color(0xFF122B20);
const Color _gold = Color(0xFFD9BE6B);
const Color _goldBright = Color(0xFFE8CE82);

BoxDecoration _cardDeco({double alpha = 0.45}) => BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_cardTop, _cardBottom],
      ),
      border: Border.all(color: _gold.withValues(alpha: alpha), width: 1.1),
    );

class _ContentScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  const _ContentScaffold({
    required this.title,
    required this.body,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLang.dir,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D261B),
          foregroundColor: _goldBright,
          title: Text(
            title,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: actions,
        ),
        body: body,
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: _goldBright, size: 44),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _goldBright,
                side: BorderSide(color: _gold.withValues(alpha: 0.7)),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  final String label;
  final double? progress;
  const _LoadingView({required this.label, this.progress});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 140,
              child: LinearProgressIndicator(
                value: (progress != null && progress! > 0) ? progress : null,
                color: _goldBright,
                backgroundColor: _gold.withValues(alpha: 0.2),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

String _toArabicDigits(int n) {
  if (AppLang.isEn) return n.toString();
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

// ═════════════════════════ الأحاديث ═════════════════════════

class HadithBooksScreen extends StatefulWidget {
  const HadithBooksScreen({super.key});

  @override
  State<HadithBooksScreen> createState() => _HadithBooksScreenState();
}

class _HadithBooksScreenState extends State<HadithBooksScreen> {
  final Map<String, bool> _downloaded = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    for (final b in HadithRepo.books) {
      final d = await HadithRepo.isDownloaded(b);
      if (!mounted) return;
      setState(() => _downloaded[b.id] = d);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ContentScaffold(
      title: 'الأحاديث النبوية',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppLang.isEn
                ? 'A library of hadith from the major books. Each book is downloaded once online, then can be read offline.'
                : 'مكتبة أحاديث من أمهات الكتب. يُحمَّل الكتاب مرة واحدة بالإنترنت، ثم يُقرأ بعدها بدون اتصال.',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          for (final b in HadithRepo.books)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => HadithBookScreen(book: b),
                    ),
                  );
                  _refresh();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: _cardDeco(),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _goldBright.withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: _goldBright,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.displayTitle,
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              b.displaySubtitle,
                              style: GoogleFonts.cairo(
                                color: _goldBright.withValues(alpha: 0.85),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        (_downloaded[b.id] ?? false)
                            ? Icons.offline_pin_rounded
                            : Icons.cloud_download_outlined,
                        color: (_downloaded[b.id] ?? false)
                            ? Colors.lightGreenAccent
                            : Colors.white54,
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_left_rounded, color: _goldBright),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class HadithBookScreen extends StatefulWidget {
  final HadithBook book;
  const HadithBookScreen({super.key, required this.book});

  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  HadithBookData? _data;
  String? _error;
  double _progress = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _progress = 0;
    });
    try {
      final d = await HadithRepo.load(
        widget.book,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() => _data = d);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    Widget body;
    if (_error != null) {
      body = _ErrorView(message: _error!, onRetry: _load);
    } else if (data == null) {
      body = _LoadingView(
        label: AppLang.isEn
            ? 'Loading ${widget.book.displayTitle}…\nThis happens only once'
            : 'جاري تحميل ${widget.book.title}…\nيتم هذا مرة واحدة فقط',
        progress: _progress,
      );
    } else {
      final results = _query.trim().length >= 2
          ? data.search(_query)
          : const <HadithItem>[];
      final searching = _query.trim().length >= 2;
      final ids = data.sectionIds
          .where((id) => data.hadiths.any((h) => h.section == id))
          .toList();
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'ابحث في نص الأحاديث…',
                hintStyle: GoogleFonts.cairo(color: Colors.white54),
                prefixIcon: const Icon(Icons.search, color: _goldBright),
                filled: true,
                fillColor: _cardBottom,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _gold.withValues(alpha: 0.5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _gold.withValues(alpha: 0.4)),
                ),
              ),
            ),
          ),
          Expanded(
            child: searching
                ? (results.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد نتائج',
                          style: GoogleFonts.cairo(color: Colors.white70),
                        ),
                      )
                    : _HadithList(
                        items: results,
                        header: 'نتائج البحث (${_toArabicDigits(results.length)})',
                        bookTitle: widget.book.displayTitle,
                      ))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: ids.length,
                    itemBuilder: (_, i) {
                      final id = ids[i];
                      final count =
                          data.hadiths.where((h) => h.section == id).length;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => _ContentScaffold(
                                  title: data.sectionName(id),
                                  body: _HadithList(
                                    items: data.inSection(id),
                                    bookTitle: widget.book.displayTitle,
                                  ),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: _cardDeco(alpha: 0.3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    data.sectionName(id),
                                    style: GoogleFonts.cairo(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  AppLang.isEn ? '$count hadith' : '${_toArabicDigits(count)} حديث',
                                  style: GoogleFonts.cairo(
                                    color: _goldBright,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_left_rounded,
                                  color: _goldBright,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    }
    return _ContentScaffold(title: widget.book.title, body: body);
  }
}

class _HadithList extends StatelessWidget {
  final List<HadithItem> items;
  final String bookTitle;
  final String? header;
  const _HadithList({
    required this.items,
    required this.bookTitle,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final offset = header == null ? 0 : 1;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: items.length + offset,
      itemBuilder: (_, i) {
        if (header != null && i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              header!,
              style: GoogleFonts.cairo(color: _goldBright, fontSize: 13),
            ),
          );
        }
        final h = items[i - offset];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _cardDeco(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  h.text,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.9,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      AppLang.isEn
                          ? '$bookTitle · Hadith ${h.number}'
                          : '$bookTitle · حديث ${_toArabicDigits(h.number)}',
                      style: GoogleFonts.cairo(
                        color: _goldBright.withValues(alpha: 0.9),
                        fontSize: 11.5,
                      ),
                    ),
                    if (h.grade != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppLang.isEn ? (kEnGrades[h.grade!] ?? h.grade!) : h.grade!,
                          style: GoogleFonts.cairo(
                            color: _goldBright,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'نسخ',
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: _goldBright,
                        size: 19,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text:
                                AppLang.isEn
                                    ? '${h.text}\n— $bookTitle, Hadith ${h.number}\nSakina app'
                                    : '${h.text}\n— $bookTitle، حديث ${h.number}\nتطبيق سكينة',
                          ),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم نسخ الحديث',
                              style: GoogleFonts.cairo(),
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ═════════════════════════ التفسير ═════════════════════════

class TafsirScreen extends StatefulWidget {
  const TafsirScreen({super.key});

  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  TafsirEdition _edition = TafsirRepo.activeEditions.first;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = normalizeArabic(_query.trim());
    final surahs = <int>[
      for (var i = 1; i <= 114; i++)
        if (q.isEmpty ||
            normalizeArabic(surahNameOf(i)).contains(q) ||
            i.toString() == q)
          i,
    ];
    return _ContentScaffold(
      title: 'التفسير',
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              children: [
                for (final e in TafsirRepo.activeEditions)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(
                        e.title,
                        style: GoogleFonts.cairo(
                          color: _edition.slug == e.slug
                              ? const Color(0xFF0E2118)
                              : Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: _edition.slug == e.slug,
                      selectedColor: _goldBright,
                      backgroundColor: _cardBottom,
                      side: BorderSide(color: _gold.withValues(alpha: 0.5)),
                      onSelected: (_) => setState(() => _edition = e),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: GoogleFonts.cairo(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'ابحث عن سورة…',
                hintStyle: GoogleFonts.cairo(color: Colors.white54),
                prefixIcon: const Icon(Icons.search, color: _goldBright),
                filled: true,
                fillColor: _cardBottom,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _gold.withValues(alpha: 0.5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _gold.withValues(alpha: 0.4)),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              itemCount: surahs.length,
              itemBuilder: (_, i) {
                final s = surahs[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TafsirSurahScreen(surah: s, edition: _edition),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: _cardDeco(alpha: 0.3),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: _goldBright),
                            ),
                            child: Text(
                              _toArabicDigits(s),
                              style: GoogleFonts.cairo(
                                color: _goldBright,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppLang.isEn ? 'Surah ${quran.getSurahName(s)}' : 'سورة ${quran.getSurahNameArabic(s)}',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            AppLang.isEn
                                ? '${quran.getVerseCount(s)} verses'
                                : '${_toArabicDigits(quran.getVerseCount(s))} آية',
                            style: GoogleFonts.cairo(
                              color: _goldBright,
                              fontSize: 11.5,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left_rounded,
                            color: _goldBright,
                          ),
                        ],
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
  }
}

class TafsirSurahScreen extends StatefulWidget {
  final int surah;
  final TafsirEdition edition;
  const TafsirSurahScreen({
    super.key,
    required this.surah,
    required this.edition,
  });

  @override
  State<TafsirSurahScreen> createState() => _TafsirSurahScreenState();
}

class _TafsirSurahScreenState extends State<TafsirSurahScreen> {
  late TafsirEdition _edition = widget.edition;
  Map<int, String>? _tafsir;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _tafsir = null;
      _error = null;
    });
    try {
      final t = await TafsirRepo.loadSurah(_edition.slug, widget.surah);
      if (!mounted) return;
      setState(() => _tafsir = t);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AppLang.isEn
        ? 'Surah ${quran.getSurahName(widget.surah)}'
        : 'سورة ${quran.getSurahNameArabic(widget.surah)}';
    Widget body;
    if (_error != null) {
      body = _ErrorView(message: _error!, onRetry: _load);
    } else if (_tafsir == null) {
      body = _LoadingView(label: AppLang.isEn ? 'Loading ${_edition.title}…' : 'جاري تحميل ${_edition.title}…');
    } else {
      final t = _tafsir!;
      final count = quran.getVerseCount(widget.surah);
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: count,
        itemBuilder: (_, i) {
          final ayah = i + 1;
          final text = t[ayah];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: _cardDeco(alpha: 0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '﴿${quran.getVerse(widget.surah, ayah)}﴾',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      color: _goldBright,
                      fontSize: 21,
                      height: 2.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppLang.isEn ? 'Verse $ayah' : 'الآية ${_toArabicDigits(ayah)}',
                          style: GoogleFonts.cairo(
                            color: _goldBright,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    text ??
                        (AppLang.isEn
                            ? 'This verse is covered by the tafsir of the neighbouring verses in this edition.'
                            : 'هذه الآية مشمولة بتفسير الآيات المجاورة لها في هذا التفسير.'),
                    style: GoogleFonts.cairo(
                      color: text == null ? Colors.white54 : Colors.white,
                      fontSize: 15,
                      height: 1.9,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
    return _ContentScaffold(
      title: '$name · ${_edition.title}',
      actions: [
        PopupMenuButton<TafsirEdition>(
          icon: const Icon(Icons.swap_horiz_rounded, color: _goldBright),
          tooltip: 'تغيير التفسير',
          color: _cardBottom,
          onSelected: (e) {
            setState(() => _edition = e);
            _load();
          },
          itemBuilder: (_) => [
            for (final e in TafsirRepo.activeEditions)
              PopupMenuItem<TafsirEdition>(
                value: e,
                child: Text(
                  e.title,
                  style: GoogleFonts.cairo(color: Colors.white),
                ),
              ),
          ],
        ),
      ],
      body: body,
    );
  }
}

// ═════════════════════════ السيرة ═════════════════════════

class SeerahScreen extends StatelessWidget {
  final List<String>? onlyEras;
  final String title;
  const SeerahScreen({
    super.key,
    this.onlyEras,
    this.title = 'قصص السيرة',
  });

  @override
  Widget build(BuildContext context) {
    final eras = <String>[];
    for (final t in SeerahRepo.topics) {
      if (onlyEras != null
          ? !onlyEras!.contains(t.era)
          : (t.era == SeerahRepo.eraSahaba || t.era == SeerahRepo.eraTabiun)) {
        continue;
      }
      if (!eras.contains(t.era)) eras.add(t.era);
    }
    return _ContentScaffold(
      title: title,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppLang.isEn
                ? 'Biographies and topics from English Wikipedia. Loaded on first open, then readable offline.'
                : 'سير ومواضيع من ويكيبيديا العربية. تُحمَّل عند أول فتح ثم تُقرأ بدون إنترنت.',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12.5),
          ),
          for (final era in eras) ...[
            const SizedBox(height: 14),
            Text(
              AppLang.isEn ? (kEnEras[era] ?? era) : era,
              style: GoogleFonts.cairo(
                color: _goldBright,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < SeerahRepo.topics.length; i++)
              if (SeerahRepo.topics[i].era == era)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => SeerahArticleScreen(index: i),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: _cardDeco(alpha: 0.3),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            color: _goldBright,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              SeerahRepo.topics[i].displayTitle,
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left_rounded,
                            color: _goldBright,
                          ),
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

class SeerahArticleScreen extends StatefulWidget {
  final int index;
  const SeerahArticleScreen({super.key, required this.index});

  @override
  State<SeerahArticleScreen> createState() => _SeerahArticleScreenState();
}

class _SeerahArticleScreenState extends State<SeerahArticleScreen> {
  SeerahArticle? _article;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _article = null;
      _error = null;
    });
    try {
      final a = await SeerahRepo.load(widget.index);
      if (!mounted) return;
      setState(() => _article = a);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = SeerahRepo.topics[widget.index];
    Widget body;
    if (_error != null) {
      body = _ErrorView(message: _error!, onRetry: _load);
    } else if (_article == null) {
      body = const _LoadingView(label: 'جاري التحميل…');
    } else {
      final widgets = <Widget>[];
      for (final raw in _article!.text.split('\n')) {
        final line = raw.trim();
        if (line.isEmpty) continue;
        final m = RegExp(r'^(=+)\s*(.*?)\s*=+$').firstMatch(line);
        if (m != null) {
          widgets.add(Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 6),
            child: Text(
              m.group(2) ?? '',
              style: GoogleFonts.cairo(
                color: _goldBright,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ));
        } else {
          widgets.add(Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SelectableText(
              line,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 15.5,
                height: 1.95,
              ),
            ),
          ));
        }
      }
      body = ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
        children: [
          ...widgets,
          const SizedBox(height: 16),
          Text(
            AppLang.isEn
                ? 'Source: English Wikipedia (CC BY-SA license). Please consult established seerah books for more detail.'
                : 'المصدر: ويكيبيديا العربية (رخصة CC BY-SA). يُرجى مراجعة كتب السيرة المعتمدة للتوسع.',
            style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11.5),
          ),
        ],
      );
    }
    return _ContentScaffold(title: topic.displayTitle, body: body);
  }
}
