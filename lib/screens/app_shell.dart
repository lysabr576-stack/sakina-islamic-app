import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/app_colors.dart';
import 'home_screen.dart';
import 'quran_screen_new.dart';
import 'qibla_screen.dart';
import 'adhkar_screen.dart';
import 'tasbeeh_screen.dart';
import 'settings_screen.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _NavItem(this.label, this.icon, this.activeIcon);
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const int _qiblaIndex = 2;

  int index = 0;

  static const _items = [
    _NavItem('الرئيسية', Icons.home_outlined, Icons.home_rounded),
    _NavItem('القرآن', Icons.menu_book_outlined, Icons.menu_book_rounded),
    _NavItem('القبلة', Icons.explore_outlined, Icons.explore_rounded),
    _NavItem('الأذكار', Icons.wb_sunny_outlined, Icons.wb_sunny_rounded),
    _NavItem('المسبحة', Icons.fingerprint, Icons.fingerprint),
    _NavItem('الإعدادات', Icons.settings_outlined, Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomeScreen(),
      const QuranScreenNew(),
      QiblaScreen(active: index == _qiblaIndex),
      const AdhkarScreen(),
      const TasbeehScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: _SakinaNavBar(
        items: _items,
        selected: index,
        onSelected: (i) => setState(() => index = i),
      ),
    );
  }
}

class _SakinaNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  const _SakinaNavBar({
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLang.dir,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.navBarBg,
          border: Border(
            top: BorderSide(
              color: AppColors.goldPrimary.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavButton(
                      item: items[i],
                      selected: i == selected,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.goldLight : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        highlightShape: BoxShape.rectangle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: selected ? 52 : 34,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.goldPrimary.withValues(alpha: 0.22)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? AppColors.goldPrimary.withValues(alpha: 0.5)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                color: color,
                fontSize: 11,
                height: 1.1,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
