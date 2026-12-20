import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/prayer_service.dart';
import 'package:sakina/widgets/adhkar_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _gold = Color(0xFFD9BE6B);
const Color _goldBright = Color(0xFFE8CE82);
const Color _card = Color(0xFF123A2B);

/// تحويل ميلادي ← هجري (حساب جدولي) مع تصحيح بالأيام.
class _Hijri {
  final int day, month, year;
  const _Hijri(this.day, this.month, this.year);

  static _Hijri from(DateTime original, int adjust) {
    final g = DateTime(original.year, original.month, original.day + adjust);
    final year = g.year, month = g.month, day = g.day;
    final jd = ((1461 * (year + 4800 + (month - 14) ~/ 12)) ~/ 4) +
        ((367 * (month - 2 - 12 * ((month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((year + 4900 + (month - 14) ~/ 12) ~/ 100)) ~/ 4) +
        day -
        32075;
    final l0 = jd - 1948440 + 10632;
    final n = (l0 - 1) ~/ 10631;
    final l1 = l0 - 10631 * n + 354;
    final j = ((10985 - l1) ~/ 5316) * ((50 * l1) ~/ 17719) +
        (l1 ~/ 5670) * ((43 * l1) ~/ 15238);
    final l2 = l1 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = ((24 * l2) ~/ 709).clamp(1, 12);
    final d = (l2 - (709 * m) ~/ 24).clamp(1, 30);
    return _Hijri(d, m, 30 * n + j - 30);
  }
}

class _RDay {
  final int n;
  final DateTime date;
  final DateTime imsak, fajr, sunrise, dhuhr, asr, maghrib, isha;
  const _RDay(this.n, this.date, this.imsak, this.fajr, this.sunrise,
      this.dhuhr, this.asr, this.maghrib, this.isha);
}

class RamadanImsakiyaScreen extends StatefulWidget {
  const RamadanImsakiyaScreen({super.key});

  @override
  State<RamadanImsakiyaScreen> createState() => _RamadanImsakiyaScreenState();
}

class _RamadanImsakiyaScreenState extends State<RamadanImsakiyaScreen> {
  static const int _imsakMinutes = 10;
  static const List<String> _weekdays = [
    'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];

  PrayerSchedule? _base;
  List<_RDay> _days = const [];
  DateTime? _start;
  int _hijriYear = 0;
  bool _loading = true;
  String? _error;
  Timer? _timer;
  final ValueNotifier<String> _countdown = ValueNotifier<String>('');

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdown.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      PrayerSchedule? base;
      if (!refresh) base = await PrayerService.instance.getCachedSchedule();
      base ??= await PrayerService.instance.getTodaySchedule(forceGps: true);

      final prefs = await SharedPreferences.getInstance();
      final adjust = (prefs.getInt('sakina_hijri_adjust') ?? 1).clamp(-2, 2);

      final now = DateTime.now();
      DateTime? start;
      for (var i = -29; i <= 420; i++) {
        final d = DateTime(now.year, now.month, now.day + i);
        final h = _Hijri.from(d, adjust);
        if (h.month == 9 && h.day == 1) {
          start = d;
          break;
        }
      }
      if (start == null) throw 'تعذّر تحديد بداية رمضان';

      final days = <_RDay>[];
      for (var i = 0; i < 30; i++) {
        final date = DateTime(start.year, start.month, start.day + i);
        final s = PrayerService.instance.calculateLocalSchedule(
          latitude: base.latitude,
          longitude: base.longitude,
          cityName: base.cityName,
          date: date,
          isFromGps: base.isFromGps,
        );
        final t = s.times;
        days.add(_RDay(
          i + 1,
          date,
          t['fajr']!.subtract(const Duration(minutes: _imsakMinutes)),
          t['fajr']!,
          t['sunrise']!,
          t['dhuhr']!,
          t['asr']!,
          t['maghrib']!,
          t['isha']!,
        ));
      }
      if (!mounted) return;
      setState(() {
        _base = base;
        _start = start;
        _days = days;
        _hijriYear = _Hijri.from(start!, adjust).year;
        _loading = false;
      });
      _tick();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذّر تحميل الإمساكية. تأكد من تفعيل الموقع ثم أعد المحاولة.';
        _loading = false;
      });
    }
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _hms(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    return '${_two(s ~/ 3600)}:${_two((s % 3600) ~/ 60)}:${_two(s % 60)}';
  }

  static String _fmt(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${_two(h)}:${_two(t.minute)}';
  }

  int _todayIndex() {
    final now = DateTime.now();
    for (var i = 0; i < _days.length; i++) {
      final d = _days[i].date;
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return i;
      }
    }
    return -1;
  }

