import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class MuezzinOption {
  final String id;
  final String name;
  final String assetPath;

  const MuezzinOption({
    required this.id,
    required this.name,
    required this.assetPath,
  });
}

class AzanConfig {
  final bool autoAzanEnabled;
  final String defaultMuezzinId;
  final String fajrMuezzinId;
  final bool useSeparateFajrMuezzin;
  final double volume; // 0.0 -> 1.0
  final Map<String, bool> enabledPrayers; // keys: fajr, dhuhr, asr, maghrib, isha

  const AzanConfig({
    required this.autoAzanEnabled,
    required this.defaultMuezzinId,
    required this.fajrMuezzinId,
    required this.useSeparateFajrMuezzin,
    required this.volume,
    required this.enabledPrayers,
  });

  static const Map<String, bool> defaultEnabledPrayers = {
    'fajr': true,
    'dhuhr': true,
    'asr': true,
    'maghrib': true,
    'isha': true,
  };

  factory AzanConfig.initial() => const AzanConfig(
        autoAzanEnabled: true,
        defaultMuezzinId: 'makkah',
        fajrMuezzinId: 'fajr_madinah',
        useSeparateFajrMuezzin: true,
        volume: 0.85,
        enabledPrayers: defaultEnabledPrayers,
      );

  AzanConfig copyWith({
    bool? autoAzanEnabled,
    String? defaultMuezzinId,
    String? fajrMuezzinId,
    bool? useSeparateFajrMuezzin,
    double? volume,
    Map<String, bool>? enabledPrayers,
  }) {
    return AzanConfig(
      autoAzanEnabled: autoAzanEnabled ?? this.autoAzanEnabled,
      defaultMuezzinId: defaultMuezzinId ?? this.defaultMuezzinId,
      fajrMuezzinId: fajrMuezzinId ?? this.fajrMuezzinId,
      useSeparateFajrMuezzin:
          useSeparateFajrMuezzin ?? this.useSeparateFajrMuezzin,
      volume: (volume ?? this.volume).clamp(0.0, 1.0),
      enabledPrayers: enabledPrayers ?? Map<String, bool>.from(this.enabledPrayers),
    );
  }

  Map<String, dynamic> toJson() => {
        'autoAzanEnabled': autoAzanEnabled,
        'defaultMuezzinId': defaultMuezzinId,
        'fajrMuezzinId': fajrMuezzinId,
        'useSeparateFajrMuezzin': useSeparateFajrMuezzin,
        'volume': volume,
        'enabledPrayers': enabledPrayers,
      };

