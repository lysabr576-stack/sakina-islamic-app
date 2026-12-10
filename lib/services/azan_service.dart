import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

enum RecitationKind { azan, iqamah }

class GlobalAudioOption {
  final String id;
  final String title;
  final String region;
  final String styleTag;
  final String assetPath;
  final bool supportsAzan;
  final bool supportsIqamah;

  const GlobalAudioOption({
    required this.id,
    required this.title,
    required this.region,
    required this.styleTag,
    required this.assetPath,
    this.supportsAzan = true,
    this.supportsIqamah = true,
  });
}

class PrayerCustomRule {
  final bool azanEnabled;
  final bool iqamahEnabled;
  final String? azanAudioId;
  final String? iqamahAudioId;
  final int iqamahDelayMinutes;

  const PrayerCustomRule({
    required this.azanEnabled,
    required this.iqamahEnabled,
    this.azanAudioId,
    this.iqamahAudioId,
    required this.iqamahDelayMinutes,
  });

  PrayerCustomRule copyWith({
    bool? azanEnabled,
    bool? iqamahEnabled,
    String? azanAudioId,
    bool clearAzanAudio = false,
    String? iqamahAudioId,
    bool clearIqamahAudio = false,
    int? iqamahDelayMinutes,
  }) {
    return PrayerCustomRule(
      azanEnabled: azanEnabled ?? this.azanEnabled,
      iqamahEnabled: iqamahEnabled ?? this.iqamahEnabled,
      azanAudioId: clearAzanAudio ? null : (azanAudioId ?? this.azanAudioId),
      iqamahAudioId:
          clearIqamahAudio ? null : (iqamahAudioId ?? this.iqamahAudioId),
      iqamahDelayMinutes: (iqamahDelayMinutes ?? this.iqamahDelayMinutes)
          .clamp(1, 90),
    );
  }

  Map<String, dynamic> toJson() => {
        'azanEnabled': azanEnabled,
        'iqamahEnabled': iqamahEnabled,
        'azanAudioId': azanAudioId,
        'iqamahAudioId': iqamahAudioId,
        'iqamahDelayMinutes': iqamahDelayMinutes,
      };

  factory PrayerCustomRule.fromJson(
    Map<String, dynamic> json, {
    required int defaultDelay,
  }) {
    return PrayerCustomRule(
      azanEnabled: (json['azanEnabled'] as bool?) ?? true,
      iqamahEnabled: (json['iqamahEnabled'] as bool?) ?? true,
      azanAudioId: json['azanAudioId'] as String?,
      iqamahAudioId: json['iqamahAudioId'] as String?,
      iqamahDelayMinutes:
          ((json['iqamahDelayMinutes'] as num?)?.toInt() ?? defaultDelay)
              .clamp(1, 90),
    );
  }
}

class AzanGlobalConfig {
  final bool autoAzanEnabled;
  final bool autoIqamahEnabled;
  final String defaultAzanId;
  final String defaultIqamahId;
  final String fajrAzanId;
  final bool useSeparateFajrAzan;
  final double volume;
  final List<String> favoriteIds;
  final Map<String, PrayerCustomRule> prayerRules;

  const AzanGlobalConfig({
    required this.autoAzanEnabled,
    required this.autoIqamahEnabled,
    required this.defaultAzanId,
    required this.defaultIqamahId,
    required this.fajrAzanId,
    required this.useSeparateFajrAzan,
    required this.volume,
    required this.favoriteIds,
    required this.prayerRules,
  });

