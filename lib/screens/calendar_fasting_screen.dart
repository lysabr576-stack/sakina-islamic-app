import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart' as m;
import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/hijri_util.dart';
import 'package:sakina/widgets/adhkar_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _gold = Color(0xFFD9BE6B);
const Color _goldBright = Color(0xFFE8CE82);
const Color _card = Color(0xFF123A2B);
const Color _cardDark = Color(0xFF0E2A1F);
const Color _green = Color(0xFF3DBE7A);
const Color _red = Color(0xFFE5554F);

const List<String> _weekdayNames = [
  'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];
const List<String> _gregMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];
// ترتيب أيام الأسبوع في الشبكة (السبت أولاً).
const List<String> _gridHeader = [
  'سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة',
];

String _key(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ───────────────────────── أنواع الصيام والمناسبات ─────────────────────────

class _FastType {
  final String id;
  final String label;
  final Color color;
  const _FastType(this.id, this.label, this.color);
}

const List<_FastType> _fastTypes = [
  _FastType('nafl', 'تطوع', _green),
  _FastType('ramadan', 'رمضان', _goldBright),
  _FastType('qada', 'قضاء', Color(0xFF58A6FF)),
  _FastType('nadhr', 'نذر', Color(0xFFB07CFF)),
  _FastType('kaffara', 'كفارة', Color(0xFFFF9A52)),
];

_FastType _typeOf(String? id) =>
    _fastTypes.firstWhere((t) => t.id == id, orElse: () => _fastTypes.first);

class _Occasion {
  final String name;
  final bool major;
  const _Occasion(this.name, {this.major = false});
}

/// مناسبات حسب (الشهر*100 + اليوم) الهجري.
const Map<int, _Occasion> _occasions = {
  101: _Occasion('رأس السنة الهجرية', major: true),
  109: _Occasion('تاسوعاء'),
  110: _Occasion('يوم عاشوراء', major: true),
  312: _Occasion('المولد النبوي (على المشهور)', major: true),
  727: _Occasion('ذكرى الإسراء والمعراج (على المشهور)'),
  901: _Occasion('أول رمضان', major: true),
  917: _Occasion('ذكرى غزوة بدر الكبرى'),
  921: _Occasion('ليلة وتر من العشر الأواخر'),
  923: _Occasion('ليلة وتر من العشر الأواخر'),
  925: _Occasion('ليلة وتر من العشر الأواخر'),
  927: _Occasion('ليلة وتر من العشر الأواخر'),
  929: _Occasion('ليلة وتر من العشر الأواخر'),
  1001: _Occasion('عيد الفطر المبارك', major: true),
  1209: _Occasion('يوم عرفة', major: true),
  1210: _Occasion('عيد الأضحى المبارك', major: true),
  1211: _Occasion('من أيام التشريق'),
  1212: _Occasion('من أيام التشريق'),
  1213: _Occasion('من أيام التشريق'),
};

class _Advice {
  final bool forbidden;
  final bool obligatory;
  final String? note;
  final List<String> tags;
  const _Advice({
    this.forbidden = false,
    this.obligatory = false,
    this.note,
    this.tags = const [],
  });
}

_Advice _adviceFor(DateTime date, HijriDate h) {
  final code = h.month * 100 + h.day;
  if (code == 1001) {
    return const _Advice(forbidden: true, note: 'يحرم صيام يوم عيد الفطر');
  }
  if (code == 1210) {
    return const _Advice(forbidden: true, note: 'يحرم صيام يوم عيد الأضحى');
  }
  if (code == 1211 || code == 1212 || code == 1213) {
    return const _Advice(
      forbidden: true,
      note: 'أيام التشريق: يحرم صيامها إلا لمن لم يجد الهدي في الحج',
    );
  }
  if (h.month == 9) {
    return const _Advice(
      obligatory: true,
      note: 'شهر رمضان: صيامه فرض على كل مسلم بالغ قادر',
    );
  }
  final tags = <String>[];
  if (code == 110 || code == 109) tags.add('عاشوراء');
  if (code == 1209) tags.add('يوم عرفة لغير الحاج');
  if (h.month == 12 && h.day <= 8) tags.add('العشر الأوائل من ذي الحجة');
  if (h.month == 10 && h.day >= 2) tags.add('ستة أيام من شوال');
  if (h.day >= 13 && h.day <= 15 && code != 1213) tags.add('الأيام البيض');
  if (date.weekday == DateTime.monday || date.weekday == DateTime.thursday) {
    tags.add('الاثنين والخميس');
  }
  if (h.month == 1 && !tags.contains('عاشوراء')) tags.add('شهر الله المحرم');
  if (h.month == 8) tags.add('الإكثار من الصيام في شعبان');
  String? note;
  if (date.weekday == DateTime.friday) {
    note = 'يُكره إفراد يوم الجمعة بالصيام، إلا أن يوافق عادة أو يُضمّ إليه غيره';
  }
  return _Advice(tags: tags, note: note);
}

// ───────────────────────── طبقة البيانات ─────────────────────────

class _FastingData extends ChangeNotifier {
  static const String _typesKey = 'sakina_fasting_v2';
  static const String _notesKey = 'sakina_fasting_notes_v2';
  static const String _qadaKey = 'sakina_qada_owed';
  static const String _adjustKey = 'sakina_hijri_adjust';
  static const String _legacyDays = 'sakina_fasted_days_v1';
  static const String _legacyNotePrefix = 'sakina_calendar_note_';

  final Map<String, String> types = {};
  final Map<String, String> notes = {};
  int qadaOwed = 0;
  int adjust = 1;
  bool loaded = false;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      adjust = (p.getInt(_adjustKey) ?? 1).clamp(-2, 2);
      qadaOwed = p.getInt(_qadaKey) ?? 0;
      final rawTypes = p.getString(_typesKey);
      final rawNotes = p.getString(_notesKey);
      if (rawTypes != null) {
        final m = jsonDecode(rawTypes);
        if (m is Map) {
          m.forEach((k, v) => types['$k'] = '$v');
        }
      } else {
        // ترحيل بيانات النسخة القديمة.
        for (final k in p.getStringList(_legacyDays) ?? const <String>[]) {
          if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(k)) types[k] = 'nafl';
        }
      }
      if (rawNotes != null) {
        final m = jsonDecode(rawNotes);
        if (m is Map) {
          m.forEach((k, v) => notes['$k'] = '$v');
        }
      } else {
        for (final k in p.getKeys()) {
          if (!k.startsWith(_legacyNotePrefix)) continue;
          final d = k.substring(_legacyNotePrefix.length);
          final v = p.getString(k) ?? '';
          if (v.trim().isNotEmpty &&
              RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) {
            notes[d] = v;
          }
        }
      }
    } catch (_) {}
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_typesKey, jsonEncode(types));
      await p.setString(_notesKey, jsonEncode(notes));
      await p.setInt(_qadaKey, qadaOwed);
      await p.setInt(_adjustKey, adjust);
    } catch (_) {}
  }

  void setType(DateTime d, String? type) {
    final k = _key(d);
    final old = types[k];
    if (old == type) return;
    if (old == 'qada') qadaOwed++;
    if (type == null) {
      types.remove(k);
    } else {
      types[k] = type;
      if (type == 'qada' && qadaOwed > 0) qadaOwed--;
    }
    notifyListeners();
    _save();
  }

  void setNote(DateTime d, String text) {
    final k = _key(d);
    if (text.trim().isEmpty) {
      notes.remove(k);
    } else {
      notes[k] = text.trim();
    }
    notifyListeners();
    _save();
  }

  void setQada(int v) {
    qadaOwed = v.clamp(0, 999);
    notifyListeners();
    _save();
  }

  void setAdjust(int v) {
    adjust = v.clamp(-2, 2);
    notifyListeners();
    _save();
  }

  HijriDate hijri(DateTime d) => HijriDate.from(d, adjust: adjust);

  bool fasted(DateTime d) => types.containsKey(_key(d));

  int get streak {
    var d = _day(DateTime.now());
    if (!fasted(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (fasted(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
      if (n > 4000) break;
    }
    return n;
  }

  int countWhere(bool Function(DateTime d, HijriDate h) test) {
    var n = 0;
    for (final k in types.keys) {
      final d = DateTime.tryParse(k);
      if (d == null) continue;
      if (test(d, hijri(d))) n++;
    }
    return n;
  }
}

// ───────────────────────── الشاشة الرئيسية ─────────────────────────

class FastingCalendarScreen extends StatefulWidget {
  final TimeOfDay imsakTime;
  final TimeOfDay iftarTime;

  const FastingCalendarScreen({
    super.key,
    this.imsakTime = const TimeOfDay(hour: 5, minute: 8),
    this.iftarTime = const TimeOfDay(hour: 16, minute: 56),
  });

  @override
  State<FastingCalendarScreen> createState() => _FastingCalendarScreenState();
}

class _FastingCalendarScreenState extends State<FastingCalendarScreen> {
  final _FastingData _data = _FastingData();
  int _tab = 0;
  DateTime _selected = _day(DateTime.now());
  final PageController _pager = PageController(initialPage: _basePage);
  int _page = _basePage;
  final TextEditingController _noteCtrl = TextEditingController();
  final FocusNode _noteFocus = FocusNode();

  static const int _basePage = 1200;

  DateTime get _today => _day(DateTime.now());

  DateTime _monthOf(int page) {
    final t = _today;
    return DateTime(t.year, t.month + (page - _basePage), 1);
  }

  @override
  void initState() {
    super.initState();
    _data.addListener(_onData);
    _data.load().then((_) {
      if (mounted) _syncNote();
    });
    _noteFocus.addListener(() {
      if (!_noteFocus.hasFocus) _commitNote();
    });
  }

  @override
  void dispose() {
    _commitNote();
    _data.removeListener(_onData);
    _data.dispose();
    _pager.dispose();
    _noteCtrl.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  void _onData() {
    if (mounted) setState(() {});
  }

  void _syncNote() {
    _noteCtrl.text = _data.notes[_key(_selected)] ?? '';
  }

  void _commitNote() {
    if (!_data.loaded) return;
    final cur = _data.notes[_key(_selected)] ?? '';
    if (cur != _noteCtrl.text.trim()) _data.setNote(_selected, _noteCtrl.text);
  }

  void _select(DateTime d) {
    _commitNote();
    HapticFeedback.selectionClick();
    setState(() => _selected = _day(d));
    _syncNote();
  }

  void _goToday() {
    _commitNote();
    setState(() => _selected = _today);
    _syncNote();
    _pager.animateToPage(
      _basePage,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  void _openDayInCalendar(DateTime d) {
    _commitNote();
    final t = _today;
    final page = _basePage + (d.year - t.year) * 12 + (d.month - t.month);
    setState(() {
      _tab = 0;
      _selected = _day(d);
    });
    _syncNote();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pager.hasClients) _pager.jumpToPage(page);
    });
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg, style: GoogleFonts.cairo())));
  }

  void _toggleFast(DateTime d, String type) {
    final h = _data.hijri(d);
    final adv = _adviceFor(d, h);
    if (d.isAfter(_today)) {
      _toast('لا يمكن تسجيل صيام يوم لم يأتِ بعد');
      return;
    }
    if (adv.forbidden && _data.types[_key(d)] == null) {
      _toast(adv.note ?? 'يحرم الصيام في هذا اليوم');
      return;
    }
    HapticFeedback.mediumImpact();
    _data.setType(d, _data.types[_key(d)] == type ? null : type);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLang.dir,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1E15),
        body: AdhkarBackground(
          child: SafeArea(
            child: Column(
              children: [
                _topBar(),
                _tabs(),
                const SizedBox(height: 6),
                Expanded(
                  child: !_data.loaded
                      ? const Center(
                          child: CircularProgressIndicator(color: _goldBright),
                        )
                      : (_tab == 0 ? _calendarTab() : _fastingTab()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_forward_rounded, color: _goldBright),
            tooltip: tr('رجوع'),
          ),
          Expanded(
            child: Text(
              'التقويم والصيام',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: _goldBright,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            onPressed: _showAdjustSheet,
            icon: const Icon(Icons.tune_rounded, color: _goldBright),
            tooltip: tr('تصحيح التاريخ الهجري'),
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget item(int i, String label, IconData icon) {
      final sel = _tab == i;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            _commitNote();
            setState(() => _tab = i);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: sel ? _gold.withValues(alpha: 0.9) : _cardDark,
              border: Border.all(
                color: sel ? _goldBright : _gold.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 19,
                    color: sel ? const Color(0xFF10261B) : _goldBright),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.cairo(
                    color: sel ? const Color(0xFF10261B) : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          item(0, 'التقويم', Icons.calendar_month_rounded),
          const SizedBox(width: 10),
          item(1, 'الصيام', Icons.nights_stay_rounded),
        ],
      ),
    );
  }

  // ───────────── تبويب التقويم ─────────────

  Widget _calendarTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
      children: [
        _monthHeader(),
        const SizedBox(height: 8),
        _gridHeaderRow(),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, c) {
            final cellW = c.maxWidth / 7;
            final cellH = cellW * 1.12;
            return SizedBox(
              height: cellH * 6,
              child: PageView.builder(
                controller: _pager,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (_, page) => _monthGrid(_monthOf(page), cellW, cellH),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        _legend(),
        const SizedBox(height: 12),
        _dayPanel(),
      ],
    );
  }

  Widget _monthHeader() {
    final m = _monthOf(_page);
    final last = DateTime(m.year, m.month + 1, 0);
    final a = _data.hijri(m);
    final b = _data.hijri(last);
    final String hTitle;
    if (a.month == b.month && a.year == b.year) {
      hTitle = '${a.monthName} ${a.year} هـ';
    } else if (a.year == b.year) {
      hTitle = '${a.monthName} - ${b.monthName} ${b.year} هـ';
    } else {
      hTitle = '${a.monthName} ${a.year} - ${b.monthName} ${b.year} هـ';
    }
    final isCurrent = _page == _basePage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _cardDark.withValues(alpha: 0.85),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _pager.previousPage(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
            icon: const Icon(Icons.chevron_right_rounded,
                color: _goldBright, size: 30),
            tooltip: tr('الشهر السابق'),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  hTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    color: _goldBright,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_gregMonths[m.month - 1]} ${m.year} م',
                  style: GoogleFonts.cairo(
                      color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (!isCurrent || !_sameDay(_selected, _today))
            IconButton(
              onPressed: _goToday,
              icon: const Icon(Icons.today_rounded, color: _goldBright),
              tooltip: tr('اليوم'),
            ),
          IconButton(
            onPressed: () => _pager.nextPage(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
            icon: const Icon(Icons.chevron_left_rounded,
                color: _goldBright, size: 30),
            tooltip: tr('الشهر التالي'),
          ),
        ],
      ),
    );
  }

  Widget _gridHeaderRow() {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Text(
              _gridHeader[i],
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: i == 6 ? _goldBright : Colors.white60,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _monthGrid(DateTime month, double cellW, double cellH) {
    final first = DateTime(month.year, month.month, 1);
    final count = DateTime(month.year, month.month + 1, 0).day;
    // السبت = 0 ... الجمعة = 6
    final lead = (first.weekday + 1) % 7;
    final rows = <Widget>[];
    for (var r = 0; r < 6; r++) {
      final cells = <Widget>[];
      for (var c = 0; c < 7; c++) {
        final idx = r * 7 + c - lead;
        if (idx < 0 || idx >= count) {
          cells.add(SizedBox(width: cellW, height: cellH));
        } else {
          cells.add(SizedBox(
            width: cellW,
            height: cellH,
            child: _dayCell(DateTime(month.year, month.month, idx + 1)),
          ));
        }
      }
      rows.add(Row(children: cells));
    }
    return Column(children: rows);
  }

  Widget _dayCell(DateTime d) {
    final h = _data.hijri(d);
    final today = _sameDay(d, _today);
    final sel = _sameDay(d, _selected);
    final type = _data.types[_key(d)];
    final adv = _adviceFor(d, h);
    final occ = _occasions[h.month * 100 + h.day];
    final hasNote = (_data.notes[_key(d)] ?? '').isNotEmpty;
    final fastColor = type == null ? null : _typeOf(type).color;
    final isFri = d.weekday == DateTime.friday;

    Color bg = Colors.transparent;
    if (fastColor != null) {
      bg = fastColor.withValues(alpha: 0.30);
    } else if (adv.obligatory) {
      bg = _gold.withValues(alpha: 0.08);
    }
    if (sel) bg = _gold.withValues(alpha: 0.92);

    final textColor = sel
        ? const Color(0xFF10261B)
        : (isFri ? _goldBright : Colors.white);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _select(d),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: today ? _goldBright : Colors.transparent,
            width: today ? 1.8 : 0,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${h.day}',
                    style: GoogleFonts.cairo(
                      color: textColor,
                      fontSize: 16.5,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${d.day}',
                    style: GoogleFonts.cairo(
                      color: sel
                          ? const Color(0xFF10261B).withValues(alpha: 0.75)
                          : Colors.white54,
                      fontSize: 10,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 4,
              right: 5,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (occ != null)
                    _dot(occ.major ? _goldBright : _gold.withValues(alpha: 0.7),
                        sel),
                  if (hasNote) _dot(const Color(0xFF58A6FF), sel),
                ],
              ),
            ),
            if (type != null)
              Positioned(
                bottom: 3,
                left: 0,
                right: 0,
                child: Icon(Icons.check_circle_rounded,
                    size: 11,
                    color: sel ? const Color(0xFF10261B) : fastColor),
              ),
            if (adv.forbidden && type == null)
              Positioned(
                bottom: 3,
                left: 0,
                right: 0,
                child: Icon(Icons.block_rounded,
                    size: 11, color: sel ? const Color(0xFF10261B) : _red),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c, bool sel) => Container(
        width: 6,
        height: 6,
        margin: const EdgeInsets.only(left: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: sel ? const Color(0xFF10261B) : c,
        ),
      );

  Widget _legend() {
    Widget item(Widget leading, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            leading,
            const SizedBox(width: 4),
            Text(t,
                style: GoogleFonts.cairo(color: Colors.white60, fontSize: 10.5)),
          ],
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 4,
      children: [
        item(_dot(_goldBright, false), 'مناسبة'),
        item(_dot(const Color(0xFF58A6FF), false), 'ملاحظة'),
        item(const Icon(Icons.check_circle_rounded, size: 12, color: _green),
            'يوم صيام'),
        item(const Icon(Icons.block_rounded, size: 12, color: _red),
            'يحرم صيامه'),
      ],
    );
  }

  Widget _dayPanel() {
    final d = _selected;
    final h = _data.hijri(d);
    final adv = _adviceFor(d, h);
    final occ = _occasions[h.month * 100 + h.day];
    final cur = _data.types[_key(d)];
    final future = d.isAfter(_today);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_weekdayNames[d.weekday - 1]}  ${h.day} ${h.monthName} ${h.year} هـ',
            style: GoogleFonts.cairo(
                color: _goldBright, fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Text(
            '${d.day} ${_gregMonths[d.month - 1]} ${d.year} م',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12.5),
          ),
          if (occ != null) ...[
            const SizedBox(height: 8),
            _pill(Icons.star_rounded, occ.name, _gold),
          ],
          if (adv.obligatory || adv.forbidden || adv.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (adv.obligatory)
                  _pill(Icons.verified_rounded, 'صيام واجب', _goldBright),
                if (adv.forbidden)
                  _pill(Icons.block_rounded, 'يحرم الصيام', _red),
                for (final t in adv.tags)
                  _pill(Icons.thumb_up_alt_outlined, 'مستحب: $t', _green),
              ],
            ),
          ],
          if (adv.note != null) ...[
            const SizedBox(height: 8),
            Text(adv.note!,
                style: GoogleFonts.cairo(
                    color: Colors.white70, fontSize: 12, height: 1.6)),
          ],
          const SizedBox(height: 12),
          Text('تسجيل الصيام',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _fastTypes)
                _typeChip(t, cur == t.id, future, () => _toggleFast(d, t.id)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            focusNode: _noteFocus,
            minLines: 1,
            maxLines: 3,
            style: GoogleFonts.cairo(color: Colors.white, fontSize: 13.5),
            onSubmitted: (_) => _commitNote(),
            decoration: InputDecoration(
              hintText: tr('ملاحظة لهذا اليوم…'),
              hintStyle: GoogleFonts.cairo(color: Colors.white38),
              prefixIcon: const Icon(Icons.edit_note_rounded,
                  color: _goldBright),
              filled: true,
              fillColor: _cardDark,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(text,
                  style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _typeChip(
      _FastType t, bool selected, bool disabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.45 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: selected ? t.color : _cardDark,
            border: Border.all(color: t.color, width: 1.3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 16,
                color: selected ? const Color(0xFF10261B) : t.color,
              ),
              const SizedBox(width: 5),
              Text(
                t.label,
                style: GoogleFonts.cairo(
                  color: selected ? const Color(0xFF10261B) : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── تبويب الصيام ─────────────

  Widget _fastingTab() {
    final today = _today;
    final hToday = _data.hijri(today);
    final monthCount = _data.countWhere(
        (d, h) => h.year == hToday.year && h.month == hToday.month);
    final yearCount = _data.countWhere((d, h) => h.year == hToday.year);
    final ramadanCount =
        _data.countWhere((d, h) => h.year == hToday.year && h.month == 9);
    final total = _data.types.length;
    final upcoming = _upcoming();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
      children: [
        _CountdownCard(imsak: widget.imsakTime, iftar: widget.iftarTime),
        const SizedBox(height: 12),
        _todayFastCard(),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _stat(Icons.local_fire_department_rounded, 'سلسلة متواصلة',
                  '${_data.streak}', 'يوم')),
          const SizedBox(width: 8),
          Expanded(
              child: _stat(Icons.calendar_view_month_rounded,
                  'هذا الشهر (${hToday.monthName})', '$monthCount', 'يوم')),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _stat(Icons.event_available_rounded,
                  'هذا العام ${hToday.year}', '$yearCount', 'يوم')),
          const SizedBox(width: 8),
          Expanded(
              child: _stat(Icons.all_inclusive_rounded, 'الإجمالي', '$total',
                  'يوم')),
        ]),
        const SizedBox(height: 12),
        _ramadanCard(ramadanCount),
        const SizedBox(height: 12),
        _qadaCard(),
        const SizedBox(height: 12),
        _heatmap(),
        const SizedBox(height: 12),
        _upcomingCard(upcoming),
      ],
    );
  }

  Widget _todayFastCard() {
    final d = _today;
    final h = _data.hijri(d);
    final adv = _adviceFor(d, h);
    final cur = _data.types[_key(d)];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F4737), Color(0xFF122B20)],
        ),
        border: Border.all(color: _gold.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'اليوم: ${_weekdayNames[d.weekday - 1]} ${h.day} ${h.monthName}',
                  style: GoogleFonts.cairo(
                      color: _goldBright,
                      fontSize: 16,
                      fontWeight: FontWeight.w800),
                ),
              ),
              if (cur != null)
                _pill(Icons.check_circle_rounded, 'صائم · ${_typeOf(cur).label}',
                    _typeOf(cur).color),
            ],
          ),
          if (adv.forbidden)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(adv.note ?? '',
                  style: GoogleFonts.cairo(color: _red, fontSize: 12.5)),
            )
          else if (adv.obligatory)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('يوم من رمضان: صيامه واجب',
                  style: GoogleFonts.cairo(
                      color: _goldBright, fontSize: 12.5)),
            )
          else if (adv.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('يُستحب صيامه: ${adv.tags.join(' · ')}',
                  style: GoogleFonts.cairo(color: _green, fontSize: 12.5)),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: cur == null ? _gold : _cardDark,
                foregroundColor:
                    cur == null ? const Color(0xFF10261B) : _goldBright,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: _gold.withValues(alpha: 0.7)),
                ),
              ),
              onPressed: () {
                if (cur != null) {
                  _toggleFast(d, cur);
                } else {
                  _toggleFast(d, adv.obligatory ? 'ramadan' : 'nafl');
                }
              },
              icon: Icon(cur == null
                  ? Icons.check_rounded
                  : Icons.undo_rounded),
              label: Text(
                cur == null ? 'سجّل صيام اليوم' : 'إلغاء تسجيل اليوم',
                style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, String value, String unit) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _goldBright, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                        color: Colors.white60, fontSize: 11)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(value,
                        style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Text(unit,
                        style: GoogleFonts.cairo(
                            color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ramadanCard(int count) {
    final c = count.clamp(0, 30);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.nights_stay_rounded, color: _goldBright),
              const SizedBox(width: 8),
              Expanded(
                child: Text('صيام رمضان هذا العام',
                    style: GoogleFonts.cairo(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              Text('$c / 30',
                  style: GoogleFonts.cairo(
                      color: _goldBright, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: c / 30,
              minHeight: 10,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(_goldBright),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qadaCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: const Color(0xFF58A6FF).withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.restore_rounded, color: Color(0xFF58A6FF)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('أيام القضاء المتبقية عليّ',
                    style: GoogleFonts.cairo(
                        color: Colors.white, fontWeight: FontWeight.w800)),
                Text('تُنقص تلقائياً عند تسجيل يوم بنوع «قضاء»',
                    style: GoogleFonts.cairo(
                        color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _data.setQada(_data.qadaOwed - 1),
            icon: const Icon(Icons.remove_circle_outline_rounded,
                color: _goldBright),
          ),
          Text('${_data.qadaOwed}',
              style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          IconButton(
            onPressed: () => _data.setQada(_data.qadaOwed + 1),
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: _goldBright),
          ),
        ],
      ),
    );
  }

  Widget _heatmap() {
    final days = List<DateTime>.generate(
      28,
      (i) => _today.subtract(Duration(days: 27 - i)),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('آخر 28 يوماً',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in days)
                GestureDetector(
                  onTap: () => _openDayInCalendar(d),
                  child: Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: _data.fasted(d)
                          ? _typeOf(_data.types[_key(d)]).color
                          : Colors.white10,
                      border: _sameDay(d, _today)
                          ? Border.all(color: _goldBright, width: 1.6)
                          : null,
                    ),
                    child: Text(
                      '${d.day}',
                      style: GoogleFonts.cairo(
                        color: _data.fasted(d)
                            ? const Color(0xFF10261B)
                            : Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<MapEntry<DateTime, _Advice>> _upcoming() {
    final out = <MapEntry<DateTime, _Advice>>[];
    for (var i = 0; i < 60 && out.length < 8; i++) {
      final d = _today.add(Duration(days: i));
      final adv = _adviceFor(d, _data.hijri(d));
      if (adv.forbidden || adv.obligatory || adv.tags.isEmpty) continue;
      out.add(MapEntry(d, adv));
    }
    return out;
  }

  Widget _upcomingCard(List<MapEntry<DateTime, _Advice>> list) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('أقرب أيام الصيام المستحب',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text('لا توجد أيام قريبة.',
                style: GoogleFonts.cairo(color: Colors.white60)),
          for (final e in list)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openDayInCalendar(e.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: _cardDark,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _gold.withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        children: [
                          Text('${e.key.day}',
                              style: GoogleFonts.cairo(
                                  color: _goldBright,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1)),
                          Text(_gregMonths[e.key.month - 1],
                              style: GoogleFonts.cairo(
                                  color: Colors.white54,
                                  fontSize: 9.5,
                                  height: 1.1)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _sameDay(e.key, _today)
                                ? 'اليوم'
                                : _weekdayNames[e.key.weekday - 1],
                            style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13),
                          ),
                          Text(e.value.tags.join(' · '),
                              style: GoogleFonts.cairo(
                                  color: _green, fontSize: 11.5)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left_rounded,
                        color: Colors.white38),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── تصحيح التاريخ الهجري ─────────────

  void _showAdjustSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: AppLang.dir,
        child: AnimatedBuilder(
          animation: _data,
          builder: (_, __) {
            final h = _data.hijri(_today);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تصحيح التاريخ الهجري',
                      style: GoogleFonts.cairo(
                          color: _goldBright,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    'الحساب الجدولي قد يختلف يوماً عن رؤية الهلال في بلدك. '
                    'عدّل القيمة حتى يطابق تاريخ اليوم ما تعتمده.',
                    style: GoogleFonts.cairo(
                        color: Colors.white70, fontSize: 12.5, height: 1.6),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      'اليوم: ${h.day} ${h.monthName} ${h.year} هـ',
                      style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => _data.setAdjust(_data.adjust - 1),
                        icon: const Icon(Icons.remove_circle_outline_rounded,
                            color: _goldBright, size: 34),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          _data.adjust == 0
                              ? 'بدون'
                              : (_data.adjust > 0
                                  ? '+${_data.adjust} يوم'
                                  : '${_data.adjust} يوم'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                              color: _goldBright,
                              fontSize: 17,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _data.setAdjust(_data.adjust + 1),
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            color: _goldBright, size: 34),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ───────────────────────── عدّاد الإمساك والإفطار ─────────────────────────

class _CountdownCard extends StatefulWidget {
  final TimeOfDay imsak;
  final TimeOfDay iftar;
  const _CountdownCard({required this.imsak, required this.iftar});

  @override
  State<_CountdownCard> createState() => _CountdownCardState();
}

class _CountdownCardState extends State<_CountdownCard> {
  Timer? _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  DateTime _at(TimeOfDay t, int addDays) => DateTime(
      _now.year, _now.month, _now.day + addDays, t.hour, t.minute);

  String _two(int v) => v.toString().padLeft(2, '0');

  String _hms(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    return '${_two(s ~/ 3600)}:${_two((s % 3600) ~/ 60)}:${_two(s % 60)}';
  }

  String _hm(TimeOfDay t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${_two(h)}:${_two(t.minute)} ${t.hour < 12 ? 'ص' : 'م'}';
  }

  @override
  Widget build(BuildContext context) {
    final imsak = _at(widget.imsak, 0);
    final iftar = _at(widget.iftar, 0);
    final String label;
    final Duration left;
    if (_now.isBefore(imsak)) {
      label = 'المتبقي للإمساك';
      left = imsak.difference(_now);
    } else if (_now.isBefore(iftar)) {
      label = 'المتبقي للإفطار';
      left = iftar.difference(_now);
    } else {
      label = 'المتبقي للإمساك';
      left = _at(widget.imsak, 1).difference(_now);
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _card.withValues(alpha: 0.92),
        border: Border.all(color: _gold.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(label,
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13)),
          Text(_hms(left),
              style: GoogleFonts.cairo(
                  color: _goldBright,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text('الإمساك ${_hm(widget.imsak)}',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5)),
              Text('الإفطار ${_hm(widget.iftar)}',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5)),
            ],
          ),
        ],
      ),
    );
  }
}