  factory AzanConfig.fromJson(Map<String, dynamic> json) {
    final rawMap = (json['enabledPrayers'] as Map<String, dynamic>?) ?? {};
    final mergedPrayers = {
      for (final entry in defaultEnabledPrayers.entries)
        entry.key: (rawMap[entry.key] as bool?) ?? entry.value,
    };
    return AzanConfig(
      autoAzanEnabled: (json['autoAzanEnabled'] as bool?) ?? true,
      defaultMuezzinId: (json['defaultMuezzinId'] as String?) ?? 'makkah',
      fajrMuezzinId: (json['fajrMuezzinId'] as String?) ?? 'fajr_madinah',
      useSeparateFajrMuezzin: (json['useSeparateFajrMuezzin'] as bool?) ?? true,
      volume: ((json['volume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      enabledPrayers: mergedPrayers,
    );
  }
}

class AzanService {
  AzanService._();
  static final AzanService instance = AzanService._();

  static const String _configKey = 'sakina_azan_config_v1';
  static const String _playedDayKey = 'sakina_azan_played_day_v1';
  static const String _playedSetKey = 'sakina_azan_played_prayers_v1';

  // عدّل مسارات الملفات الصوتية لتطابق ملفاتك داخل assets/audio/
  static const List<MuezzinOption> muezzins = [
    MuezzinOption(
      id: 'makkah',
      name: 'أذان مكة المكرمة',
      assetPath: 'assets/audio/azan_makkah.mp3',
    ),
    MuezzinOption(
      id: 'madinah',
      name: 'أذان المسجد النبوي',
      assetPath: 'assets/audio/azan_madinah.mp3',
    ),
    MuezzinOption(
      id: 'egypt',
      name: 'أذان مصري كلاسيكي',
      assetPath: 'assets/audio/azan_egypt.mp3',
    ),
    MuezzinOption(
      id: 'fajr_madinah',
      name: 'أذان الفجر — المدينة',
      assetPath: 'assets/audio/azan_fajr_madinah.mp3',
    ),
  ];

  static const Map<String, String> prayerArabicNames = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _player = AudioPlayer();

  Timer? _tickTimer;
  String? _lastTrackedDay;
  bool _initialized = false;

  final ValueNotifier<AzanConfig> configNotifier =
      ValueNotifier<AzanConfig>(AzanConfig.initial());
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final config = await loadConfig();
    configNotifier.value = config;
    await _player.setVolume(config.volume);

    _player.playerStateStream.listen((state) {
      isPlayingNotifier.value = state.playing;
    });

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _notifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
    );

    await requestPermissionsIfNeeded();
    await _ensureCurrentDayState();
    _initialized = true;
  }

  Future<void> requestPermissionsIfNeeded() async {
    if (Platform.isAndroid) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    } else if (Platform.isIOS) {
      final iosPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  Future<AzanConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) {
      return AzanConfig.initial();
    }
    try {
      return AzanConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AzanConfig.initial();
    }
  }

