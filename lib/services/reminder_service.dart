import 'package:sakina/l10n/lang.dart';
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

  static const Map<String, String> _labelsEn = {
    'fajr': 'Fajr',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };

  static const List<String> _commonEn = [
    'The Prophet ﷺ said: "The first thing a servant will be held to account for on the Day of Resurrection is his prayer. If it is sound, he will have succeeded and prospered." (At-Tirmidhi, An-Nasa\'i)',
    'The Prophet ﷺ said: "The five daily prayers, and Friday to Friday, are an expiation for what is between them, so long as major sins are avoided." (Muslim)',
    'The Prophet ﷺ was asked: Which deed is most beloved to Allah? He said: "Prayer at its proper time." (Agreed upon)',
    'The Prophet ﷺ said: "If there were a river at the door of one of you and he bathed in it five times a day, would any dirt remain on him?" They said: No. He said: "That is the example of the five prayers; through them Allah wipes away sins." (Agreed upon)',
    'The Prophet ﷺ said: "The head of the matter is Islam, and its pillar is prayer." (At-Tirmidhi)',
    'Allah says: "Indeed, prayer has been decreed upon the believers at specified times." (An-Nisa 4:103)',
    'Allah says: "Maintain with care the prayers and the middle prayer, and stand before Allah devoutly obedient." (Al-Baqarah 2:238)',
  ];

  static const Map<String, List<String>> _specificEn = {
    'fajr': [
      'The Prophet ﷺ said: "The two rak\'ahs of Fajr are better than the world and all it contains." (Muslim)',
      'The Prophet ﷺ said: "Whoever prays the morning prayer is under the protection of Allah." (Muslim)',
      'The Prophet ﷺ said: "Whoever prays the two cool prayers (Fajr and Asr) will enter Paradise." (Agreed upon)',
    ],
    'dhuhr': [
      'The Prophet ﷺ said: "Whoever keeps up four rak\'ahs before Dhuhr and four after it, Allah will forbid him from the Fire." (Abu Dawud, At-Tirmidhi, An-Nasa\'i)',
    ],
    'asr': [
      'The Prophet ﷺ said: "Whoever misses the Asr prayer, it is as if he lost his family and his wealth." (Agreed upon)',
      'The Prophet ﷺ said: "Whoever prays the two cool prayers (Fajr and Asr) will enter Paradise." (Agreed upon)',
    ],
    'maghrib': [
      'The Prophet ﷺ said: "Between every two adhans there is a prayer," three times, and the third time he said: "for whoever wishes." (Agreed upon)',
    ],
    'isha': [
      'The Prophet ﷺ said: "Whoever prays Isha in congregation, it is as if he stood half the night in prayer, and whoever prays Fajr in congregation, it is as if he prayed the whole night." (Muslim)',
      'The Prophet ﷺ said: "If they knew what is in Isha and Fajr, they would come to them even if crawling." (Agreed upon)',
      'The Prophet ﷺ said: "Allah has granted you a prayer that is better for you than red camels: the Witr." (Abu Dawud, At-Tirmidhi)',
    ],
  };

  static const List<String> _morningEn = [
    'The Prophet ﷺ said: "Whoever says morning and evening: Glory be to Allah and praise be to Him, one hundred times, no one will come on the Day of Resurrection with anything better, except someone who said the same or more." (Muslim)',
    'The Prophet ﷺ said: "Whoever says: There is no god but Allah alone, with no partner; His is the dominion and His is the praise, and He has power over all things, one hundred times in a day, will have the reward of freeing ten slaves, a hundred good deeds will be recorded for him, a hundred sins will be erased, and it will be a shield from Satan for that day until evening." (Agreed upon)',
    'Start your morning with: "We have entered the morning and the dominion belongs to Allah, and praise is for Allah; there is no god but Allah alone, with no partner." (Muslim, Abu Dawud)',
    '"O Allah, by You we enter the morning, by You we enter the evening, by You we live and by You we die, and to You is the resurrection." (At-Tirmidhi)',
    'The Prophet ﷺ said: "Whoever says in the morning: I am pleased with Allah as my Lord, Islam as my religion and Muhammad ﷺ as my Prophet, it is a right upon Allah to please him." (Abu Dawud, At-Tirmidhi)',
    'The Prophet ﷺ said: "Recite Qul Huwa Allahu Ahad and the two Mu\'awwidhatayn when you enter the evening and the morning, three times; they will suffice you against everything." (Abu Dawud, At-Tirmidhi)',
    '"O Allah, grant me health in my body, my hearing and my sight; there is no god but You." Three times. (Abu Dawud)',
    'The Prophet ﷺ said: "Whoever says three times: In the name of Allah, with whose name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing, no sudden calamity will strike him until morning." (Abu Dawud, At-Tirmidhi)',
    '"O Allah, whatever blessing has come to me or to any of Your creation this morning is from You alone, with no partner; to You is the praise and to You is the thanks." (Abu Dawud)',
    'Allah says: "Verily, in the remembrance of Allah do hearts find rest." (Ar-Ra\'d 13:28) Open the morning adhkar now.',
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
          final en = AppLang.isEn;
          final pool = en
              ? [...?_specificEn[key], ..._commonEn]
              : [...?_specific[key], ..._common];
          final msg = pool[(dayNo * 3 + idx) % pool.length];
          out.add(ReminderPlan(
            id: _id(key, at),
            time: at,
            title: en
                ? "Don't forget the ${_labelsEn[key]} prayer"
                : 'لا تنسَ صلاة ${_labels[key]}',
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
            title:
                AppLang.isEn ? 'Time for the morning adhkar' : 'حان وقت أذكار الصباح',
            body: AppLang.isEn
                ? _morningEn[dayNo % _morningEn.length]
                : _morning[dayNo % _morning.length],
            payload: 'adhkar|morning',
          ));
        }
      }
    }
    return out;
  }
}