  static Map<String, PrayerCustomRule> defaultRules() => {
        'fajr': const PrayerCustomRule(
          azanEnabled: true,
          iqamahEnabled: true,
          azanAudioId: 'audio_04_fajr_madinah',
          iqamahDelayMinutes: 25,
        ),
        'dhuhr': const PrayerCustomRule(
          azanEnabled: true,
          iqamahEnabled: true,
          iqamahDelayMinutes: 15,
        ),
        'asr': const PrayerCustomRule(
          azanEnabled: true,
          iqamahEnabled: true,
          iqamahDelayMinutes: 15,
        ),
        'maghrib': const PrayerCustomRule(
          azanEnabled: true,
          iqamahEnabled: true,
          iqamahDelayMinutes: 10,
        ),
        'isha': const PrayerCustomRule(
          azanEnabled: true,
          iqamahEnabled: true,
          iqamahDelayMinutes: 15,
        ),
      };

  factory AzanGlobalConfig.initial() => AzanGlobalConfig(
        autoAzanEnabled: true,
        autoIqamahEnabled: true,
        defaultAzanId: 'audio_01_makkah',
        defaultIqamahId: 'audio_18_iqamah_haram',
        fajrAzanId: 'audio_04_fajr_madinah',
        useSeparateFajrAzan: true,
        volume: 0.85,
        favoriteIds: const [
          'audio_01_makkah',
          'audio_02_madinah',
          'audio_03_egypt',
        ],
        prayerRules: defaultRules(),
      );

  AzanGlobalConfig copyWith({
    bool? autoAzanEnabled,
    bool? autoIqamahEnabled,
    String? defaultAzanId,
    String? defaultIqamahId,
    String? fajrAzanId,
    bool? useSeparateFajrAzan,
    double? volume,
    List<String>? favoriteIds,
    Map<String, PrayerCustomRule>? prayerRules,
  }) {
    return AzanGlobalConfig(
      autoAzanEnabled: autoAzanEnabled ?? this.autoAzanEnabled,
      autoIqamahEnabled: autoIqamahEnabled ?? this.autoIqamahEnabled,
      defaultAzanId: defaultAzanId ?? this.defaultAzanId,
      defaultIqamahId: defaultIqamahId ?? this.defaultIqamahId,
      fajrAzanId: fajrAzanId ?? this.fajrAzanId,
      useSeparateFajrAzan: useSeparateFajrAzan ?? this.useSeparateFajrAzan,
      volume: (volume ?? this.volume).clamp(0.0, 1.0),
      favoriteIds: favoriteIds ?? List<String>.from(this.favoriteIds),
      prayerRules:
          prayerRules ?? Map<String, PrayerCustomRule>.from(this.prayerRules),
    );
  }

  Map<String, dynamic> toJson() => {
        'autoAzanEnabled': autoAzanEnabled,
        'autoIqamahEnabled': autoIqamahEnabled,
        'defaultAzanId': defaultAzanId,
        'defaultIqamahId': defaultIqamahId,
        'fajrAzanId': fajrAzanId,
        'useSeparateFajrAzan': useSeparateFajrAzan,
        'volume': volume,
        'favoriteIds': favoriteIds,
        'prayerRules': {
          for (final entry in prayerRules.entries)
            entry.key: entry.value.toJson(),
        },
      };

