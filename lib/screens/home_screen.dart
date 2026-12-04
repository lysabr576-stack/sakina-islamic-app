import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import 'arabesque_background.dart';
import '../services/prayer_service.dart';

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
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await service.byCity(city: city);
      if (!mounted) return;
      setState(() { data = result; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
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
  final theme = Theme.of(context);

  return ArabesqueBackground(
    child: CustomScrollView(
      slivers: [
      SliverToBoxAdapter(child: Container(
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 26),
        decoration: BoxDecoration(
          gradient: LinearGradient(
  colors: [AppColors.background, AppColors.surfaceElevated],
),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.auto_awesome, color: AppColors.goldLight, size: 30),
            SizedBox(width: 10),
            Text(
  'سَكِينَة',
  style: TextStyle(
    color: AppColors.textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.bold,
  ),
),
            Spacer(),
            Icon(Icons.mosque_outlined, color: AppColors.goldLight),
          ]),
          const SizedBox(height: 20),
          Text(
  'السلام عليكم ورحمة الله',
  style: TextStyle(color: AppColors.textSecondary),
),
          Text('أهلًا بك في سكينة',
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
        ]),
      )),
      SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList.list(children: [
        Card(
  color: AppColors.surface,
  child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Text('الصلاة القادمة', style: TextStyle(color: AppColors.textSecondary)), const Spacer(), Text(
  city,
  style: TextStyle(color: AppColors.textSecondary),
)]),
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
          if (data != null) Wrap(spacing: 8, runSpacing: 8, children: PrayerService.names.entries.map((entry) =>
            Chip(
  backgroundColor: AppColors.surfaceElevated,
  label: Text(
    '${entry.value}  ${data!.times[entry.key] ?? '--:--'}',
    style: TextStyle(color: AppColors.textPrimary),
  ),
)).toList()),
          Align(
  alignment: Alignment.centerLeft,
  child: TextButton.icon(
    onPressed: _load,
    icon: Icon(Icons.refresh, color: AppColors.goldLight),
    label: Text(
      'تحديث',
      style: TextStyle(color: AppColors.goldLight),
    ),
  ),
),
        ]))),
        const SizedBox(height: 8),
        Card(
  color: AppColors.surface,
  child: const Padding(padding: EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
  'آية للتدبر',
  style: TextStyle(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.bold,
  ),
),
          SizedBox(height: 12),
          Text(
  '﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
  textAlign: TextAlign.center,
  style: TextStyle(
    fontSize: 20,
    height: 2,
    color: AppColors.goldLight,
  ),
),
          Center(
  child: Text(
    'سورة الرعد · الآية ٢٨',
    style: TextStyle(
      color: AppColors.textSecondary,
      fontSize: 12,
    ),
  ),
),
        ]))),
        const SizedBox(height: 8),
        Card(
  color: AppColors.surface,
  child: const Padding(padding: EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
  'ابدأ يومك بالقرب من الله',
  style: TextStyle(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.bold,
  ),
),
          SizedBox(height: 8),
          Text(
  'افتح القرآن، وأكمل أذكارك، واجعل لك وردًا ثابتًا ولو قليلًا.',
  style: TextStyle(
    color: AppColors.textSecondary,
    height: 1.8,
  ),
),
        ]))),
        const SizedBox(height: 12),
        Text(
  'ملاحظة: مواقيت الصلاة تعتمد حاليًا على اختيار مدينة الإسكندرية وطريقة الحساب المصرية. راجع التوقيت المحلي عند الحاجة.',
  style: TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11,
    height: 1.7,
  ),
),
            ])),
      ],
    ),
  );
}

  String _today() => '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}';
}