  void _tick() {
    if (_days.isEmpty || _start == null) return;
    final now = DateTime.now();
    final idx = _todayIndex();
    if (idx < 0) {
      if (now.isBefore(_start!)) {
        final left = _start!.difference(DateTime(now.year, now.month, now.day));
        _countdown.value = 'يبدأ رمضان بعد ${left.inDays} يوم';
      } else {
        _countdown.value = 'انتهى رمضان، تقبّل الله منا ومنكم';
      }
      return;
    }
    final d = _days[idx];
    if (now.isBefore(d.imsak)) {
      _countdown.value = 'المتبقي للإمساك  ${_hms(d.imsak.difference(now))}';
    } else if (now.isBefore(d.maghrib)) {
      _countdown.value = 'المتبقي للإفطار  ${_hms(d.maghrib.difference(now))}';
    } else if (idx + 1 < _days.length) {
      _countdown.value =
          'المتبقي للإمساك  ${_hms(_days[idx + 1].imsak.difference(now))}';
    } else {
      _countdown.value = 'تقبّل الله صيامكم وقيامكم';
    }
  }

  Future<void> _copyAll() async {
    final b = StringBuffer()
      ..writeln('إمساكية رمضان $_hijriYear هـ — ${_base?.cityName ?? ''}')
      ..writeln('اليوم | التاريخ | الإمساك | الفجر | الشروق | الظهر | العصر | المغرب | العشاء');
    for (final d in _days) {
      b.writeln('${d.n} | ${d.date.day}/${d.date.month} | ${_fmt(d.imsak)} | '
          '${_fmt(d.fajr)} | ${_fmt(d.sunrise)} | ${_fmt(d.dhuhr)} | '
          '${_fmt(d.asr)} | ${_fmt(d.maghrib)} | ${_fmt(d.isha)}');
    }
    b.writeln('— تطبيق سكينة');
    await Clipboard.setData(ClipboardData(text: b.toString()));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ الإمساكية')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1E15),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: _goldBright,
          title: Text('إمساكية رمضان',
              style: GoogleFonts.cairo(
                  color: Colors.white, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              tooltip: 'نسخ الإمساكية',
              icon: const Icon(Icons.copy_rounded),
              onPressed: _days.isEmpty ? null : _copyAll,
            ),
            IconButton(
              tooltip: 'تحديث الموقع',
              icon: const Icon(Icons.my_location_rounded),
              onPressed: _loading ? null : () => _load(refresh: true),
            ),
          ],
        ),
        extendBodyBehindAppBar: false,
        body: AdhkarBackground(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _goldBright))
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                    color: Colors.orangeAccent)),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => _load(refresh: true),
                              child: Text('إعادة المحاولة',
                                  style: GoogleFonts.cairo(color: _goldBright)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _content(),
        ),
      ),
    );
  }

  Widget _content() {
    final idx = _todayIndex();
    final first = _days.first;
    final last = _days.last;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      children: [
        _summary(idx),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _miniStat(Icons.wb_twilight_rounded, 'أول إمساك',
                _fmt(first.imsak)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _miniStat(Icons.nights_stay_rounded, 'أول إفطار',
                _fmt(first.maghrib)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _miniStat(Icons.nightlight_round, 'آخر إفطار',
                _fmt(last.maghrib)),
          ),
        ]),
        const SizedBox(height: 14),
        _headerRow(),
        const SizedBox(height: 4),
        for (var i = 0; i < _days.length; i++) _dayRow(_days[i], i == idx),
        const SizedBox(height: 12),
        Text(
          'الإمساك قبل الفجر بـ $_imsakMinutes دقائق احتياطاً. المواقيت محسوبة '
          'بطريقة الهيئة المصرية العامة للمساحة والعصر على المذهب الشافعي، '
          'لموقعك (${_base?.cityName ?? ''}). قد يختلف يوم الصيام الأول '
          'بحسب رؤية الهلال في بلدك، والتصحيح من شاشة التقويم. '
          'اليوم الثلاثون يُصام إن أتمّ الشهر ثلاثين يوماً.',
          style: GoogleFonts.cairo(
              color: Colors.white60, fontSize: 11.5, height: 1.7),
        ),
      ],
    );
  }

  Widget _summary(int idx) {
    final inRamadan = idx >= 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F4737), Color(0xFF122B20)],
        ),
        border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1.2),
      ),
      child: Column(
        children: [
          Text(
            'رمضان $_hijriYear هـ',
            style: GoogleFonts.cairo(
                color: _goldBright, fontSize: 24, fontWeight: FontWeight.w800),
          ),
          Text(
            inRamadan
                ? 'اليوم ${_days[idx].n} من رمضان · ${_weekdays[DateTime.now().weekday - 1]}'
                : '${_base?.cityName ?? ''}',
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<String>(
            valueListenable: _countdown,
            builder: (_, v, __) => Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                v,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
          if (inRamadan) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: _kv('الإمساك', _fmt(_days[idx].imsak))),
              Expanded(child: _kv('الفجر', _fmt(_days[idx].fajr))),
              Expanded(
                  child: _kv('الإفطار', _fmt(_days[idx].maghrib),
                      highlight: true)),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {bool highlight = false}) => Column(
        children: [
          Text(k,
              style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12)),
          Text(v,
              style: GoogleFonts.cairo(
                  color: highlight ? _goldBright : Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800)),
        ],
      );

  Widget _miniStat(IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: _card.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withValues(alpha: 0.4)),
        ),
        child: Column(children: [
          Icon(icon, color: _goldBright, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: GoogleFonts.cairo(color: Colors.white60, fontSize: 11)),
        ]),
      );

  static const List<String> _cols = [
    'إمساك', 'فجر', 'شروق', 'ظهر', 'عصر', 'مغرب', 'عشاء',
  ];

  Widget _headerRow() => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: _gold.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Expanded(
            flex: 3,
            child: Text('اليوم',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                    color: _goldBright,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold)),
          ),
          for (final c in _cols)
            Expanded(
              flex: 2,
              child: Text(c,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                      color: _goldBright,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold)),
            ),
        ]),
      );

  Widget _dayRow(_RDay d, bool today) {
    final friday = d.date.weekday == DateTime.friday;
    final fg = today ? const Color(0xFF10261B) : Colors.white;
    Widget cell(String t, {bool bold = false, Color? color}) => Expanded(
          flex: 2,
          child: Text(
            t,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: color ?? fg.withValues(alpha: today ? 1 : 0.92),
              fontSize: 11.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: today
            ? const LinearGradient(
                colors: [Color(0xFFD9BE6B), Color(0xFFE8CE82)])
            : null,
        color: today
            ? null
            : (friday
                ? const Color(0xFF1B4A37).withValues(alpha: 0.85)
                : _card.withValues(alpha: 0.78)),
        border: Border.all(
          color: today ? _goldBright : _gold.withValues(alpha: 0.22),
        ),
      ),
      child: Row(children: [
        Expanded(
          flex: 3,
          child: Column(children: [
            Text('${d.n}',
                style: GoogleFonts.cairo(
                    color: today ? fg : _goldBright,
                    fontSize: 16,
                    height: 1.1,
                    fontWeight: FontWeight.w800)),
            Text(
              '${_weekdays[d.date.weekday - 1]} ${d.date.day}/${d.date.month}',
              maxLines: 1,
              style: GoogleFonts.cairo(
                  color: fg.withValues(alpha: 0.75),
                  fontSize: 8.5,
                  height: 1.1),
            ),
          ]),
        ),
        cell(_fmt(d.imsak), bold: true, color: today ? fg : _goldBright),
        cell(_fmt(d.fajr)),
        cell(_fmt(d.sunrise)),
        cell(_fmt(d.dhuhr)),
        cell(_fmt(d.asr)),
        cell(_fmt(d.maghrib), bold: true, color: today ? fg : _goldBright),
        cell(_fmt(d.isha)),
      ]),
    );
  }
}