  factory AzanGlobalConfig.fromJson(Map<String, dynamic> json) {
    final fallbackRules = defaultRules();
    final rawRules = (json['prayerRules'] as Map<String, dynamic>?) ?? {};
    final mergedRules = <String, PrayerCustomRule>{
      for (final entry in fallbackRules.entries)
        entry.key: rawRules[entry.key] is Map<String, dynamic>
            ? PrayerCustomRule.fromJson(
                rawRules[entry.key] as Map<String, dynamic>,
                defaultDelay: entry.value.iqamahDelayMinutes,
              )
            : entry.value,
    };

    return AzanGlobalConfig(
      autoAzanEnabled: (json['autoAzanEnabled'] as bool?) ?? true,
      autoIqamahEnabled: (json['autoIqamahEnabled'] as bool?) ?? true,
      defaultAzanId: (json['defaultAzanId'] as String?) ?? 'audio_01_makkah',
      defaultIqamahId:
          (json['defaultIqamahId'] as String?) ?? 'audio_18_iqamah_haram',
      fajrAzanId:
          (json['fajrAzanId'] as String?) ?? 'audio_04_fajr_madinah',
      useSeparateFajrAzan: (json['useSeparateFajrAzan'] as bool?) ?? true,
      volume: ((json['volume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      favoriteIds: ((json['favoriteIds'] as List<dynamic>?) ??
              const ['audio_01_makkah', 'audio_02_madinah'])
          .map((e) => e.toString())
          .toList(),
      prayerRules: mergedRules,
    );
  }
}

class AzanService {
  AzanService._();
  static final AzanService instance = AzanService._();

  static const String _configKey = 'sakina_azan_global_config_v2';
  static const String _playedDayKey = 'sakina_azan_played_day_v2';
  static const String _playedEventsKey = 'sakina_azan_played_events_v2';

  static const Map<String, String> prayerArabicNames = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  static const List<GlobalAudioOption> globalAudios = [
    GlobalAudioOption(
      id: 'audio_01_makkah',
      title: 'أذان المسجد الحرام — مكة',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'حجازي كلاسيكي',
      assetPath: 'assets/audio/01_azan_makkah.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_02_madinah',
      title: 'أذان المسجد النبوي — المدينة',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'مدني خاشع',
      assetPath: 'assets/audio/02_azan_madinah.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_03_egypt',
      title: 'الأذان المصري الأصيل',
      region: 'مصر · القاهرة',
      styleTag: 'مقامات مصرية',
      assetPath: 'assets/audio/03_azan_egypt_cairo.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_04_fajr_madinah',
      title: 'أذان الفجر — الصلاة خير من النوم',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'فجر هادئ',
      assetPath: 'assets/audio/04_azan_fajr_madinah.mp3',
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'audio_05_fajr_egypt',
      title: 'أذان الفجر — المدرسة المصرية',
      region: 'مصر · الإسكندرية',
      styleTag: 'فجر شجي',
      assetPath: 'assets/audio/05_azan_fajr_egypt.mp3',
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'audio_06_aqsa',
      title: 'أذان المسجد الأقصى المبارك',
      region: 'فلسطين · القدس',
      styleTag: 'شامي مقدسي',
      assetPath: 'assets/audio/06_azan_al_aqsa.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_07_damascus',
      title: 'أذان الجامع الأموي',
      region: 'سوريا · دمشق',
      styleTag: 'شامي عريق',
      assetPath: 'assets/audio/07_azan_damascus.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_08_istanbul',
      title: 'أذان جامع السلطان أحمد',
      region: 'تركيا · إسطنبول',
      styleTag: 'عثماني رصين',
      assetPath: 'assets/audio/08_azan_istanbul.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_09_morocco',
      title: 'أذان جامع الكتبية',
      region: 'المغرب · مراكش',
      styleTag: 'مغربي أندلسي',
      assetPath: 'assets/audio/09_azan_morocco.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_10_tunisia',
      title: 'أذان جامع الزيتونة',
      region: 'تونس · تونس العاصمة',
      styleTag: 'مغاربي متزن',
      assetPath: 'assets/audio/10_azan_tunisia.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_11_kuwait',
      title: 'أذان المسجد الكبير',
      region: 'الكويت · مدينة الكويت',
      styleTag: 'خليجي واضح',
      assetPath: 'assets/audio/11_azan_kuwait.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_12_uae',
      title: 'أذان جامع الشيخ زايد',
      region: 'الإمارات · أبوظبي',
      styleTag: 'خليجي هادئ',
      assetPath: 'assets/audio/12_azan_uae.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_13_qatar',
      title: 'أذان جامع الإمام محمد بن عبدالوهاب',
      region: 'قطر · الدوحة',
      styleTag: 'خليجي تقليدي',
      assetPath: 'assets/audio/13_azan_qatar.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_14_indonesia',
      title: 'أذان مسجد الاستقلال',
      region: 'إندونيسيا · جاكرتا',
      styleTag: 'آسيوي ناعم',
      assetPath: 'assets/audio/14_azan_indonesia.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_15_malaysia',
      title: 'أذان المسجد الوطني',
      region: 'ماليزيا · كوالالمبور',
      styleTag: 'ماليزي جهوري',
      assetPath: 'assets/audio/15_azan_malaysia.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_16_bosnia',
      title: 'أذان مسجد الغازي خسرو بك',
      region: 'البوسنة · سراييفو',
      styleTag: 'بلقاني أصيل',
      assetPath: 'assets/audio/16_azan_bosnia.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_17_oman',
      title: 'أذان جامع السلطان قابوس الأكبر',
      region: 'عُمان · مسقط',
      styleTag: 'عُماني وقور',
      assetPath: 'assets/audio/17_azan_oman.mp3',
    ),
    GlobalAudioOption(
      id: 'audio_18_iqamah_haram',
      title: 'إقامة الصلاة — الحرمين الشريفين',
      region: 'السعودية · الحرمين',
      styleTag: 'إقامة سريعة واضحة',
      assetPath: 'assets/audio/18_iqamah_haram.mp3',
      supportsAzan: false,
    ),
    GlobalAudioOption(
      id: 'audio_19_iqamah_egypt',
      title: 'إقامة الصلاة — المقام المصري',
      region: 'مصر · القاهرة',
      styleTag: 'إقامة مصرية',
      assetPath: 'assets/audio/19_iqamah_egypt.mp3',
      supportsAzan: false,
    ),
    GlobalAudioOption(
      id: 'audio_20_iqamah_levant',
      title: 'إقامة الصلاة — المقام الشامي',
      region: 'بلاد الشام · دمشق والقدس',
      styleTag: 'إقامة شامية',
      assetPath: 'assets/audio/20_iqamah_levant.mp3',
      supportsAzan: false,
    ),
  ];

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _player = AudioPlayer();

  Timer? _tickTimer;
  String? _lastTrackedDay;
  bool _initialized = false;

  final ValueNotifier<AzanGlobalConfig> configNotifier =
      ValueNotifier<AzanGlobalConfig>(AzanGlobalConfig.initial());
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> activeAudioIdNotifier =
      ValueNotifier<String?>(null);

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final config = await loadConfig();
    configNotifier.value = config;
    await _player.setVolume(config.volume);

    _player.playerStateStream.listen((state) {
      isPlayingNotifier.value = state.playing;
      if (!state.playing) {
        activeAudioIdNotifier.value = null;
      }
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

  Future<AzanGlobalConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) {
      return AzanGlobalConfig.initial();
    }
    try {
      return AzanGlobalConfig.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return AzanGlobalConfig.initial();
    }
  }

  Future<void> saveConfig(AzanGlobalConfig next) async {
    final clamped = next.copyWith(volume: next.volume.clamp(0.0, 1.0));
    configNotifier.value = clamped;
    await _player.setVolume(clamped.volume);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(clamped.toJson()));
  }

  Future<void> toggleFavorite(String audioId) async {
    final cfg = configNotifier.value;
    final nextFavs = List<String>.from(cfg.favoriteIds);
    if (nextFavs.contains(audioId)) {
      nextFavs.remove(audioId);
    } else {
      nextFavs.add(audioId);
    }
    await saveConfig(cfg.copyWith(favoriteIds: nextFavs));
  }

  String _dayKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  String _eventToken(String prayerKey, RecitationKind kind) =>
      '${prayerKey}_${kind.name}';

  Future<Set<String>> _ensureCurrentDayState({DateTime? reference}) async {
    final now = reference ?? DateTime.now();
    final currentDay = _dayKey(now);
    final prefs = await SharedPreferences.getInstance();
    final savedDay = prefs.getString(_playedDayKey);

    if (savedDay != currentDay || _lastTrackedDay != currentDay) {
      _lastTrackedDay = currentDay;
      await prefs.setString(_playedDayKey, currentDay);
      await prefs.setStringList(_playedEventsKey, const <String>[]);
      return <String>{};
    }

    return (prefs.getStringList(_playedEventsKey) ?? const <String>[]).toSet();
  }

  Future<bool> _hasPlayedToday(String prayerKey, RecitationKind kind) async {
    final played = await _ensureCurrentDayState();
    return played.contains(_eventToken(prayerKey, kind));
  }

  Future<void> _markPlayedToday(String prayerKey, RecitationKind kind) async {
    final played = await _ensureCurrentDayState();
    final token = _eventToken(prayerKey, kind);
    if (played.add(token)) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_playedEventsKey, played.toList());
    }
  }

  GlobalAudioOption resolveAudioFor(String prayerKey, RecitationKind kind) {
    final cfg = configNotifier.value;
    final rule = cfg.prayerRules[prayerKey];

    String targetId;
    if (kind == RecitationKind.azan) {
      targetId = rule?.azanAudioId ??
          ((prayerKey == 'fajr' && cfg.useSeparateFajrAzan)
              ? cfg.fajrAzanId
              : cfg.defaultAzanId);
    } else {
      targetId = rule?.iqamahAudioId ?? cfg.defaultIqamahId;
    }

    return globalAudios.firstWhere(
      (a) => a.id == targetId,
      orElse: () => globalAudios.first,
    );
  }

  Future<void> syncWithExistingPrayerTimes(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    await init();
    await _ensureCurrentDayState();
    await _scheduleBackgroundEvents(todayPrayerTimes);

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _checkAndTriggerDueEvents(todayPrayerTimes);
    });

    await _checkAndTriggerDueEvents(todayPrayerTimes);
  }

  Future<void> _checkAndTriggerDueEvents(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    final cfg = configNotifier.value;
    final now = DateTime.now();
    await _ensureCurrentDayState(reference: now);

    for (final entry in todayPrayerTimes.entries) {
      final prayerKey = entry.key;
      final prayerTime = entry.value;
      final rule = cfg.prayerRules[prayerKey] ??
          const PrayerCustomRule(
            azanEnabled: true,
            iqamahEnabled: true,
            iqamahDelayMinutes: 15,
          );

      if (cfg.autoAzanEnabled && rule.azanEnabled) {
        if (!await _hasPlayedToday(prayerKey, RecitationKind.azan)) {
          final diffSeconds = now.difference(prayerTime).inSeconds;
          if (diffSeconds >= 0 && diffSeconds <= 90) {
            await _markPlayedToday(prayerKey, RecitationKind.azan);
            await playEvent(
              prayerKey,
              RecitationKind.azan,
              fromBackground: false,
            );
          }
        }
      }

      if (cfg.autoIqamahEnabled && rule.iqamahEnabled) {
        final iqamahTime =
            prayerTime.add(Duration(minutes: rule.iqamahDelayMinutes));
        if (!await _hasPlayedToday(prayerKey, RecitationKind.iqamah)) {
          final diffSeconds = now.difference(iqamahTime).inSeconds;
          if (diffSeconds >= 0 && diffSeconds <= 90) {
            await _markPlayedToday(prayerKey, RecitationKind.iqamah);
            await playEvent(
              prayerKey,
              RecitationKind.iqamah,
              fromBackground: false,
            );
          }
        }
      }
    }
  }

  Future<void> playEvent(
    String prayerKey,
    RecitationKind kind, {
    bool fromBackground = false,
  }) async {
    await init();
    final cfg = configNotifier.value;
    final option = resolveAudioFor(prayerKey, kind);
    final prayerLabel = prayerArabicNames[prayerKey] ?? prayerKey;
    final kindLabel = kind == RecitationKind.azan ? 'أذان' : 'إقامة';

    await _player.setVolume(cfg.volume);

    if (fromBackground) {
      await _showNotification(
        idKey: '${prayerKey}_${kind.name}',
        title: 'حان الآن وقت $kindLabel $prayerLabel',
        body: '${option.title} · ${option.region}',
      );
    }

    try {
      activeAudioIdNotifier.value = option.id;
      await _player.stop();
      await _player.setAsset(option.assetPath);
      await _player.play();
    } catch (_) {
      activeAudioIdNotifier.value = null;
      await _showNotification(
        idKey: '${prayerKey}_${kind.name}_fallback',
        title: 'حان الآن وقت $kindLabel $prayerLabel',
        body: '${option.title} · ${option.region}',
      );
    }
  }

  Future<void> previewAudio(String audioId) async {
    await init();
    final cfg = configNotifier.value;
    final option = globalAudios.firstWhere(
      (a) => a.id == audioId,
      orElse: () => globalAudios.first,
    );

    await _player.setVolume(cfg.volume);
    try {
      activeAudioIdNotifier.value = option.id;
      await _player.stop();
      await _player.setAsset(option.assetPath);
      await _player.play();
    } catch (_) {
      activeAudioIdNotifier.value = null;
    }
  }

  Future<void> stopAudio() async {
    try {
      await _player.stop();
      activeAudioIdNotifier.value = null;
    } catch (_) {}
  }

  Future<void> _showNotification({
    required String idKey,
    required String title,
    required String body,
  }) async {
    const channelId = 'sakina_global_azan_iqamah_channel';
    const androidDetails = AndroidNotificationDetails(
      channelId,
      'الأذان والإقامة',
      channelDescription: 'تنبيهات الأذان والإقامة للصلوات الخمس',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    await _notifications.show(
      idKey.hashCode & 0x7fffffff,
      title,
      body,
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> _scheduleBackgroundEvents(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    await _notifications.cancelAll();
    final cfg = configNotifier.value;
    final now = DateTime.now();
    const channelId = 'sakina_global_azan_iqamah_scheduled';

    for (final entry in todayPrayerTimes.entries) {
      final prayerKey = entry.key;
      final prayerTime = entry.value;
      final prayerLabel = prayerArabicNames[prayerKey] ?? prayerKey;
      final rule = cfg.prayerRules[prayerKey] ??
          const PrayerCustomRule(
            azanEnabled: true,
            iqamahEnabled: true,
            iqamahDelayMinutes: 15,
          );

      if (cfg.autoAzanEnabled && rule.azanEnabled && prayerTime.isAfter(now)) {
        final azanAudio = resolveAudioFor(prayerKey, RecitationKind.azan);
        await _notifications.zonedSchedule(
          '${prayerKey}_azan'.hashCode & 0x7fffffff,
          'حان وقت أذان $prayerLabel',
          '${azanAudio.title} · ${azanAudio.region}',
          tz.TZDateTime.from(prayerTime, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              'جدولة الأذان والإقامة',
              channelDescription: 'جدولة الأذان والإقامة التلقائية',
              importance: Importance.max,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }

      if (cfg.autoIqamahEnabled && rule.iqamahEnabled) {
        final iqamahTime =
            prayerTime.add(Duration(minutes: rule.iqamahDelayMinutes));
        if (iqamahTime.isAfter(now)) {
          final iqamahAudio = resolveAudioFor(prayerKey, RecitationKind.iqamah);
          await _notifications.zonedSchedule(
            '${prayerKey}_iqamah'.hashCode & 0x7fffffff,
            'حان وقت إقامة صلاة $prayerLabel',
            '${iqamahAudio.title} · بعد ${rule.iqamahDelayMinutes} د من الأذان',
            tz.TZDateTime.from(iqamahTime, tz.local),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                channelId,
                'جدولة الأذان والإقامة',
                channelDescription: 'جدولة الأذان والإقامة التلقائية',
                importance: Importance.max,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(
                presentAlert: true,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    }
  }

  void dispose() {
    _tickTimer?.cancel();
    _player.dispose();
  }
}