  Future<void> saveConfig(AzanConfig next) async {
    final clamped = next.copyWith(volume: next.volume.clamp(0.0, 1.0));
    configNotifier.value = clamped;
    await _player.setVolume(clamped.volume);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(clamped.toJson()));
  }

  String _dayKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  Future<Set<String>> _ensureCurrentDayState({DateTime? reference}) async {
    final now = reference ?? DateTime.now();
    final currentDay = _dayKey(now);
    final prefs = await SharedPreferences.getInstance();
    final savedDay = prefs.getString(_playedDayKey);

    if (savedDay != currentDay || _lastTrackedDay != currentDay) {
      _lastTrackedDay = currentDay;
      await prefs.setString(_playedDayKey, currentDay);
      await prefs.setStringList(_playedSetKey, const <String>[]);
      return <String>{};
    }

    return (prefs.getStringList(_playedSetKey) ?? const <String>[]).toSet();
  }

  Future<bool> _hasPlayedToday(String prayerKey) async {
    final played = await _ensureCurrentDayState();
    return played.contains(prayerKey);
  }

  Future<void> _markPlayedToday(String prayerKey) async {
    final played = await _ensureCurrentDayState();
    if (played.add(prayerKey)) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_playedSetKey, played.toList());
    }
  }

  MuezzinOption resolveMuezzinForPrayer(String prayerKey) {
    final cfg = configNotifier.value;
    final targetId = (prayerKey == 'fajr' && cfg.useSeparateFajrMuezzin)
        ? cfg.fajrMuezzinId
        : cfg.defaultMuezzinId;

    return muezzins.firstWhere(
      (m) => m.id == targetId,
      orElse: () => muezzins.first,
    );
  }

  /// يربط مراقبة الوقت وإشعارات الأذان بخريطة المواقيت الموجودة في البرنامج:
  /// مثال المفاتيح: {'fajr': DateTime(...), 'dhuhr': DateTime(...), ...}
  Future<void> syncWithExistingPrayerTimes(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    await init();
    await _ensureCurrentDayState();
    await _scheduleBackgroundNotifications(todayPrayerTimes);

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _checkAndTriggerDueAzan(todayPrayerTimes);
    });

    await _checkAndTriggerDueAzan(todayPrayerTimes);
  }

  Future<void> _checkAndTriggerDueAzan(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    final cfg = configNotifier.value;
    final now = DateTime.now();
    await _ensureCurrentDayState(reference: now);

    if (!cfg.autoAzanEnabled) return;

    for (final entry in todayPrayerTimes.entries) {
      final prayerKey = entry.key;
      final prayerTime = entry.value;

      if (cfg.enabledPrayers[prayerKey] != true) continue;
      if (await _hasPlayedToday(prayerKey)) continue;

      // نافذة سماح دقيقة واحدة بعد دخول الوقت لتفادي تفويت الثواني
      final diffSeconds = now.difference(prayerTime).inSeconds;
      if (diffSeconds >= 0 && diffSeconds <= 90) {
        await _markPlayedToday(prayerKey);
        await playAzanForPrayer(prayerKey, fromBackground: false);
      }
    }
  }

  Future<void> playAzanForPrayer(
    String prayerKey, {
    bool fromBackground = false,
  }) async {
    await init();
    final cfg = configNotifier.value;
    final muezzin = resolveMuezzinForPrayer(prayerKey);
    final arabicName = prayerArabicNames[prayerKey] ?? prayerKey;

    await _player.setVolume(cfg.volume);

    if (fromBackground) {
      await _showAzanNotification(prayerKey, arabicName, muezzin.name);
    }

    try {
      await _player.stop();
      await _player.setAsset(muezzin.assetPath);
      await _player.play();
    } catch (_) {
      // في حال عدم وجود ملف صوتي محلي بعد، يظهر إشعار الأذان بوضوح دون تعطل التطبيق
      await _showAzanNotification(prayerKey, arabicName, muezzin.name);
    }
  }

  Future<void> previewMuezzin(String muezzinId) async {
    await init();
    final cfg = configNotifier.value;
    final m = muezzins.firstWhere(
      (item) => item.id == muezzinId,
      orElse: () => muezzins.first,
    );
    await _player.setVolume(cfg.volume);
    try {
      await _player.stop();
      await _player.setAsset(m.assetPath);
      await _player.play();
    } catch (_) {}
  }

  Future<void> stopAzan() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  Future<void> _showAzanNotification(
    String prayerKey,
    String arabicName,
    String muezzinName,
  ) async {
    const channelId = 'sakina_azan_channel';
    final androidDetails = AndroidNotificationDetails(
      channelId,
      'الأذان التلقائي',
      channelDescription: 'تنبيهات دخول وقت الصلاة وصوت الأذان',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    await _notifications.show(
      prayerKey.hashCode & 0x7fffffff,
      'حان الآن موعد أذان $arabicName',
      'المؤذن: $muezzinName',
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }

  Future<void> _scheduleBackgroundNotifications(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    await _notifications.cancelAll();
    final cfg = configNotifier.value;
    if (!cfg.autoAzanEnabled) return;

    final now = DateTime.now();
    const channelId = 'sakina_azan_scheduled_channel';

    for (final entry in todayPrayerTimes.entries) {
      final prayerKey = entry.key;
      final scheduledTime = entry.value;

      if (cfg.enabledPrayers[prayerKey] != true) continue;
      if (!scheduledTime.isAfter(now)) continue;

      final arabicName = prayerArabicNames[prayerKey] ?? prayerKey;
      final muezzin = resolveMuezzinForPrayer(prayerKey);
      final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

      final androidDetails = AndroidNotificationDetails(
        channelId,
        'جدولة الأذان',
        channelDescription: 'جدولة الأذان التلقائي للصلوات الخمس',
        importance: Importance.max,
        priority: Priority.high,
      );

      await _notifications.zonedSchedule(
        prayerKey.hashCode & 0x7fffffff,
        'حان وقت صلاة $arabicName',
        'الأذان — $muezzin',
        tzTime,
        NotificationDetails(
          android: androidDetails,
          iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  void dispose() {
    _tickTimer?.cancel();
    _player.dispose();
  }
}
