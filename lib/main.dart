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
    const emeraldPrimary = Color(0xFF0D3B29);
    const emeraldDarkBg = Color(0xFF072318);
    const emeraldCardDark = Color(0xFF124632);
    const emeraldLightBg = Color(0xFFF5F3ED);
    const emeraldCardLight = Color(0xFFFFFEFA);
    const gold = Color(0xFFD4AF37);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'سكينة',
      locale: const Locale('ar'),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: emeraldPrimary,
          primary: emeraldPrimary,
          secondary: gold,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: emeraldLightBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: emeraldPrimary,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: emeraldCardLight,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: gold,
          foregroundColor: Color(0xFF072318),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: emeraldPrimary,
          primary: emeraldPrimary,
          secondary: gold,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: emeraldDarkBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: emeraldPrimary,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: emeraldCardDark,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: gold,
          foregroundColor: Color(0xFF072318),
        ),
      ),
      builder: (context, child) {
        final safeChild = child ?? const SizedBox.shrink();
        return Directionality(
          textDirection: TextDirection.rtl,
          child: safeChild,
        );
      },
      home: const AppShell(),
    );
  }
}
