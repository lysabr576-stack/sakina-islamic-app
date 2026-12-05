import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;
import 'package:sakina/app_colors.dart';
import 'arabesque_background.dart';
import '../services/prayer_service.dart';

class _VerseRef {
  final int surah;
  final int verse;

  const _VerseRef(this.surah, this.verse);
}

// قائمة آيات مختارة للتدبر من حزمة quran (تعمل 100% بدون إنترنت)
const List<_VerseRef> _curatedVerses = [
  _VerseRef(13, 28), // ألا بذكر الله تطمئن القلوب
  _VerseRef(94, 5),  // فإن مع العسر يسرا
  _VerseRef(94, 6),  // إن مع العسر يسرا
  _VerseRef(93, 5),  // ولسوف يعطيك ربك فترضى
  _VerseRef(57, 4),  // وهو معكم أين ما كنتم
  _VerseRef(3, 173), // حسبنا الله ونعم الوكيل
  _VerseRef(40, 60), // ادعوني أستجب لكم
  _VerseRef(12, 87), // ولا تيأسوا من روح الله
  _VerseRef(12, 100),// إن ربي لطيف لما يشاء
  _VerseRef(20, 114),// وقل رب زدني علما
  _VerseRef(2, 152), // فاذكروني أذكركم واشكروا لي
  _VerseRef(2, 186), // وإذا سألك عبادي عني فإني قريب
  _VerseRef(2, 286), // لا يكلف الله نفسا إلا وسعها
  _VerseRef(3, 139), // ولا تهنوا ولا تحزنوا وأنتم الأعلون
  _VerseRef(4, 147), // ما يفعل الله بعذابكم إن شكرتم وآمنتم
  _VerseRef(5, 3),   // اليوم أكملت لكم دينكم
  _VerseRef(6, 59),  // وعنده مفاتح الغيب لا يعلمها إلا هو
  _VerseRef(7, 56),  // إن رحمت الله قريب من المحسنين
  _VerseRef(8, 29),  // إن تتقوا الله يجعل لكم فرقانا
  _VerseRef(9, 51),  // قل لن يصيبنا إلا ما كتب الله لنا
  _VerseRef(10, 62), // ألا إن أولياء الله لا خوف عليهم
  _VerseRef(11, 6),  // وما من دابة في الأرض إلا على الله رزقها
  _VerseRef(14, 7),  // لئن شكرتم لأزيدنكم
  _VerseRef(15, 9),  // إنا نحن نزلنا الذكر وإنا له لحافظون
  _VerseRef(16, 97), // من عمل صالحا من ذكر أو أنثى وهو مؤمن فلنحيينه حياة طيبة
  _VerseRef(17, 82), // وننزل من القرآن ما هو شفاء ورحمة للمؤمنين
  _VerseRef(18, 10), // ربنا آتنا من لدنك رحمة وهيئ لنا من أمرنا رشدا
  _VerseRef(19, 96), // إن الذين آمنوا وعملوا الصالحات سيجعل لهم الرحمن ودا
  _VerseRef(21, 87), // لا إله إلا أنت سبحانك إني كنت من الظالمين
  _VerseRef(24, 35), // الله نور السماوات والأرض
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final service = PrayerService();
  PrayerTimes? data;
  bool loading = true;
  String? error;
  String city = 'Alexandria';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await service.byCity(city: city);
      if (!mounted) return;
      setState(() {
        data = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  _VerseRef _todayVerseRef() {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final dayOfYear = now.difference(startOfYear).inDays;
    return _curatedVerses[dayOfYear % _curatedVerses.length];
  }

  String _nextPrayer() {
    if (data == null) return '—';
    final now = TimeOfDay.now();
    final minutes = now.hour * 60 + now.minute;
    const order = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
    for (final key in order) {
      final parts = (data!.times[key] ?? '00:00').split(':');
      final value = int.parse(parts[0]) * 60 + int.parse(parts[1]);
      if (value > minutes) return PrayerService.names[key]!;
    }
    return 'الفجر';
  }

  @override
  Widget build(BuildContext context) {
    final ref = _todayVerseRef();
    final verseText = quran.getVerse(ref.surah, ref.verse);
    final surahName = quran.getSurahNameArabic(ref.surah);

    return ArabesqueBackground(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 26),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.background, AppColors.surfaceElevated],
                ),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome,
                          color: AppColors.goldLight, size: 30),
                      const SizedBox(width: 10),
                      Text(
                        'سَكِينَة',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.mosque_outlined, color: AppColors.goldLight),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'السلام عليكم ورحمة الله',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  Text(
                    'أهلًا بك في سكينة',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _today(),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'الصلاة القادمة',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            const Spacer(),
                            Text(
                              city,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          loading ? 'جارٍ التحميل...' : _nextPrayer(),
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: AppColors.goldPrimary,
                          ),
                        ),
                        if (error != null)
                          Text(
                            'تعذر تحميل المواقيت. تحقق من الإنترنت.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        if (data != null)
                          Text(
                            'تاريخ المواقيت: ${data!.date}',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        const SizedBox(height: 12),
                        if (loading)
                          LinearProgressIndicator(
                            color: AppColors.goldPrimary,
                            backgroundColor: AppColors.surfaceElevated,
                          ),
                        if (data != null)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: PrayerService.names.entries
                                .map(
                                  (entry) => Chip(
                                    backgroundColor: AppColors.surfaceElevated,
                                    label: Text(
                                      '${entry.value}  ${data!.times[entry.key] ?? '--:--'}',
                                      style: TextStyle(
                                          color: AppColors.textPrimary),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _load,
                            icon:
                                Icon(Icons.refresh, color: AppColors.goldLight),
                            label: Text(
                              'تحديث',
                              style: TextStyle(color: AppColors.goldLight),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الآية اليومية',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            '﴿$verseText﴾',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              height: 2,
                              color: AppColors.goldLight,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: Text(
                            'سورة $surahName · الآية ${ref.verse}',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ابدأ يومك بالقرب من الله',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'افتح القرآن، وأكمل أذكارك، واجعل لك وردًا ثابتًا ولو قليلًا.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ملاحظة: مواقيت الصلاة تعتمد حاليًا على اختيار مدينة الإسكندرية وطريقة الحساب المصرية. راجع التوقيت المحلي عند الحاجة.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _today() =>
      '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';
}
