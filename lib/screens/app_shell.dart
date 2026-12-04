import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import '../main.dart';
import 'home_screen.dart';
import 'quran_screen_new.dart';
import 'adhkar_screen.dart';
import 'tasbeeh_screen.dart';
import 'settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  final pages = const [
    HomeScreen(), QuranScreenNew(), AdhkarScreen(), TasbeehScreen(), SettingsScreen(),
  ];
  final labels = const ['الرئيسية', 'القرآن', 'الأذكار', 'المسبحة', 'الإعدادات'];
  final icons = const [Icons.home_rounded, Icons.menu_book_rounded, Icons.wb_sunny_outlined, Icons.fingerprint, Icons.settings_rounded];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
  backgroundColor: AppColors.navBarBg,
        indicatorColor: AppColors.goldBorder,
        iconTheme: WidgetStatePropertyAll(
  IconThemeData(color: AppColors.textSecondary),
),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
  (states) => TextStyle(
    color: states.contains(WidgetState.selected)
        ? AppColors.goldLight
        : AppColors.textSecondary,
  ),
),
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: List.generate(labels.length, (i) => NavigationDestination(
          icon: Icon(icons[i]), label: labels[i],
        )),
      ),
    );
  }
}
