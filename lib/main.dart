import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(SakinaApp(isDark: prefs.getBool('dark_mode') ?? false));
}

class SakinaApp extends StatefulWidget {
  const SakinaApp({super.key, required this.isDark});
  final bool isDark;

  static SakinaAppState of(BuildContext context) =>
      context.findAncestorStateOfType<SakinaAppState>()!;

  @override
  State<SakinaApp> createState() => SakinaAppState();
}

class SakinaAppState extends State<SakinaApp> {
  late bool isDark = widget.isDark;

  Future<void> toggleTheme() async {
    setState(() => isDark = !isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', isDark);
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF123D32);
    const gold = Color(0xFFC8A45D);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'سكينة',
      locale: const Locale('ar'),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF5F3ED),
        appBarTheme: const AppBarTheme(backgroundColor: green, foregroundColor: Colors.white),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFEFA),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: gold),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF101B17),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF123D32), foregroundColor: Colors.white),
        cardTheme: CardThemeData(
          color: const Color(0xFF192720),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AppShell(),
    );
  }
}
