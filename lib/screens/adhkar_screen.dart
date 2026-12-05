import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class _AzkarCategory {
  final String id;
  final String title;
  final IconData icon;

  const _AzkarCategory({
    required this.id,
    required this.title,
    required this.icon,
  });
}

class _ZikrEntry {
  final String id;
  final String categoryId;
  final String text;
  final String sanad;
  final int target;

  const _ZikrEntry({
    required this.id,
    required this.categoryId,
    required this.text,
    required this.sanad,
    required this.target,
  });
}

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  static const Map<String, String> _categoryNotes = {
    'sleep':
        'وصية: لا تجعل هذه الأذكار مجرد كلمات ترددها بسرعة، بل استحضر أنك تودع يومك وتستودع نفسك لله سبحانه وتعالى.\n\nاللهم باسمك نموت ونحيا، اللهم احفظنا بحفظك، واغفر لنا ذنوبنا، وارحمنا برحمتك، واجعل آخر كلامنا من الدنيا شهادة أن لا إله إلا الله وأن محمدًا رسول الله.',
    'ramadan':
        'أذكار مرتبطة بأوقات اليوم:\n'
        '• بعد الفجر: أذكار الصباح\n'
        '• قبل الإفطار: الدعاء بما تحب\n'
        '• عند الإفطار: ذهب الظمأ وابتلت العروق وثبت الأجر إن شاء الله (رواه أبو داود وحسنه الألباني)\n'
        '• بعد المغرب: أذكار المساء\n'
        '• قبل النوم: أذكار النوم',
  };

  static const List<_AzkarCategory> _categories = [
    _AzkarCategory(
      id: 'morning',
      title: 'أذكار الصباح',
      icon: Icons.wb_sunny_outlined,
    ),
    _AzkarCategory(
      id: 'evening',
      title: 'أذكار المساء',
      icon: Icons.nights_stay_outlined,
    ),
    _AzkarCategory(
      id: 'sleep',
      title: 'أذكار النوم',
      icon: Icons.bedtime_outlined,
    ),
    _AzkarCategory(
      id: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      icon: Icons.mosque_outlined,
    ),
    _AzkarCategory(
      id: 'ramadan',
      title: 'أدعية رمضان',
      icon: Icons.star_border,
    ),
    _AzkarCategory(
      id: 'wake_up',
      title: 'أذكار الاستيقاظ',
      icon: Icons.alarm_on_outlined,
    ),
    _AzkarCategory(
      id: 'opening_takbeer',
      title: 'دعاء الاستفتاح',
      icon: Icons.pan_tool_alt_outlined,
    ),
    _AzkarCategory(
      id: 'tashahhud',
      title: 'أذكار التشهد',
      icon: Icons.airline_seat_recline_normal,
    ),
    _AzkarCategory(
      id: 'ruku',
      title: 'أدعية الركوع',
      icon: Icons.trending_down,
    ),
    _AzkarCategory(
      id: 'sujood',
      title: 'أدعية السجود',
      icon: Icons.self_improvement,
    ),
    _AzkarCategory(
      id: 'between_sujood',
      title: 'بين السجدتين',
      icon: Icons.pause_circle_outline,
    ),
    _AzkarCategory(
      id: 'athan',
      title: 'أذكار سماع الأذان',
      icon: Icons.campaign_outlined,
    ),
    _AzkarCategory(
      id: 'enter_mosque',
      title: 'دخول المسجد',
      icon: Icons.login,
    ),
    _AzkarCategory(
      id: 'leave_mosque',
      title: 'الخروج من المسجد',
      icon: Icons.logout,
    ),
    _AzkarCategory(
      id: 'before_wudu',
      title: 'قبل الوضوء',
      icon: Icons.water_drop_outlined,
    ),
    _AzkarCategory(
      id: 'after_wudu',
      title: 'بعد الوضوء',
      icon: Icons.clean_hands_outlined,
    ),
    _AzkarCategory(
      id: 'food_drink',
      title: 'الطعام والشراب',
      icon: Icons.restaurant_outlined,
    ),
    _AzkarCategory(
      id: 'istikharah',
      title: 'دعاء الاستخارة',
      icon: Icons.auto_awesome_outlined,
    ),
    _AzkarCategory(
      id: 'enter_home',
      title: 'دخول المنزل',
      icon: Icons.home_outlined,
    ),
    _AzkarCategory(
      id: 'leave_home',
      title: 'الخروج من المنزل',
      icon: Icons.directions_walk,
    ),
    _AzkarCategory(
      id: 'new_clothes',
      title: 'لبس الثوب الجديد',
      icon: Icons.checkroom_outlined,
    ),
    _AzkarCategory(
      id: 'dressing',
      title: 'اللبس والخلع',
      icon: Icons.dry_cleaning_outlined,
    ),
    _AzkarCategory(
      id: 'enter_restroom',
      title: 'دخول الخلاء',
      icon: Icons.door_front_door_outlined,
    ),
    _AzkarCategory(
      id: 'leave_restroom',
      title: 'الخروج من الخلاء',
      icon: Icons.exit_to_app,
    ),
    _AzkarCategory(
      id: 'quran_completion',
      title: 'دعاء ختم القرآن',
      icon: Icons.menu_book_outlined,
    ),
  ];

  static const List<_ZikrEntry> _entries = [
    // أذكار الصباح
    _ZikrEntry(
      id: 'morning_1',
      categoryId: 'morning',
      text:
          'اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت.',
      sanad: 'رواه أبو داود وأحمد بإسناد حسن',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_2',
      categoryId: 'morning',
      text: 'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم.',
      sanad: 'رواه ابن السني موقوفاً على أبي الدرداء ورفعه بعضهم',
      target: 7,
    ),
    _ZikrEntry(
      id: 'morning_3',
      categoryId: 'morning',
      text: 'اللهم إني أسألك العفو والعافية في الدنيا والآخرة.',
      sanad: 'رواه أبو داود وابن ماجه وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_4',
      categoryId: 'morning',
      text:
          'اللهم فاطر السماوات والأرض عالم الغيب والشهادة رب كل شيء ومليكه، أشهد أن لا إله إلا أنت، أعوذ بك من شر نفسي ومن شر الشيطان وشركه.',
      sanad: 'رواه الترمذي وأبو داود وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_5',
      categoryId: 'morning',
      text:
          'بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم.',
      sanad: 'رواه أبو داود والترمذي وحسنه الألباني',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_6',
      categoryId: 'morning',
      text: 'رضيت بالله رباً، وبالإسلام ديناً، وبمحمد ﷺ نبياً.',
      sanad: 'رواه أبو داود والترمذي وحسنه النووي والألباني',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_7',
      categoryId: 'morning',
      text:
          'يا حي يا قيوم برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين.',
      sanad: 'رواه النسائي والحاكم وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_8',
      categoryId: 'morning',
      text:
          'أصبحنا على فطرة الإسلام، وعلى كلمة الإخلاص، وعلى دين نبينا محمد ﷺ، وعلى ملة أبينا إبراهيم حنيفاً مسلماً وما كان من المشركين.',
      sanad: 'رواه أحمد والدارمي وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_9',
      categoryId: 'morning',
      text: 'سبحان الله وبحمده.',
      sanad: 'رواه مسلم',
      target: 100,
    ),
    _ZikrEntry(
      id: 'morning_10',
      categoryId: 'morning',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
      sanad: 'رواه البخاري ومسلم في فضل التهليل',
      target: 10,
    ),
    _ZikrEntry(
      id: 'morning_11',
      categoryId: 'morning',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
      sanad: 'رواه البخاري ومسلم (مائة مرة في اليوم)',
      target: 100,
    ),
    _ZikrEntry(
      id: 'morning_12',
      categoryId: 'morning',
      text:
          'سبحان الله وبحمده عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته.',
      sanad: 'رواه مسلم',
      target: 3,
    ),
    _ZikrEntry(
      id: 'morning_13',
      categoryId: 'morning',
      text: 'اللهم إني أسألك علماً نافعاً، ورزقاً طيباً، وعملاً متقبلاً.',
      sanad: 'رواه ابن ماجه وأحمد وحسنه بعض أهل العلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'morning_14',
      categoryId: 'morning',
      text: 'أستغفر الله وأتوب إليه.',
      sanad: 'رواه البخاري ومسلم في ملازمة الاستغفار',
      target: 100,
    ),
    _ZikrEntry(
      id: 'morning_15',
      categoryId: 'morning',
      text: 'اللهم صل وسلم على نبينا محمد.',
      sanad: 'رواه مسلم في فضل الصلاة على النبي ﷺ',
      target: 10,
    ),
    _ZikrEntry(
      id: 'morning_16',
      categoryId: 'morning',
      text:
          'اللهم صل على محمد وعلى آل محمد كما صليت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد، وبارك على محمد وعلى آل محمد كما باركت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد.',
      sanad: 'متفق عليه (الصيغة الإبراهيمية)',
      target: 10,
    ),
        // أذكار المساء
    _ZikrEntry(
      id: 'evening_1',
      categoryId: 'evening',
      text:
          'بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم.',
      sanad: 'رواه أبو داود والترمذي وحسنه الألباني',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_2',
      categoryId: 'evening',
      text:
          'اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت.',
      sanad: 'رواه أبو داود وأحمد بإسناد حسن',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_3',
      categoryId: 'evening',
      text: 'اللهم إني أسألك العفو والعافية في الدنيا والآخرة.',
      sanad: 'رواه أبو داود وابن ماجه وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_4',
      categoryId: 'evening',
      text:
          'يا حي يا قيوم برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين.',
      sanad: 'رواه النسائي والحاكم وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_5',
      categoryId: 'evening',
      text:
          'اللهم فاطر السماوات والأرض عالم الغيب والشهادة رب كل شيء ومليكه، أشهد أن لا إله إلا أنت، أعوذ بك من شر نفسي ومن شر الشيطان وشركه.',
      sanad: 'رواه الترمذي وأبو داود وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_6',
      categoryId: 'evening',
      text:
          'أمسينا على فطرة الإسلام، وعلى كلمة الإخلاص، وعلى دين نبينا محمد ﷺ، وعلى ملة أبينا إبراهيم حنيفاً مسلماً وما كان من المشركين.',
      sanad: 'رواه أحمد والدارمي وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_7',
      categoryId: 'evening',
      text: 'أعوذ بكلمات الله التامات من شر ما خلق.',
      sanad: 'رواه مسلم في التعوذ بكلمات الله التامات',
      target: 3,
    ),
    _ZikrEntry(
      id: 'evening_8',
      categoryId: 'evening',
      text: 'سبحان الله وبحمده.',
      sanad: 'رواه مسلم',
      target: 100,
    ),
    _ZikrEntry(
      id: 'evening_9',
      categoryId: 'evening',
      text:
          'سبحان الله وبحمده، عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته.',
      sanad: 'رواه مسلم في حديث جويرية رضي الله عنها',
      target: 1,
    ),
    _ZikrEntry(
      id: 'evening_10',
      categoryId: 'evening',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
      sanad: 'رواه البخاري ومسلم',
      target: 100,
    ),
    _ZikrEntry(
      id: 'evening_11',
      categoryId: 'evening',
      text: 'اللهم صل وسلم على نبينا محمد.',
      sanad: 'رواه مسلم في فضل الصلاة على النبي ﷺ',
      target: 10,
    ),

    // أذكار النوم
    _ZikrEntry(
      id: 'sleep_1',
      categoryId: 'sleep',
      text: 'باسمك اللهم أموت وأحيا.',
      sanad: 'رواه البخاري ومسلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_2',
      categoryId: 'sleep',
      text:
          'اللهم أسلمت نفسي إليك، وفوضت أمري إليك، ووجهت وجهي إليك، وألجأت ظهري إليك رغبة ورهبة إليك، لا ملجأ ولا منجا منك إلا إليك، آمنت بكتابك الذي أنزلت وبنبيك الذي أرسلت.',
      sanad: 'متفق عليه من حديث البراء بن عازب رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_3',
      categoryId: 'sleep',
      text: 'اللهم قني عذابك يوم تبعث عبادك.',
      sanad: 'رواه أبو داود والترمذي وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_4',
      categoryId: 'sleep',
      text:
          'الحمد لله الذي أطعمنا وسقانا، وكفانا وآوانا، فكم ممن لا كافي له ولا مؤوي.',
      sanad: 'رواه مسلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_5',
      categoryId: 'sleep',
      text:
          'اللهم رب السماوات السبع ورب العرش العظيم، ربنا ورب كل شيء، فالق الحب والنوى، ومنزل التوراة والإنجيل والفرقان، أعوذ بك من شر كل شيء أنت آخذ بناصيته.',
      sanad: 'رواه مسلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'sleep_6',
      categoryId: 'sleep',
      text: 'سبحان الله.',
      sanad: 'متفق عليه (تسبيح فاطمة وعلي رضي الله عنهما)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'sleep_7',
      categoryId: 'sleep',
      text: 'الحمد لله.',
      sanad: 'متفق عليه',
      target: 33,
    ),
    _ZikrEntry(
      id: 'sleep_8',
      categoryId: 'sleep',
      text: 'الله أكبر.',
      sanad: 'متفق عليه (أربع وثلاثون تكبيرة)',
      target: 34,
    ),

    // أذكار بعد الصلاة
    _ZikrEntry(
      id: 'prayer_1',
      categoryId: 'after_prayer',
      text: 'أستغفر الله.',
      sanad: 'رواه مسلم من حديث ثوبان رضي الله عنه',
      target: 3,
    ),
    _ZikrEntry(
      id: 'prayer_2',
      categoryId: 'after_prayer',
      text: 'اللهم أنت السلام ومنك السلام، تباركت يا ذا الجلال والإكرام.',
      sanad: 'رواه مسلم',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_3',
      categoryId: 'after_prayer',
      text:
          'اللهم لا مانع لما أعطيت، ولا معطي لما منعت، ولا ينفع ذا الجد منك الجد.',
      sanad: 'متفق عليه من حديث المغيرة بن شعبة رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_4',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، لا حول ولا قوة إلا بالله، لا إله إلا الله ولا نعبد إلا إياه، له النعمة وله الفضل وله الثناء الحسن، لا إله إلا الله مخلصين له الدين ولو كره الكافرون.',
      sanad: 'رواه مسلم من حديث عبد الله بن الزبير رضي الله عنهما',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_5',
      categoryId: 'after_prayer',
      text: 'سبحان الله.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_6',
      categoryId: 'after_prayer',
      text: 'الحمد لله.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_7',
      categoryId: 'after_prayer',
      text: 'الله أكبر.',
      sanad: 'رواه مسلم (ثلاثاً وثلاثين)',
      target: 33,
    ),
    _ZikrEntry(
      id: 'prayer_8',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
      sanad: 'رواه مسلم (تمام المائة بعد التسبيح والتحميد والتكبير)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_9',
      categoryId: 'after_prayer',
      text: 'قراءة آية الكرسي (البقرة: ٢٥٥).',
      sanad: 'رواه النسائي وصححه الألباني (دبر كل صلاة مكتوبة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_10',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الإخلاص.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_11',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الفلق.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_12',
      categoryId: 'after_prayer',
      text: 'قراءة سورة الناس.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'prayer_13',
      categoryId: 'after_prayer',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، يحيي ويميت وهو على كل شيء قدير.',
      sanad: 'رواه أحمد والترمذي وحسنه (عشر مرات بعد الفجر والمغرب)',
      target: 10,
    ),

    // أدعية رمضان
    _ZikrEntry(
      id: 'ramadan_1',
      categoryId: 'ramadan',
      text: 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار.',
      sanad: 'سورة البقرة: ٢٠١ — من أدعية القرآن الجامعة',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_2',
      categoryId: 'ramadan',
      text: 'رب اشرح لي صدري ويسر لي أمري.',
      sanad: 'سورة طه: ٢٥–٢٦ — دعاء موسى عليه السلام',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_3',
      categoryId: 'ramadan',
      text: 'اللهم أعني على ذكرك وشكرك وحسن عبادتك.',
      sanad: 'رواه أبو داود والنسائي وصححه الألباني',
      target: 10,
    ),
    _ZikrEntry(
      id: 'ramadan_4',
      categoryId: 'ramadan',
      text: 'اللهم تقبل صيامي وقيامي واغفر ذنبي.',
      sanad: 'دعاء مأثور في قيام رمضان والصيام والمغفرة',
      target: 10,
    ),
        // أذكار الاستيقاظ
    _ZikrEntry(
      id: 'wake_1',
      categoryId: 'wake_up',
      text: 'الحمد لله الذي أحيانا بعدما أماتنا وإليه النشور.',
      sanad: 'رواه البخاري ومسلم من حديث حذيفة رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'wake_2',
      categoryId: 'wake_up',
      text:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر، ولا حول ولا قوة إلا بالله، ثم قال: اللهم اغفر لي.',
      sanad: 'رواه البخاري من حديث عبادة بن الصامت رضي الله عنه',
      target: 1,
    ),

    // دعاء الاستفتاح
    _ZikrEntry(
      id: 'opening_1',
      categoryId: 'opening_takbeer',
      text: 'سبحانك اللهم وبحمدك، وتبارك اسمك، وتعالى جدك، ولا إله غيرك.',
      sanad: 'رواه أبو داود والترمذي والنسائي وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'opening_2',
      categoryId: 'opening_takbeer',
      text:
          'اللهم باعد بيني وبين خطاياي كما باعدت بين المشرق والمغرب، اللهم نقني من خطاياي كما ينقى الثوب الأبيض من الدنس.',
      sanad: 'متفق عليه من حديث أبي هريرة رضي الله عنه',
      target: 1,
    ),

    // أذكار التشهد
    _ZikrEntry(
      id: 'tashahhud_1',
      categoryId: 'tashahhud',
      text:
          'التحيات لله والصلوات والطيبات، السلام عليك أيها النبي ورحمة الله وبركاته، السلام علينا وعلى عباد الله الصالحين، أشهد أن لا إله إلا الله وأشهد أن محمداً عبده ورسوله.',
      sanad: 'متفق عليه من حديث ابن مسعود رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'tashahhud_2',
      categoryId: 'tashahhud',
      text:
          'اللهم صل على محمد وعلى آل محمد كما صليت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد، وبارك على محمد وعلى آل محمد كما باركت على إبراهيم وعلى آل إبراهيم إنك حميد مجيد.',
      sanad: 'متفق عليه (الصلاة الإبراهيمية في التشهد الأخير)',
      target: 1,
    ),

    // أدعية الركوع
    _ZikrEntry(
      id: 'ruku_1',
      categoryId: 'ruku',
      text: 'سبحان ربي العظيم.',
      sanad: 'رواه أبو داود والترمذي والنسائي وأحمد',
      target: 3,
    ),
    _ZikrEntry(
      id: 'ruku_2',
      categoryId: 'ruku',
      text: 'سبحانك اللهم ربنا وبحمدك، اللهم اغفر لي.',
      sanad: 'متفق عليه من حديث عائشة رضي الله عنها',
      target: 1,
    ),

    // أدعية السجود
    _ZikrEntry(
      id: 'sujood_1',
      categoryId: 'sujood',
      text: 'سبحان ربي الأعلى.',
      sanad: 'رواه أبو داود والترمذي والنسائي وأحمد',
      target: 3,
    ),
    _ZikrEntry(
      id: 'sujood_2',
      categoryId: 'sujood',
      text: 'سبحانك اللهم ربنا وبحمدك، اللهم اغفر لي.',
      sanad: 'متفق عليه من حديث عائشة رضي الله عنها',
      target: 1,
    ),

    // بين السجدتين
    _ZikrEntry(
      id: 'between_sujood_1',
      categoryId: 'between_sujood',
      text: 'رب اغفر لي، رب اغفر لي.',
      sanad: 'رواه أبو داود وابن ماجه وصححه الألباني',
      target: 1,
    ),
    _ZikrEntry(
      id: 'between_sujood_2',
      categoryId: 'between_sujood',
      text: 'اللهم اغفر لي، وارحمني، واهدني، واجبرني، وعافني، وارزقني.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وحسنه الألباني',
      target: 1,
    ),

    // أذكار سماع الأذان
    _ZikrEntry(
      id: 'athan_1',
      categoryId: 'athan',
      text: 'يقول مثل ما يقول المؤذن، ثم يصلي على النبي ﷺ.',
      sanad: 'رواه مسلم (ترديد الأذان والصلاة على النبي ﷺ)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'athan_2',
      categoryId: 'athan',
      text:
          'اللهم رب هذه الدعوة التامة والصلاة القائمة، آت محمداً الوسيلة والفضيلة، وابعثه مقاماً محموداً الذي وعدته.',
      sanad: 'رواه البخاري من حديث جابر رضي الله عنه',
      target: 1,
    ),

    // دخول المسجد
    _ZikrEntry(
      id: 'enter_mosque_1',
      categoryId: 'enter_mosque',
      text:
          'بسم الله والصلاة والسلام على رسول الله، اللهم افتح لي أبواب رحمتك.',
      sanad: 'رواه مسلم وأبو داود وصححه الألباني',
      target: 1,
    ),

    // الخروج من المسجد
    _ZikrEntry(
      id: 'leave_mosque_1',
      categoryId: 'leave_mosque',
      text: 'بسم الله والصلاة والسلام على رسول الله، اللهم إني أسألك من فضلك.',
      sanad: 'رواه مسلم وأبو داود وصححه الألباني',
      target: 1,
    ),

    // قبل الوضوء
    _ZikrEntry(
      id: 'before_wudu_1',
      categoryId: 'before_wudu',
      text: 'بسم الله.',
      sanad: 'رواه أبو داود وابن ماجه وأحمد وحسنه الألباني',
      target: 1,
    ),

    // بعد الوضوء
    _ZikrEntry(
      id: 'after_wudu_1',
      categoryId: 'after_wudu',
      text:
          'أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمداً عبده ورسوله.',
      sanad: 'رواه مسلم من حديث عمر بن الخطاب رضي الله عنه',
      target: 1,
    ),
    _ZikrEntry(
      id: 'after_wudu_2',
      categoryId: 'after_wudu',
      text: 'اللهم اجعلني من التوابين، واجعلني من المتطهرين.',
      sanad: 'رواه الترمذي وصححه الألباني',
      target: 1,
    ),

    // الطعام والشراب
    _ZikrEntry(
      id: 'food_1',
      categoryId: 'food_drink',
      text: 'بسم الله.',
      sanad: 'رواه البخاري ومسلم (فإذا نسي فليقل: بسم الله في أوله وآخره)',
      target: 1,
    ),
    _ZikrEntry(
      id: 'food_2',
      categoryId: 'food_drink',
      text: 'الحمد لله الذي أطعمني هذا ورزقنيه من غير حول مني ولا قوة.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وحسنه الألباني',
      target: 1,
    ),

    // دعاء الاستخارة
    _ZikrEntry(
      id: 'istikharah_1',
      categoryId: 'istikharah',
      text:
          'اللهم إني أستخيرك بعلمك، وأستقدرك بقدرتك، وأسألك من فضلك العظيم، فإنك تقدر ولا أقدر، وتعلم ولا أعلم، وأنت علام الغيوب.',
      sanad: 'رواه البخاري من حديث جابر رضي الله عنه',
      target: 1,
    ),

    // دخول المنزل
    _ZikrEntry(
      id: 'enter_home_1',
      categoryId: 'enter_home',
      text:
          'بسم الله ولجنا، وبسم الله خرجنا، وعلى الله ربنا توكلنا، ثم ليسلم على أهله.',
      sanad: 'رواه أبو داود وحسنه الألباني',
      target: 1,
    ),

    // الخروج من المنزل
    _ZikrEntry(
      id: 'leave_home_1',
      categoryId: 'leave_home',
      text: 'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله.',
      sanad: 'رواه أبو داود والترمذي وصححه الألباني',
      target: 1,
    ),

    // لبس الثوب الجديد
    _ZikrEntry(
      id: 'new_clothes_1',
      categoryId: 'new_clothes',
      text:
          'اللهم لك الحمد أنت كسوتنيه، أسألك من خيره وخير ما صنع له، وأعوذ بك من شره وشر ما صنع له.',
      sanad: 'رواه أبو داود والترمذي وصححه الألباني',
      target: 1,
    ),

    // اللبس والخلع
    _ZikrEntry(
      id: 'dressing_1',
      categoryId: 'dressing',
      text: 'بسم الله الذي لا إله إلا هو.',
      sanad: 'رواه ابن السني والطبري وحسنه بعض أهل العلم عند وضع الثوب',
      target: 1,
    ),

    // دخول الخلاء
    _ZikrEntry(
      id: 'enter_restroom_1',
      categoryId: 'enter_restroom',
      text: 'بسم الله، اللهم إني أعوذ بك من الخبث والخبائث.',
      sanad: 'متفق عليه وزيادة التسمية رواها سعيد بن منصور وصححها الألباني',
      target: 1,
    ),

    // الخروج من الخلاء
    _ZikrEntry(
      id: 'leave_restroom_1',
      categoryId: 'leave_restroom',
      text: 'غفرانك.',
      sanad: 'رواه أبو داود والترمذي وابن ماجه وصححه الألباني',
      target: 1,
    ),

    // دعاء ختم القرآن
    _ZikrEntry(
      id: 'quran_completion_1',
      categoryId: 'quran_completion',
      text:
          'اللهم ارحمني بالقرآن واجعله لي إماماً ونوراً وهدى ورحمة، اللهم ذكرني منه ما نسيت وعلمني منه ما جهلت وارزقني تلاوته آناء الليل وأطراف النهار واجعله لي حجة يا رب العالمين.',
      sanad: 'دعاء مأثور في ختام القرآن الكريم',
      target: 1,
    ),
  ];

  String _selectedCategoryId = 'morning';
  final Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final item in _entries) {
        final saved = prefs.getInt('azkar_count_${item.id}') ?? 0;
        _counts[item.id] = saved.clamp(0, item.target);
      }
    });
  }

  Future<void> _saveCount(String id, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('azkar_count_$id', value);
  }

  void _incrementZikr(_ZikrEntry item) {
    final current = _counts[item.id] ?? 0;
    if (current >= item.target) {
      return;
    }

    final next = current + 1;
    setState(() {
      _counts[item.id] = next;
    });
    _saveCount(item.id, next);
  }

  void _resetZikrCycle(_ZikrEntry item) {
    setState(() {
      _counts[item.id] = 0;
    });
    _saveCount(item.id, 0);
  }

  void _resetCurrentCategoryCycle() {
    final currentList =
        _entries.where((e) => e.categoryId == _selectedCategoryId).toList();
    setState(() {
      for (final item in currentList) {
        _counts[item.id] = 0;
      }
    });
    for (final item in currentList) {
      _saveCount(item.id, 0);
    }
  }
    @override
  Widget build(BuildContext context) {
    final currentCategory = _categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => _categories.first,
    );
    final categoryEntries =
        _entries.where((e) => e.categoryId == _selectedCategoryId).toList();
    final noteText = _categoryNotes[_selectedCategoryId];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'الأذكار والأدعية',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'إعادة دورة القسم',
            onPressed: _resetCurrentCategoryCycle,
            icon: const Icon(Icons.refresh, color: AppColors.goldLight),
          ),
        ],
      ),
      body: ArabesqueBackground(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final selected = cat.id == _selectedCategoryId;

                    return ChoiceChip(
                      selected: selected,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cat.icon,
                            size: 16,
                            color: selected
                                ? AppColors.textOnGold
                                : AppColors.goldLight,
                          ),
                          const SizedBox(width: 6),
                          Text(cat.title),
                        ],
                      ),
                      selectedColor: AppColors.goldPrimary,
                      backgroundColor:
                          AppColors.surface.withValues(alpha: 0.85),
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.textOnGold
                            : AppColors.textPrimary,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal,
                      ),
                      side: BorderSide(
                        color: selected
                            ? AppColors.goldLight
                            : AppColors.goldBorder,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedCategoryId = cat.id);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      currentCategory.icon,
                      color: AppColors.goldLight,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      currentCategory.title,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${categoryEntries.length} أذكار',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: categoryEntries.length + (noteText != null ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (noteText != null && index == categoryEntries.length) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.goldPrimary.withValues(alpha: 0.65),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          noteText,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.85,
                            color: AppColors.goldLight,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }

                    final item = categoryEntries[index];
                    final current = _counts[item.id] ?? 0;
                    final completed = current >= item.target;

                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _incrementZikr(item),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: completed
                              ? AppColors.surfaceElevated.withValues(alpha: 0.92)
                              : AppColors.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: completed
                                ? AppColors.goldLight
                                : AppColors.goldBorder,
                            width: completed ? 1.4 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              item.text,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 19,
                                height: 1.85,
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.sanad,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'نسخ الذكر',
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: item.text),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم نسخ الذكر'),
                                        duration: Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: completed
                                        ? AppColors.goldPrimary
                                        : AppColors.goldPrimary
                                            .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.goldPrimary,
                                    ),
                                  ),
                                  child: Text(
                                    completed
                                        ? 'مكتمل ($current / ${item.target})'
                                        : '$current / ${item.target}',
                                    style: TextStyle(
                                      color: completed
                                          ? AppColors.textOnGold
                                          : AppColors.goldLight,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => _resetZikrCycle(item),
                                  icon: const Icon(
                                    Icons.restart_alt,
                                    size: 18,
                                    color: AppColors.goldLight,
                                  ),
                                  label: const Text(
                                    'إعادة الدورة',
                                    style: TextStyle(
                                      color: AppColors.goldLight,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
