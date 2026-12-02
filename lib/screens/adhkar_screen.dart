import 'package:flutter/material.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});
  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  String category = 'أذكار الصباح';
  final Map<String, List<Map<String, String>>> content = {
    'أذكار الصباح': [
      {'text':'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.','count':'مرة واحدة'},
      {'text':'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.','count':'مرة واحدة'},
    ],
    'أذكار المساء': [
      {'text':'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.','count':'مرة واحدة'},
      {'text':'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.','count':'مرة واحدة'},
    ],
    'أذكار عامة': [
      {'text':'سُبْحَانَ اللَّهِ','count':'ذكر مطلق'},
      {'text':'الْحَمْدُ لِلَّهِ','count':'ذكر مطلق'},
      {'text':'اللَّهُ أَكْبَرُ','count':'ذكر مطلق'},
      {'text':'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ','count':'ذكر مطلق'},
    ],
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الأذكار والأدعية')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButtonFormField<String>(
        value: category,
        decoration: const InputDecoration(labelText: 'اختر قسم الأذكار', border: OutlineInputBorder()),
        items: content.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) => setState(() => category = v ?? category),
      ),
      const SizedBox(height: 12),
      ...content[category]!.map((item) => Card(
        child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['text']!, style: const TextStyle(fontSize: 17, height: 2)),
          const SizedBox(height: 10),
          Row(children: [Text('التكرار: ${item['count']}', style: const TextStyle(color: Colors.grey)), const Spacer(), IconButton(
            tooltip: 'نسخ الذكر', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ميزة النسخ ستضاف في التحديث التالي.'))), icon: const Icon(Icons.copy),
          )]),
        ])),
      )),
      const Text('تنبيه: هذه مجموعة أولية. قبل النشر يجب مراجعة النصوص والأعداد والتخريج من مصادر معتمدة.', style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.8)),
    ]),
  );
}
