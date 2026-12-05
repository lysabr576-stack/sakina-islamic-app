import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arabesque_background.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  int count = 0;
  int target = 33;
  int completedCycles = 0;
  String phrase = 'سبحان الله';

  final List<String> phrases = [
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'أستغفر الله',
    'لا إله إلا الله',
    'سبحان الله وبحمده',
    'سبحان الله العظيم',
    'لا حول ولا قوة إلا بالله',
    'اللهم صل وسلم على نبينا محمد',
    'حسبي الله ونعم الوكيل',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPhrases = prefs.getStringList('tasbeeh_custom_phrases') ?? [];
    final savedPhrase = prefs.getString('tasbeeh_phrase');

    if (!mounted) return;

    setState(() {
      for (final item in savedPhrases) {
        if (!phrases.contains(item)) {
          phrases.add(item);
        }
      }
      count = prefs.getInt('tasbeeh_count') ?? 0;
      target = prefs.getInt('tasbeeh_target') ?? 33;
      completedCycles = prefs.getInt('tasbeeh_cycles') ?? 0;
      if (count >= target) {
        count = 0;
      }
      if (savedPhrase != null && phrases.contains(savedPhrase)) {
        phrase = savedPhrase;
      }
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbeeh_count', count);
    await prefs.setInt('tasbeeh_target', target);
    await prefs.setInt('tasbeeh_cycles', completedCycles);
    await prefs.setString('tasbeeh_phrase', phrase);
  }

  Future<void> _addCustomPhrase() async {
    final controller = TextEditingController();
    final newPhrase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'إضافة ذكر جديد',
          style: TextStyle(color: AppColors.goldPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'اكتب الذكر هنا...',
            hintStyle: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'إلغاء',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.goldPrimary,
              foregroundColor: AppColors.textOnGold,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );

    if (newPhrase != null && newPhrase.isNotEmpty) {
      setState(() {
        if (!phrases.contains(newPhrase)) {
          phrases.add(newPhrase);
        }
        phrase = newPhrase;
      });
      final prefs = await SharedPreferences.getInstance();
      final currentCustom =
          prefs.getStringList('tasbeeh_custom_phrases') ?? <String>[];
      if (!currentCustom.contains(newPhrase)) {
        currentCustom.add(newPhrase);
        await prefs.setStringList('tasbeeh_custom_phrases', currentCustom);
      }
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'المسبحة الإلكترونية',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'إضافة ذكر',
            onPressed: _addCustomPhrase,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.goldLight,
            ),
          ),
        ],
      ),
      body: ArabesqueBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DropdownButtonFormField<String>(
                    value: phrase,
                    dropdownColor: AppColors.surfaceElevated,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'اختر الذكر',
                      labelStyle: const TextStyle(color: AppColors.goldLight),
                      filled: true,
                      fillColor: AppColors.searchFill.withValues(alpha: 0.75),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.goldBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.goldPrimary),
                      ),
                    ),
                    items: phrases
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(e),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => phrase = v);
                        _save();
                      }
                    },
                  ),
                  const SizedBox(height: 28),
                  Text(
                    phrase,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: AppColors.goldLight,
                    ),
                  ),
                  Text(
                    'الهدف: $target',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الدورة الحالية: ${completedCycles + 1}',
                    style: const TextStyle(
                      color: AppColors.goldPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 190,
                    height: 190,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.surfaceElevated,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: AppColors.goldPrimary.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                        ),
                        elevation: 5,
                      ),
                      onPressed: () {
                        setState(() {
                          if (count + 1 >= target) {
                            count = 0;
                            completedCycles++;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'أتممت الدورة رقم $completedCycles ($target تسبيحة) — بدأت دورة جديدة',
                                ),
                              ),
                            );
                          } else {
                            count++;
                          }
                        });
                        _save();
                      },
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.touch_app,
                            size: 36,
                            color: AppColors.goldLight,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'اضغط للتسبيح',
                            style: TextStyle(
                              fontSize: 17,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.goldBorder),
                        ),
                        onPressed: () {
                          setState(() {
                            count = 0;
                            completedCycles = 0;
                          });
                          _save();
                        },
                        icon: const Icon(
                          Icons.restart_alt,
                          color: AppColors.goldLight,
                        ),
                        label: const Text('إعادة ضبط'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.goldBorder),
                        ),
                        onPressed: () async {
                          final value = await showDialog<int>(
                            context: context,
                            builder: (ctx) {
                              final c = TextEditingController(text: '$target');
                              return AlertDialog(
                                backgroundColor: AppColors.surface,
                                title: const Text(
                                  'تحديد الهدف',
                                  style: TextStyle(color: AppColors.goldPrimary),
                                ),
                                content: TextField(
                                  controller: c,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'عدد التسبيحات',
                                    hintStyle: TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text(
                                      'إلغاء',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.goldPrimary,
                                      foregroundColor: AppColors.textOnGold,
                                    ),
                                    onPressed: () => Navigator.pop(
                                      ctx,
                                      int.tryParse(c.text),
                                    ),
                                    child: const Text('حفظ'),
                                  ),
                                ],
                              );
                            },
                          );
                          if (value != null && value > 0) {
                            setState(() {
                              target = value;
                              if (count >= target) {
                                count = 0;
                              }
                            });
                            _save();
                          }
                        },
                        icon: const Icon(
                          Icons.flag_outlined,
                          color: AppColors.goldLight,
                        ),
                        label: const Text('تغيير الهدف'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
