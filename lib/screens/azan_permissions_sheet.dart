import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;
import 'package:sakina/l10n/lang.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakina/services/azan_service.dart';

const Color _bgDark = Color(0xFF0A1E15);
const Color _cardTop = Color(0xFF1F4737);
const Color _cardBottom = Color(0xFF122B20);
const Color _goldBright = Color(0xFFE8CE82);

/// يتأكد من اكتمال الأذونات التي يحتاجها الأذان قبل تفعيله.
/// يعيد true إن كانت مكتملة (أو أكملها المستخدم) وأراد التفعيل.
Future<bool> ensureAzanPermissions(BuildContext context) async {
  final status = await AzanService.instance.azanPermissionStatus();
  if (status.allRequiredGranted) return true;
  if (!context.mounted) return false;
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AzanPermissionsSheet(),
  );
  return result == true;
}

/// شريط تنبيه يظهر عندما يكون الأذان مفعّلاً وتنقصه أذونات.
class AzanPermissionsBanner extends StatefulWidget {
  final bool enabled;
  const AzanPermissionsBanner({super.key, required this.enabled});

  @override
  State<AzanPermissionsBanner> createState() => _AzanPermissionsBannerState();
}

class _AzanPermissionsBannerState extends State<AzanPermissionsBanner>
    with WidgetsBindingObserver {
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void didUpdateWidget(covariant AzanPermissionsBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _refresh();
  }

  Future<void> _refresh() async {
    final status = await AzanService.instance.azanPermissionStatus();
    if (!mounted) return;
    setState(() => _missing = !status.allRequiredGranted);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !_missing) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2E12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldBright.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _goldBright),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'الأذان يحتاج أذونات حتى يعمل والتطبيق مغلق أو الشاشة مقفلة.',
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _goldBright,
              foregroundColor: _bgDark,
            ),
            onPressed: () async {
              await ensureAzanPermissions(context);
              if (mounted) _refresh();
            },
            child: Text('إكمال', style: GoogleFonts.cairo(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _AzanPermissionsSheet extends StatefulWidget {
  const _AzanPermissionsSheet();

  @override
  State<_AzanPermissionsSheet> createState() => _AzanPermissionsSheetState();
}

class _AzanPermissionsSheetState extends State<_AzanPermissionsSheet>
    with WidgetsBindingObserver {
  AzanPermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final status = await AzanService.instance.azanPermissionStatus();
    if (!mounted) return;
    setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final service = AzanService.instance;

    return Directionality(
      textDirection: AppLang.dir,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_cardTop, _cardBottom],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: status == null
              ? const SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(color: _goldBright),
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'أذونات الأذان',
                        style: GoogleFonts.cairo(
                          color: _goldBright,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'فعّل الأذونات التالية ليعمل الأذان في وقته حتى لو '
                        'كان التطبيق مغلقاً أو الشاشة مقفلة.',
                        style: GoogleFonts.cairo(
                          color: Colors.white70,
                          fontSize: 12.5,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PermissionRow(
                        icon: Icons.notifications_active_rounded,
                        title: 'الإشعارات',
                        subtitle: 'لإظهار تنبيه الأذان والعدّاد',
                        granted: status.notifications,
                        onAction: () async {
                          await service.requestNotificationPermission();
                          _refresh();
                        },
                      ),
                      _PermissionRow(
                        icon: Icons.battery_charging_full_rounded,
                        title: 'استثناء البطارية',
                        subtitle: 'حتى لا يوقف النظام الأذان في الخلفية',
                        granted: status.battery,
                        onAction: () async {
                          await service.requestBatteryExemption();
                          _refresh();
                        },
                      ),
                      _PermissionRow(
                        icon: Icons.lock_open_rounded,
                        title: 'عرض شاشة الأذان فوق القفل',
                        subtitle: 'لتظهر الشاشة وتوقظ الهاتف وقت الأذان',
                        granted: status.fullScreen,
                        onAction: () async {
                          await service.requestFullScreenPermission();
                          _refresh();
                        },
                      ),
                      _PermissionRow(
                        icon: Icons.layers_rounded,
                        title: 'الظهور فوق التطبيقات الأخرى (موصى به)',
                        subtitle:
                            'يفتح شاشة الأذان تلقائياً حتى لو كنت داخل تطبيق '
                            'آخر. ليس شرطاً لتفعيل الأذان.',
                        granted: status.overlay,
                        onAction: () async {
                          await service.requestOverlayPermission();
                          _refresh();
                        },
                      ),
                      if (status.needsAutostart)
                        _PermissionRow(
                          icon: Icons.power_settings_new_rounded,
                          title: 'التشغيل التلقائي',
                          subtitle:
                              'مطلوب في جهازك حتى لا يلغي النظام الأذان عند '
                              'إغلاق التطبيق. لا يمكن للتطبيق معرفة حالته، '
                              'فأكّد بعد تفعيله.',
                          granted: status.autostartConfirmed,
                          onAction: () => service.openAutoStartSettings(),
                          extra: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: _goldBright,
                            checkColor: _bgDark,
                            value: status.autostartConfirmed,
                            title: Text(
                              'فعّلت التشغيل التلقائي',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 12.5,
                              ),
                            ),
                            onChanged: (v) async {
                              await service.setAutostartConfirmed(v ?? false);
                              _refresh();
                            },
                          ),
                        ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _goldBright,
                            foregroundColor: _bgDark,
                            disabledBackgroundColor: Colors.white12,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: status.allRequiredGranted
                              ? () => Navigator.of(context).pop(true)
                              : null,
                          child: Text(
                            status.allRequiredGranted
                                ? 'تفعيل الأذان'
                                : 'أكمل الأذونات أولاً',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(
                            'ليس الآن',
                            style: GoogleFonts.cairo(color: Colors.white70),
                          ),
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

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final Future<void> Function() onAction;
  final Widget? extra;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onAction,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: granted
              ? Colors.greenAccent.withValues(alpha: 0.5)
              : _goldBright.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _goldBright),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.cairo(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (granted)
                const Icon(Icons.check_circle_rounded,
                    color: Colors.greenAccent)
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _goldBright,
                    side: BorderSide(
                      color: _goldBright.withValues(alpha: 0.7),
                    ),
                  ),
                  onPressed: onAction,
                  child: Text('تفعيل', style: GoogleFonts.cairo(fontSize: 12)),
                ),
            ],
          ),
          if (extra != null) extra!,
        ],
      ),
    );
  }
}
