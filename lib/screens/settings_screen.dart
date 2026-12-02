import 'package:flutter/material.dart';
import '../main.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإعدادات')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: ListTile(
        leading: const Icon(Icons.dark_mode_outlined),
        title: const Text('الوضع الليلي'),
        subtitle: const Text('تبديل مظهر التطبيق'),
        trailing: Switch(value: SakinaApp.of(context).isDark, onChanged: (_) => SakinaApp.of(context).toggleTheme()),
      )),
      const Card(child: ListTile(leading: Icon(Icons.location_city), title: Text('المدينة'), subtitle: Text('الإسكندرية – مصر (إعداد مبدئي)'))),
      const Card(child: ListTile(leading: Icon(Icons.notifications_outlined), title: Text('الإشعارات'), subtitle: Text('سيتم تنفيذ تنبيهات الصلاة والورد في مرحلة لاحقة'))),
      const Card(child: ListTile(leading: Icon(Icons.privacy_tip_outlined), title: Text('الخصوصية'), subtitle: Text('لا توجد حسابات أو مزامنة سحابية في هذه النسخة الأولية'))),
      const Card(child: ListTile(leading: Icon(Icons.info_outline), title: Text('حول سكينة'), subtitle: Text('نسخة تطوير أولية 0.1.0'))),
    ]),
  );
}
