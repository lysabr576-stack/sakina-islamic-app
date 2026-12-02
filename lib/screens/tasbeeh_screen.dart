import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  int count = 0;
  int target = 33;
  String phrase = 'سبحان الله';
  final phrases = const ['سبحان الله', 'الحمد لله', 'الله أكبر', 'أستغفر الله', 'لا إله إلا الله', 'سبحان الله وبحمده'];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() { count = prefs.getInt('tasbeeh_count') ?? 0; target = prefs.getInt('tasbeeh_target') ?? 33; });
  }
  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbeeh_count', count);
    await prefs.setInt('tasbeeh_target', target);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المسبحة الإلكترونية')),
    body: Center(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      DropdownButtonFormField<String>(
        value: phrase,
        decoration: const InputDecoration(labelText: 'اختر الذكر', border: OutlineInputBorder()),
        items: phrases.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) => setState(() => phrase = v ?? phrase),
      ),
      const SizedBox(height: 28),
      Text(phrase, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      Text('$count', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Color(0xFFC8A45D))),
      Text('الهدف: $target', style: const TextStyle(color: Colors.grey)),
      const SizedBox(height: 24),
      SizedBox(width: 190, height: 190, child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF123D32), shape: const CircleBorder(), elevation: 5),
        onPressed: () { setState(() => count++); _save(); if (count % target == 0) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('أتممت $target تسبيحة، تقبل الله منك'))); },
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.touch_app, size: 36, color: Color(0xFFC8A45D)), SizedBox(height: 8), Text('اضغط للتسبيح', style: TextStyle(fontSize: 17, color: Colors.white))]),
      )),
      const SizedBox(height: 22),
      Wrap(spacing: 10, children: [
        OutlinedButton.icon(onPressed: () { setState(() => count = 0); _save(); }, icon: const Icon(Icons.restart_alt), label: const Text('إعادة ضبط')),
        OutlinedButton.icon(onPressed: () async { final value = await showDialog<int>(context: context, builder: (ctx) { final c = TextEditingController(text: '$target'); return AlertDialog(title: const Text('تحديد الهدف'), content: TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'عدد التسبيحات')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)), child: const Text('حفظ'))]); }); if (value != null && value > 0) { setState(() => target = value); _save(); } }, icon: const Icon(Icons.flag_outlined), label: const Text('تغيير الهدف')),
      ]),
    ]))),
  );
}
