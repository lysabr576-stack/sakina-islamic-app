import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import 'package:sakina/l10n/lang.dart' as lang;
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await lang.AppLang.load();
  runApp(SakinaApp(
    isDark: prefs.getBool('dark_mode') ?? true,
    fontScale: prefs.getDouble('font_scale') ?? 1.0,
  ));
}

class SakinaApp extends StatefulWidget {
  const SakinaApp({super.key, required this.isDark, this.fontScale = 1.0});
  final bool isDark;
  final double fontScale;

  static SakinaAppState of(BuildContext context) =>
      context.findAncestorStateOfType<SakinaAppState>()!;

  @override
  State<SakinaApp> createState() => SakinaAppState();
}

class SakinaAppState extends State<SakinaApp> {
  late bool isDark = widget.isDark;
  late double fontScale = widget.fontScale;

  Future<void> toggleTheme() => setDark(!isDark);

  Future<void> setDark(bool value) async {
    setState(() => isDark = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', isDark);
  }

  Future<void> setFontScale(double value) async {
    setState(() => fontScale = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('font_scale', value);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: lang.AppLang.code,
      builder: (context, code, _) => _buildApp(code),
    );
  }

  Widget _buildApp(String code) {
    return MaterialApp(
      key: ValueKey<String>(code),
      debugShowCheckedModeBanner: false,
      title: code == 'en' ? 'Sakina' : 'سكينة',
      locale: Locale(code),
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.surfaceElevated,
          primary: AppColors.surfaceElevated,
          secondary: AppColors.goldPrimary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F3ED),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surfaceElevated,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFEFA),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.goldPrimary,
          foregroundColor: AppColors.textOnGold,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.surfaceElevated,
          primary: AppColors.surfaceElevated,
          secondary: AppColors.goldPrimary,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surfaceElevated,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.goldPrimary,
          foregroundColor: AppColors.textOnGold,
        ),
      ),
      builder: (context, child) {
        final safeChild = child ?? const SizedBox.shrink();
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(fontScale),
          ),
          child: Directionality(
            textDirection: lang.AppLang.dir,
            child: safeChild,
          ),
        );
      },
      home: const AppShell(),
    );
  }
}
