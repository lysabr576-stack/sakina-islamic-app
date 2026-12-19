import 'package:shared_preferences/shared_preferences.dart';

/// تذكير مجدول (يُرسَل كإشعار حتى لو كان التطبيق مغلقاً).
class ReminderPlan {
  final int id;
  final DateTime time;
  final String title;
  final String body;
  final String payload;
  const ReminderPlan({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// إشعارات متجددة: تذكير بعد كل صلاة بفضلها، وأذكار الصباح كل يوم.
class ReminderService {
  ReminderService._();

  static const String keyPrayers = 'sakina_remind_prayers';
  static const String keyMorning = 'sakina_remind_morning';

  /// يُرسَل التذكير بعد دخول وقت الصلاة بهذه المدة.
  static const int prayerDelayMinutes = 20;

  /// أذكار الصباح بعد الفجر بهذه المدة (وقبل الشروق دائماً).
  static const int morningAfterFajrMinutes = 35;

  static Future<bool> prayersEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(keyPrayers) ?? true;

  static Future<bool> morningEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(keyMorning) ?? true;

  static Future<void> setPrayersEnabled(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(keyPrayers, v);

  static Future<void> setMorningEnabled(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(keyMorning, v);

  static const Map<String, String> _labels = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  // رسائل تنفع لكل الصلوات.
  static const List<String> _common = [
    'قال ﷺ: «أول ما يُحاسَب به العبد يوم القيامة صلاته، فإن صلحت فقد أفلح وأنجح» رواه الترمذي والنسائي.',
    'قال ﷺ: «الصلوات الخمس، والجمعة إلى الجمعة، كفارة لما بينهن ما لم تُغشَ الكبائر» رواه مسلم.',
    'سُئل النبي ﷺ: أي العمل أحب إلى الله؟ قال: «الصلاة على وقتها» متفق عليه.',
    'قال ﷺ: «أرأيتم لو أن نهراً ببابِ أحدكم يغتسل منه كل يوم خمس مرات، هل يبقى من درنه شيء؟» قالوا: لا. قال: «فذلك مثل الصلوات الخمس، يمحو الله بهن الخطايا» متفق عليه.',
    'قال ﷺ: «رأس الأمر الإسلام، وعموده الصلاة» رواه الترمذي.',
    'قال تعالى: ﴿إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا﴾.',
    'قال تعالى: ﴿حَافِظُوا عَلَى الصَّلَوَاتِ وَالصَّلَاةِ الْوُسْطَىٰ وَقُومُوا لِلَّهِ قَانِتِينَ﴾.',
  ];

  static const Map<String, List<String>> _specific = {
    'fajr': [
      'قال ﷺ: «ركعتا الفجر خير من الدنيا وما فيها» رواه مسلم.',
      'قال ﷺ: «من صلى الصبح فهو في ذمة الله» رواه مسلم.',
      'قال ﷺ: «من صلى البردين دخل الجنة» (الفجر والعصر) متفق عليه.',
    ],
    'dhuhr': [
      'قال ﷺ: «من حافظ على أربع ركعات قبل الظهر وأربع بعدها حرّمه الله على النار» رواه أبو داود والترمذي والنسائي.',
    ],
    'asr': [
      'قال ﷺ: «من فاتته صلاة العصر فكأنما وُتِر أهله وماله» متفق عليه.',
      'قال ﷺ: «من صلى البردين دخل الجنة» (الفجر والعصر) متفق عليه.',
    ],
    'maghrib': [
      'قال ﷺ: «بين كل أذانين صلاة» ثلاثاً، وقال في الثالثة: «لمن شاء» متفق عليه.',
    ],
    'isha': [
      'قال ﷺ: «من صلى العشاء في جماعة فكأنما قام نصف الليل، ومن صلى الصبح في جماعة فكأنما صلى الليل كله» رواه مسلم.',
      'قال ﷺ: «ولو يعلمون ما في العتمة والصبح لأتوهما ولو حبواً» متفق عليه.',
      'قال ﷺ: «إن الله أمدّكم بصلاة هي خير لكم من حُمْر النعم: الوتر» رواه أبو داود والترمذي.',
    ],
  };

  static const List<String> _morning = [
    'قال ﷺ: «من قال حين يصبح وحين يمسي: سبحان الله وبحمده، مائة مرة، لم يأتِ أحد يوم القيامة بأفضل مما جاء به إلا أحد قال مثل ما قال أو زاد عليه» رواه مسلم.',
    'قال ﷺ: «من قال: لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، في يوم مائة مرة، كانت له عدل عشر رقاب، وكُتبت له مائة حسنة، ومُحيت عنه مائة سيئة، وكانت له حرزاً من الشيطان يومه ذلك حتى يمسي» متفق عليه.',
    'ابدأ صباحك بـ: «أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له» رواه مسلم وأبو داود.',
    '«اللهم بك أصبحنا، وبك أمسينا، وبك نحيا، وبك نموت، وإليك النشور» رواه الترمذي.',
    'قال ﷺ: «من قال حين يصبح: رضيتُ بالله رباً، وبالإسلام ديناً، وبمحمد ﷺ نبياً، كان حقاً على الله أن يُرضيه» رواه أبو داود والترمذي.',
    'قال ﷺ: «قل هو الله أحد، والمعوذتين، حين تمسي وحين تصبح ثلاث مرات تكفيك من كل شيء» رواه أبو داود والترمذي.',
    '«اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت» ثلاث مرات. رواه أبو داود.',
    'قال ﷺ: «من قال: بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم، ثلاث مرات، لم تصبه فجأة بلاء حتى يصبح» رواه أبو داود والترمذي.',
    '«اللهم ما أصبح بي من نعمة أو بأحد من خلقك فمنك وحدك لا شريك لك، فلك الحمد ولك الشكر» رواه أبو داود.',
    'قال تعالى: ﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾. افتح أذكار الصباح الآن.',
  ];

  static int _dayNumber(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  static String _stamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static int _id(String name, DateTime d) =>
      'reminder_${name}_${_stamp(d)}'.hashCode & 0x7fffffff;

  /// يبني تذكيرات الأيام القادمة (تتغير الرسالة يومياً).
  static Future<List<ReminderPlan>> plan(
    List<Map<String, DateTime>> days,
    DateTime now,
  ) async {
    final prayers = await prayersEnabled();
    final morning = await morningEnabled();
    final out = <ReminderPlan>[];

    for (final day in days) {
      final fajr = day['fajr'];
      final sample = fajr ?? day.values.firstOrNull;
      if (sample == null) continue;
      final dayNo = _dayNumber(sample);

      if (prayers) {
        var idx = 0;
        for (final key in _labels.keys) {
          final t = day[key];
          idx++;
          if (t == null) continue;
          final at = t.add(const Duration(minutes: prayerDelayMinutes));
          if (!at.isAfter(now)) continue;
          final pool = [...?_specific[key], ..._common];
          final msg = pool[(dayNo * 3 + idx) % pool.length];
          out.add(ReminderPlan(
            id: _id(key, at),
            time: at,
            title: 'لا تنسَ صلاة ${_labels[key]}',
            body: msg,
            payload: 'reminder|$key',
          ));
        }
      }

      if (morning && fajr != null) {
        var at = fajr.add(const Duration(minutes: morningAfterFajrMinutes));
        final sunrise = day['sunrise'];
        if (sunrise != null) {
          final latest = sunrise.subtract(const Duration(minutes: 10));
          if (at.isAfter(latest)) at = latest;
          if (!at.isAfter(fajr)) at = fajr.add(const Duration(minutes: 10));
        }
        if (at.isAfter(now)) {
          out.add(ReminderPlan(
            id: _id('morning', at),
            time: at,
            title: 'حان وقت أذكار الصباح',
            body: _morning[dayNo % _morning.length],
            payload: 'adhkar|morning',
          ));
        }
      }
    }
    return out;
  }
}
