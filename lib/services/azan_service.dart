import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart' as adhan;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:sakina/l10n/lang.dart';
import 'prayer_service.dart';
import 'reminder_service.dart';

enum RecitationKind { azan, iqamah }

class GlobalAudioOption {
  final String id;
  final String title;
  final String region;
  final String styleTag;
  final String assetPath;
  final String? audioUrl;
  final bool supportsAzan;
  final bool supportsIqamah;

  const GlobalAudioOption({
    required this.id,
    required this.title,
    required this.region,
    required this.styleTag,
    required this.assetPath,
    this.audioUrl,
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

/// الأذان الافتراضي (أول أذان بالاسم في المكتبة).
const String _defaultAzanId = 'azan_named_01';

class AzanGlobalConfig {
  final bool autoAzanEnabled;
  final bool autoIqamahEnabled;
  final bool showCountdownTimer;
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
    required this.showCountdownTimer,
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
          azanAudioId: 'azan_04_fajr_madinah',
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
        showCountdownTimer: true,
        defaultAzanId: _defaultAzanId,
        defaultIqamahId: 'iqamah_mishary',
        fajrAzanId: 'azan_04_fajr_madinah',
        useSeparateFajrAzan: true,
        volume: 0.85,
        favoriteIds: const [
          _defaultAzanId,
          'iqamah_mishary',
        ],
        prayerRules: defaultRules(),
      );

  AzanGlobalConfig copyWith({
    bool? autoAzanEnabled,
    bool? autoIqamahEnabled,
    bool? showCountdownTimer,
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
      showCountdownTimer: showCountdownTimer ?? this.showCountdownTimer,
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
        'showCountdownTimer': showCountdownTimer,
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
      showCountdownTimer: (json['showCountdownTimer'] as bool?) ?? true,
      defaultAzanId: (json['defaultAzanId'] as String?) ?? _defaultAzanId,
      defaultIqamahId:
          (json['defaultIqamahId'] as String?) ?? 'iqamah_mishary',
      fajrAzanId:
          (json['fajrAzanId'] as String?) ?? 'azan_04_fajr_madinah',
      useSeparateFajrAzan: (json['useSeparateFajrAzan'] as bool?) ?? true,
      volume: ((json['volume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      favoriteIds: ((json['favoriteIds'] as List<dynamic>?) ??
              const [_defaultAzanId])
          .map((e) => e.toString())
          .toList(),
      prayerRules: mergedRules,
    );
  }
}

/// حالة أذونات الأذان على الجهاز.
class AzanPermissionStatus {
  final bool notifications;
  final bool battery;
  final bool fullScreen;
  final bool exactAlarms;
  final bool overlay;
  final bool needsAutostart;
  final bool autostartConfirmed;

  const AzanPermissionStatus({
    required this.notifications,
    required this.battery,
    required this.fullScreen,
    required this.exactAlarms,
    required this.overlay,
    required this.needsAutostart,
    required this.autostartConfirmed,
  });

  /// الأذونات التي لا يعمل الأذان بموثوقية بدونها.
  bool get allRequiredGranted =>
      notifications &&
      battery &&
      fullScreen &&
      (!needsAutostart || autostartConfirmed);
}

class AzanService {
  static const MethodChannel _nativeAdhanChannel =
      MethodChannel('com.sakina.adhan/scheduler');
  AzanService._() {
    _nativeAdhanChannel.setMethodCallHandler(_onNativeCall);
  }
  static final AzanService instance = AzanService._();

  static const String _configKey = 'sakina_azan_global_config_v3';
  static const String _playedDayKey = 'sakina_azan_played_day_v3';
  static const String _playedEventsKey = 'sakina_azan_played_events_v3';
  static const int _countdownNotificationId = 900101;
  static const String _countdownChannelId = 'sakina_prayer_countdown_channel';

  static const Map<String, String> prayerArabicNames = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  static const List<GlobalAudioOption> _builtInAudios = [
    // 20 صوت أذان
    GlobalAudioOption(
      id: 'azan_03_egypt_cairo',
      title: 'الأذان المصري الأصيل',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مقامات مصرية',
      assetPath: 'assets/audio/03_azan_egypt_cairo.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_04_fajr_madinah',
      title: 'أذان الفجر — الصلاة خير من النوم',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'أذان · فجر هادئ',
      assetPath: 'assets/audio/04_azan_fajr_madinah.mp3',
      audioUrl:
          'https://archive.org/download/adhan.notifications/Mishary_Rashid_al_Afasy_Fajr_Adhan.ogg',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_05_fajr_egypt',
      title: 'أذان الفجر — المدرسة المصرية',
      region: 'مصر · الإسكندرية',
      styleTag: 'أذان · فجر شجي',
      assetPath: 'assets/audio/05_azan_fajr_egypt.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_06_al_aqsa',
      title: 'أذان المسجد الأقصى المبارك',
      region: 'فلسطين · القدس',
      styleTag: 'أذان · شامي مقدسي',
      assetPath: 'assets/audio/06_azan_al_aqsa.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_07_damascus',
      title: 'أذان الجامع الأموي',
      region: 'سوريا · دمشق',
      styleTag: 'أذان · شامي عريق',
      assetPath: 'assets/audio/07_azan_damascus.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_08_istanbul',
      title: 'أذان جامع السلطان أحمد',
      region: 'تركيا · إسطنبول',
      styleTag: 'أذان · عثماني رصين',
      assetPath: 'assets/audio/08_azan_istanbul.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_09_morocco',
      title: 'أذان جامع الكتبية',
      region: 'المغرب · مراكش',
      styleTag: 'أذان · مغربي أندلسي',
      assetPath: 'assets/audio/09_azan_morocco.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_10_tunisia',
      title: 'أذان جامع الزيتونة',
      region: 'تونس · تونس العاصمة',
      styleTag: 'أذان · مغاربي متزن',
      assetPath: 'assets/audio/10_azan_tunisia.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_11_kuwait',
      title: 'أذان المسجد الكبير',
      region: 'الكويت · مدينة الكويت',
      styleTag: 'أذان · خليجي واضح',
      assetPath: 'assets/audio/11_azan_kuwait.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_12_uae',
      title: 'أذان جامع الشيخ زايد',
      region: 'الإمارات · أبوظبي',
      styleTag: 'أذان · خليجي هادئ',
      assetPath: 'assets/audio/12_azan_uae.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_13_qatar',
      title: 'أذان جامع الإمام محمد بن عبدالوهاب',
      region: 'قطر · الدوحة',
      styleTag: 'أذان · خليجي تقليدي',
      assetPath: 'assets/audio/13_azan_qatar.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_14_indonesia',
      title: 'أذان مسجد الاستقلال',
      region: 'إندونيسيا · جاكرتا',
      styleTag: 'أذان · آسيوي ناعم',
      assetPath: 'assets/audio/14_azan_indonesia.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_15_malaysia',
      title: 'أذان المسجد الوطني',
      region: 'ماليزيا · كوالالمبور',
      styleTag: 'أذان · ماليزي جهوري',
      assetPath: 'assets/audio/15_azan_malaysia.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_16_bosnia',
      title: 'أذان مسجد الغازي خسرو بك',
      region: 'البوسنة · سراييفو',
      styleTag: 'أذان · بلقاني أصيل',
      assetPath: 'assets/audio/16_azan_bosnia.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_17_oman',
      title: 'أذان جامع السلطان قابوس الأكبر',
      region: 'عُمان · مسقط',
      styleTag: 'أذان · عُماني وقور',
      assetPath: 'assets/audio/17_azan_oman.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_18_jordan',
      title: 'أذان مسجد الملك عبدالله الأول',
      region: 'الأردن · عمّان',
      styleTag: 'أذان · شامي هادئ',
      assetPath: 'assets/audio/18_azan_jordan.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_19_algeria',
      title: 'أذان الجامع الأعظم',
      region: 'الجزائر · الجزائر العاصمة',
      styleTag: 'أذان · مغاربي رصين',
      assetPath: 'assets/audio/19_azan_algeria.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_20_india_delhi',
      title: 'أذان المسجد الجامع',
      region: 'الهند · دلهي',
      styleTag: 'أذان · شبه قارة أصيل',
      assetPath: 'assets/audio/20_azan_india_delhi.mp3',
      audioUrl: null,
      supportsAzan: true,
      supportsIqamah: false,
    ),
    // الإقامة بصوت الشيخ مشاري راشد العفاسي (ملف مضمَّن في التطبيق)
    GlobalAudioOption(
      id: 'iqamah_mishary',
      title: 'إقامة الصلاة — الشيخ مشاري راشد العفاسي',
      region: 'الكويت · إقامة كاملة',
      styleTag: 'إقامة · مشاري راشد',
      assetPath: 'assets/audio/iqamah_mishary.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_mishary_phrase',
      title: 'قد قامت الصلاة، قد قامت الصلاة — الشيخ مشاري راشد',
      region: 'الكويت · جملة قصيرة',
      styleTag: 'إقامة · جملة مشاري راشد',
      assetPath: 'assets/audio/iqamah_mishary_phrase.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
  ];

  /// مكتبة مؤذنين بأسمائهم (archive.org: Quran Cube Adhan Clock).
  static const List<GlobalAudioOption> _namedLibrary = [
    GlobalAudioOption(
      id: 'azan_named_01',
      title: 'أذان الحرم المكي — الشيخ علي بن أحمد ملا',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حرم مكي',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%201%20-%20Makkah%20-%20Sheikh%20Ali%20Mulla%20-%20High%20Q.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_02',
      title: 'أذان الشيخ مشاري راشد العفاسي',
      region: 'الكويت',
      styleTag: 'أذان · عفاسي',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%203%20-%20Mishary%20Al%20Afasy.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_03',
      title: 'أذان الفجر — الشيخ مشاري راشد العفاسي',
      region: 'الكويت',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Fajr%201%20-%20Mishary%20.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_04',
      title: 'أذان المسجد النبوي — المدينة المنورة',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'أذان · مدني',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%2010%20-%20Madina%20.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_05',
      title: 'أذان الفجر — الحرم المكي',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Fajr%203%20-%20Makkah%20QC.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_06',
      title: 'أذان الشيخ أحمد خوجه',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%2014%20-%20Ahmad%20Khoja.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_07',
      title: 'أذان الشيخ حسين شحات',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%2013%20-%20Hussain%20shahat.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_08',
      title: 'أذان الشيخ محمد الغزالي',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%206%20-%20Mohammed%20Ghazali%20.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_09',
      title: 'أذان الشيخ ميفلان كورتيشي',
      region: 'ألبانيا · البلقان',
      styleTag: 'أذان · بلقاني',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%208%20-%20Mevlan%20Kurtishi.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_10',
      title: 'أذان الشيخ فيصل لطيف',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%209%20-%20Faisal%20Latif.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_11',
      title: 'أذان الشيخ جنيد تشابتي',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%204%20-%20Junaid%20Chapti.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_12',
      title: 'أذان الشيخ العوسي',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%207%20-%20Al%20Ossi%20.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_13',
      title: 'أذان الشيخ آدم',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/adhanclock-qurancube/Adhan%20Clock%20-%20Quran%20Cube%20-%20Final/Adhan%205%20-%20Adam%20G%20.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_14',
      title: 'أذان الشيخ محمد ناصر الدين الألباني',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Al-Albani.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_15',
      title: 'أذان الشيخ عبد الباسط عبد الصمد',
      region: 'مصر',
      styleTag: 'أذان · قارئ',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-abdelBaset.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_16',
      title: 'أذان الشيخ حسين رجب',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/adzan-hussain_rajab.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_17',
      title: 'أذان يوسف إسلام',
      region: 'بريطانيا',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-YusufIslam.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_18',
      title: 'أذان الشيخ محمد طه الجنيد',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-M.TahaBajunaid.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_19',
      title: 'أذان د. محمد لقمان الحافظ — مقام نهاوند',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مقام نهاوند',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AdzanTarannumNahawandDrMuhammadLukmanAl-hafizBinIbrahim.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_20',
      title: 'أذان الأستاذ فهمي — نهاوند كردي',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مقام نهاوند',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AzanUstazFahmiMaqamNahawandKurdi.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_21',
      title: 'أذان الأستاذ شمس الدين أفندي — مقام بياتي',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مقام بياتي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AdzanBayyatiUstSyamsulEffendi.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_22',
      title: 'أذان الفجر — الأستاذ أبو حازم محسن',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-SubuhUstadzAbuHazimMuhsin.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_23',
      title: 'أذان الشيخ عبد المجيد',
      region: 'أذان بصوت مؤذن',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/TheBestAzanSyaikhAbdulMajid.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_24',
      title: 'أذان الشيخ مشاري العفاسي (تسجيل 2)',
      region: 'الكويت',
      styleTag: 'أذان · عفاسي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/TheMostSweetestAzanByAlMisharyAlAfasy.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_25',
      title: 'أذان الشيخ مشاري العفاسي (تسجيل 3)',
      region: 'الكويت',
      styleTag: 'أذان · عفاسي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AVeryBeautifulAdzanByMisharyAlAfasy.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_26',
      title: 'أذان جامع الشيخ زايد الكبير',
      region: 'الإمارات · أبوظبي',
      styleTag: 'أذان · مؤذن',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/MostBeautifulAdzan-SheikhZayedGrandMosque.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_27',
      title: 'أذان الفجر — الحرم المكي (تسجيل 2)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/SubhanallahBeautifulAzanFajrMakkah.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_28',
      title: 'أذان المسجد الحرام (تسجيل 2)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حرم مكي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Al-Haram.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_29',
      title: 'أذان المسجد النبوي (تسجيل 2)',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'أذان · مدني',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AdzanMadina.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_30',
      title: 'أذان المسجد الأقصى (تسجيل 2)',
      region: 'فلسطين · القدس',
      styleTag: 'أذان · مقدسي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-AlAqsha.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_31',
      title: 'أذان المسجد الأقصى (تسجيل 3)',
      region: 'فلسطين · القدس',
      styleTag: 'أذان · مقدسي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzanalaqsa.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_32',
      title: 'الأذان المصري (تسجيل 2)',
      region: 'مصر',
      styleTag: 'أذان · مصري',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AdzanMesir.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_33',
      title: 'الأذان المصري (تسجيل 3)',
      region: 'مصر',
      styleTag: 'أذان · مصري',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/AzanFromEgypt.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_34',
      title: 'أذان الفجر المصري',
      region: 'مصر',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/adzan_subuh-mesir.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_35',
      title: 'أذان الفجر اليمني',
      region: 'اليمن',
      styleTag: 'أذان · فجر',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Yaman-Subuh.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_36',
      title: 'الأذان الشامي — سوريا',
      region: 'سوريا',
      styleTag: 'أذان · شامي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/adzan-syria.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_37',
      title: 'الأذان التركي (تسجيل 2)',
      region: 'تركيا',
      styleTag: 'أذان · عثماني',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Turkey.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_38',
      title: 'أذان البوسنة (تسجيل 2)',
      region: 'البوسنة',
      styleTag: 'أذان · بلقاني',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Bosnia.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_39',
      title: 'أذان الإمارات (تسجيل 2)',
      region: 'الإمارات',
      styleTag: 'أذان · خليجي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/Adzan-Uea.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_40',
      title: 'أذان مؤذن فلبيني',
      region: 'الفلبين',
      styleTag: 'أذان · آسيوي',
      assetPath: '',
      audioUrl: 'https://archive.org/download/AdzanAroundTheWorld/FilipinoMuslim-theBestAzanInTheWorld.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_41',
      title: 'أذان — الشيخ محمد رفعت',
      region: 'مصر',
      styleTag: 'أذان القاهرة · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Athan_Mawsoa_mp3/026.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_42',
      title: 'أذان — الشيخ سيد النقشبندي',
      region: 'مصر',
      styleTag: 'أذان · ابتهال مصري',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/SukunSufiMusic/%D8%A7%D9%84%D8%A2%D8%B0%D8%A7%D9%86%20%D8%A8%D8%B5%D9%88%D8%AA%20%D8%A7%D9%84%D8%B4%D9%8A%D8%AE%20%D8%B3%D9%8A%D8%AF%20%D8%A7%D9%84%D9%86%D9%82%D8%B4%D8%A8%D9%86%D8%AF%D9%8A.ogg',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_43',
      title: 'أذان — الشيخ طه الفشني',
      region: 'مصر',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Taha_Al-Fashni_Up.ReDa.MoHamMeD/%D8%A3%D8%B0%D8%A7%D9%86%20%D8%A7%D9%84%D8%B4%D9%8A%D8%AE%20%D8%B7%D9%87%20%D8%A7%D9%84%D9%81%D8%B4%D9%86%D9%8A.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_44',
      title: 'أذان — الشيخ مصطفى إسماعيل',
      region: 'مصر',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Athan_Mawsoa_mp3/148.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_45',
      title: 'أذان — الشيخ عبد الفتاح الشعشاعي',
      region: 'مصر',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/SukunSufiMusic/%D8%A7%D9%84%D8%A2%D8%B0%D8%A7%D9%86%20%D8%A8%D8%B5%D9%88%D8%AA%20%D8%A7%D9%84%D8%B4%D9%8A%D8%AE%20%D8%B9%D8%A8%D8%AF%20%D8%A7%D9%84%D9%81%D8%AA%D8%A7%D8%AD%20%D8%A7%D9%84%D8%B4%D8%B9%D8%B4%D8%A7%D8%B9%D9%8A.ogg',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_46',
      title: 'أذان — الشيخ محمود خليل الحصري',
      region: 'مصر',
      styleTag: 'أذان القاهرة · حصري',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Athan_Mawsoa_mp3/028.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_47',
      title: 'أذان — الشيخ محمد صديق المنشاوي',
      region: 'مصر',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Menshawy-1/005.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_48',
      title: 'أذان — الشيخ كامل يوسف البهتيمي',
      region: 'مصر',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/SukunSufiMusic/%D8%A7%D9%84%D8%A2%D8%B0%D8%A7%D9%86%20%D8%A8%D8%B5%D9%88%D8%AA%20%D8%A7%D9%84%D8%B4%D9%8A%D8%AE%20%D9%83%D8%A7%D9%85%D9%84%20%D9%8A%D9%88%D8%B3%D9%81%20%D8%A7%D9%84%D8%A8%D9%87%D8%AA%D9%8A%D9%85%D9%8A.ogg',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_49',
      title: 'أذان — الشيخ أبو العينين شعيشع',
      region: 'مصر',
      styleTag: 'أذان القاهرة · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/Athan_Mawsoa_mp3/023.mp3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_named_50',
      title: 'أذان الفجر — الشيخ محمد عمران',
      region: 'مصر',
      styleTag: 'أذان الفجر · مدرسة مصرية',
      assetPath: '',
      audioUrl:
          'https://archive.org/download/moharram1965_gmail_032/124%20-%20%D8%A7%D9%84%D8%B4%D9%8A%D8%AE%20%D9%85%D8%AD%D9%85%D8%AF%20%D8%B9%D9%85%D8%B1%D8%A7%D9%86---%20%D8%A7%D8%B0%D8%A7%D9%86%20%D8%A7%D9%84%D9%81%D8%AC%D8%B1%20--%20%D8%A7%D8%AD%D9%85%D8%AF%20%D8%B9%D8%A8%D8%AF%D9%87%20%D9%88%D9%85%D8%AF%D8%A7%D8%B1%D8%B3%20%D8%A7%D9%84%D8%AA%D9%84%D8%A7%D9%88%D8%A9.ogg',
      supportsAzan: true,
      supportsIqamah: false,
    ),
  ];

  /// أسماء أطلقها المستخدم على أذانات المكتبة (المعرّف ← الاسم).
  static Map<String, String> _libraryNames = <String, String>{};
  static const String _libraryNamesKey = 'sakina_azan_lib_names_v1';

  static bool isLibraryAudio(String id) => id.startsWith('azan_lib_');

  /// يحفظ اسم مؤذن لأذان من المكتبة؛ الاسم الفارغ يعيد الاسم الرقمي.
  Future<void> setLibraryName(String id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) {
      _libraryNames.remove(id);
    } else {
      _libraryNames[id] = clean;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_libraryNamesKey, jsonEncode(_libraryNames));
    libraryVersion.value++;
  }

  // خيارات الصوت المتاحة بروابط مباشرة فقط.
  // لا يتم جلب أي مكتبة خارجية أو الاتصال بموقع Islamweb.
  static final ValueNotifier<int> libraryVersion = ValueNotifier<int>(0);

  /// يحافظ على توافق الشاشات القديمة؛ لا توجد مكتبة تُحدّث من الإنترنت.
  static Future<void> loadAzanLibrary({bool forceRefresh = false}) async {}

  static const String iqamahPhraseId = 'iqamah_phrase';
  static const String iqamahMisharyId = 'iqamah_mishary';
  static const String iqamahPhrase = 'قد قامت الصلاة، قد قامت الصلاة';
  static const String _customAzansKey = 'sakina_custom_azans_v1';

  /// أذانات وإقامات أضافها المستخدم من ملفات صوتية في جهازه.
  static List<GlobalAudioOption> _customAudios = <GlobalAudioOption>[];
  static bool _customLoaded = false;

  static bool _isCustom(GlobalAudioOption a) =>
      a.id.startsWith('azan_custom_') || a.id.startsWith('iqamah_custom_');

  /// الأذانات التي لها روابط مباشرة، وجملة الإقامة، وما أضافه المستخدم.
  static List<GlobalAudioOption> get globalAudios =>
      [..._builtInAudios, ..._namedLibrary, ..._customAudios]
          .where((a) =>
              a.id == iqamahPhraseId ||
              a.id == iqamahMisharyId ||
              a.id == 'iqamah_mishary_phrase' ||
              (a.audioUrl != null && a.audioUrl!.trim().isNotEmpty))
          .toList();

  static List<GlobalAudioOption> get customAudios =>
      List<GlobalAudioOption>.unmodifiable(_customAudios);

  Future<void> loadCustomAudios() async {
    if (_customLoaded) return;
    _customLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final namesRaw = prefs.getString(_libraryNamesKey);
      if (namesRaw != null && namesRaw.isNotEmpty) {
        _libraryNames = (jsonDecode(namesRaw) as Map)
            .map((k, v) => MapEntry(k.toString(), v.toString()));
      }
      final raw = prefs.getString(_customAzansKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .toList();
      _customAudios = [
        for (final m in list)
          if ((m['id'] as String?) != null && (m['url'] as String?) != null)
            GlobalAudioOption(
              id: m['id'] as String,
              title: (m['title'] as String?) ??
                  ((m['id'] as String).startsWith('iqamah_') ? 'إقامة مخصصة' : 'أذان مخصص'),
              region: (m['id'] as String).startsWith('iqamah_')
                  ? 'إقامة أضفتها أنت'
                  : 'أذان أضفته أنت',
              styleTag: (m['id'] as String).startsWith('iqamah_')
                  ? 'إقامة · مخصصة'
                  : 'أذان · مخصص',
              assetPath: '',
              audioUrl: m['url'] as String,
              supportsAzan: !(m['id'] as String).startsWith('iqamah_'),
              supportsIqamah: (m['id'] as String).startsWith('iqamah_'),
            ),
      ];
    } catch (e) {
      debugPrint('loadCustomAudios failed: $e');
    }
  }

  Future<void> _saveCustomAudios() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customAzansKey,
      jsonEncode([
        for (final a in _customAudios)
          {'id': a.id, 'title': a.title, 'url': a.audioUrl},
      ]),
    );
    libraryVersion.value++;
  }

  /// ينسخ ملفاً صوتياً اختاره المستخدم إلى مجلد التطبيق ويضيفه أذاناً.
  Future<String?> addCustomAzanFromFile(String title, String sourcePath,
      {bool iqamah = false}) async {
    await loadCustomAudios();
    try {
      final src = File(sourcePath);
      if (!await src.exists() || await src.length() < 1024) {
        return 'الملف غير موجود أو صغير جداً.';
      }
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/sakina_custom_azan');
      if (!await folder.exists()) await folder.create(recursive: true);
      final id =
          '${iqamah ? 'iqamah' : 'azan'}_custom_${DateTime.now().millisecondsSinceEpoch}';
      final dot = sourcePath.lastIndexOf('.');
      final ext = (dot > sourcePath.lastIndexOf('/') && dot >= 0)
          ? sourcePath.substring(dot).toLowerCase()
          : '.mp3';
      final dest = File('${folder.path}/$id${ext.length <= 5 ? ext : '.mp3'}');
      await src.copy(dest.path);
      final name = title.trim().isEmpty
          ? (iqamah ? 'إقامة مخصصة' : 'أذان مخصص')
          : title.trim();
      _customAudios = [
        ..._customAudios,
        GlobalAudioOption(
          id: id,
          title: name,
          region: 'ملف من جهازك',
          styleTag: iqamah ? 'إقامة · مخصصة' : 'أذان · مخصص',
          assetPath: '',
          audioUrl: 'file://${dest.path}',
          supportsAzan: !iqamah,
          supportsIqamah: iqamah,
        ),
      ];
      await _saveCustomAudios();
      return null;
    } catch (e) {
      return 'تعذّر إضافة الملف: $e';
    }
  }

  Future<void> removeCustomAzan(String id) async {
    await loadCustomAudios();
    final target = _customAudios.where((a) => a.id == id).toList();
    if (target.isEmpty) return;
    _customAudios = _customAudios.where((a) => a.id != id).toList();
    final url = target.first.audioUrl ?? '';
    if (url.startsWith('file://')) {
      try {
        final f = File(url.substring(7));
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    // لا يبقى أي إعداد يشير إلى أذان محذوف.
    await saveConfig(_sanitizeConfig(configNotifier.value));
    await _saveCustomAudios();
  }

  /// يعيد أي معرّف صوت غير موجود (قديم أو محذوف) إلى القيمة الافتراضية.
  static AzanGlobalConfig _sanitizeConfig(AzanGlobalConfig cfg) {
    final ids = globalAudios.map((a) => a.id).toSet();
    final azanIds = globalAudios
        .where((a) => a.supportsAzan)
        .map((a) => a.id)
        .toSet();
    final iqamahIds = globalAudios
        .where((a) => a.supportsIqamah)
        .map((a) => a.id)
        .toSet();
    String azan(String id, String fallback) =>
        azanIds.contains(id) ? id : fallback;
    final defAzan = azan(cfg.defaultAzanId, _defaultAzanId);
    final rules = <String, PrayerCustomRule>{};
    cfg.prayerRules.forEach((k, r) {
      rules[k] = r.copyWith(
        clearAzanAudio: r.azanAudioId != null && !azanIds.contains(r.azanAudioId),
        clearIqamahAudio:
            r.iqamahAudioId != null && !iqamahIds.contains(r.iqamahAudioId),
      );
    });
    return cfg.copyWith(
      defaultAzanId: defAzan,
      fajrAzanId: azan(cfg.fajrAzanId, defAzan),
      defaultIqamahId: iqamahIds.contains(cfg.defaultIqamahId)
          ? cfg.defaultIqamahId
          : iqamahMisharyId,
      favoriteIds: cfg.favoriteIds.where(ids.contains).toList(),
      prayerRules: rules,
    );
  }

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  Timer? _tickTimer;
  Timer? _countdownNotifTimer;
  Map<String, DateTime> _latestPrayerTimes = const <String, DateTime>{};
  double? _latitude;
  double? _longitude;

  static const String _autostartConfirmedKey =
      'sakina_autostart_confirmed_v1';
  static const List<String> _autostartBrands = [
    'xiaomi',
    'redmi',
    'poco',
    'huawei',
    'honor',
    'oppo',
    'realme',
    'oneplus',
    'vivo',
    'iqoo',
    'tecno',
    'infinix',
    'itel',
  ];

  /// عدد الأيام المجدولة مسبقاً. iOS يسمح بـ 64 إشعاراً معلقاً فقط
  /// (5 أيام × 10 أحداث = 50)، وأندرويد لا يحدّ بذلك.
  int get _scheduleHorizonDays => Platform.isIOS ? 5 : 7;

  /// مواقيت الأيام التالية. تُحسب بـ adhan لكل يوم بالإحداثيات المحفوظة
  /// (المواقيت تتغير نحو دقيقة يومياً، فلا يصح إضافة 24 ساعة)،
  /// ويُستعمل التقريب القديم فقط إن لم تتوفر الإحداثيات.
  List<Map<String, DateTime>> _upcomingDaysPrayerTimes(
    Map<String, DateTime> today,
  ) {
    final days = <Map<String, DateTime>>[];
    final lat = _latitude;
    final lng = _longitude;
    final base = DateTime.now();

    for (var d = 1; d < _scheduleHorizonDays; d++) {
      Map<String, DateTime>? computed;
      if (lat != null && lng != null) {
        try {
          final date = DateTime(base.year, base.month, base.day)
              .add(Duration(days: d));
          final params = adhan.CalculationMethod.egyptian.getParameters()
            ..madhab = adhan.Madhab.shafi;
          final t = adhan.PrayerTimes(
            adhan.Coordinates(lat, lng),
            adhan.DateComponents(date.year, date.month, date.day),
            params,
          );
          computed = {
            'fajr': t.fajr,
            'dhuhr': t.dhuhr,
            'asr': t.asr,
            'maghrib': t.maghrib,
            'isha': t.isha,
          };
        } catch (e) {
          debugPrint('Prayer time calculation failed: $e');
        }
      }
      computed ??= {
        for (final e in today.entries) e.key: e.value.add(Duration(days: d)),
      };
      days.add(computed);
    }
    return days;
  }

  String? _lastTrackedDay;
  bool _initialized = false;

  /// [externalPlayback] = true يعني أن الصوت يشغّله النظام (خدمة أندرويد)،
  /// فلا يجوز للشاشة تشغيله مرة ثانية.
  void Function(
    String prayerKey,
    RecitationKind kind, {
    bool externalPlayback,
  })? onTriggerFullScreen;

  // أحداث لها صوت أصلي مجدول في أندرويد: prayer|kind|yyyymmdd
  final Set<String> _nativeAudioKeys = <String>{};

  String _nativeKey(String prayerKey, RecitationKind kind, DateTime t) =>
      '$prayerKey|${kind.name}|${t.year}${t.month.toString().padLeft(2, '0')}'
      '${t.day.toString().padLeft(2, '0')}';

  /// هل سيشغّل أندرويد صوت هذا الحدث بنفسه (لتجنب التشغيل المزدوج)؟
  bool nativeAudioHandles(String prayerKey, RecitationKind kind) =>
      Platform.isAndroid &&
      _nativeAudioKeys.contains(_nativeKey(prayerKey, kind, DateTime.now()));

  Future<dynamic> _onNativeCall(MethodCall call) async {
    if (call.method == 'onAzanLaunch') {
      _dispatchNativeLaunch(call.arguments as String?);
    }
  }

  void _dispatchNativeLaunch(String? raw) {
    if (raw == null || !raw.contains('|')) return;
    final parts = raw.split('|');
    if (parts.length != 2) return;
    final kind = parts[1] == RecitationKind.iqamah.name
        ? RecitationKind.iqamah
        : RecitationKind.azan;
    onTriggerFullScreen?.call(parts[0], kind, externalPlayback: true);
  }

  /// يُستدعى عند فتح الشاشة الرئيسية: إن فُتح التطبيق من إشعار الأذان
  /// (وهو مغلق أو الشاشة مقفلة) تُعرض شاشة الأذان فوراً.
  Future<void> checkLaunchFromNative() async {
    if (!Platform.isAndroid) return;
    try {
      final raw =
          await _nativeAdhanChannel.invokeMethod<String>('consumeLaunchAzan');
      _dispatchNativeLaunch(raw);
    } catch (e) {
      debugPrint('consumeLaunchAzan failed: $e');
    }
  }

  final ValueNotifier<AzanGlobalConfig> configNotifier =
      ValueNotifier<AzanGlobalConfig>(AzanGlobalConfig.initial());
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> activeAudioIdNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<String?> lastErrorNotifier = ValueNotifier<String?>(null);


  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    final matchingLocation = tz.timeZoneDatabase.locations.values.firstWhere(
      (loc) => loc.currentTimeZone.offset == offset.inMilliseconds,
      orElse: () => tz.UTC,
    );
    tz.setLocalLocation(matchingLocation);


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
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    await requestPermissionsIfNeeded(openExactAlarmSettingsIfDenied: false);
    await _ensureCurrentDayState();
    _initialized = true;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || !payload.contains('|')) return;
    final parts = payload.split('|');
    if (parts.length != 2) return;
    if (parts[0] == 'reminder' || parts[0] == 'adhkar') return;
    final prayerKey = parts[0];
    final kind = parts[1] == RecitationKind.iqamah.name
        ? RecitationKind.iqamah
        : RecitationKind.azan;
    onTriggerFullScreen?.call(prayerKey, kind);
  }

  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    try {
      final granted = await androidPlugin.canScheduleExactNotifications();
      return granted ?? true;
    } catch (_) {
      return true;
    }
  }

    Future<void> requestPermissionsIfNeeded({
    bool openExactAlarmSettingsIfDenied = false,
  }) async {
    if (Platform.isAndroid) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();

      if (openExactAlarmSettingsIfDenied) {
        try {
          await _nativeAdhanChannel
              .invokeMethod<void>('openExactAlarmSettings');
        } catch (_) {}
      }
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


  Future<void> onAppResumed() async {
    if (!_initialized) return;
    await _ensureCurrentDayState();
    if (_latestPrayerTimes.isNotEmpty) {
      await _scheduleBackgroundEvents(_latestPrayerTimes);
      startPersistentCountdownNotification(_latestPrayerTimes);
      await _checkAndTriggerDueEvents(_latestPrayerTimes);
    }
  }

  Future<AzanGlobalConfig> loadConfig() async {
    await loadCustomAudios();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) {
      return AzanGlobalConfig.initial();
    }
    try {
      return _sanitizeConfig(AzanGlobalConfig.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      ));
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

  Future<void> setCountdownTimerVisible(bool visible) async {
    final next = configNotifier.value.copyWith(showCountdownTimer: visible);
    await saveConfig(next);
    if (visible && _latestPrayerTimes.isNotEmpty) {
      startPersistentCountdownNotification(_latestPrayerTimes);
      await _scheduleBackgroundEvents(_latestPrayerTimes);
    } else {
      await cancelCountdownNotification();
    }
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

  Future<List<String>> _getAvailableBundledAudioAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return manifest
          .listAssets()
          .where((key) =>
              key.startsWith('assets/audio/') &&
              (key.endsWith('.mp3') ||
                  key.endsWith('.wav') ||
                  key.endsWith('.m4a') ||
                  key.endsWith('.ogg')))
          .toList()
        ..sort();
    } catch (_) {
      return const <String>[];
    }
  }

  Future<File?> _resolveOrDownloadAudioFile(GlobalAudioOption option) async {
    final url = option.audioUrl?.trim();
    if (url == null || url.isEmpty) return null;

    // ملف أضافه المستخدم من جهازه: لا تحميل.
    if (url.startsWith('file://')) {
      final local = File(url.substring(7));
      if (await local.exists() && await local.length() > 1024) return local;
      return null;
    }

    final dir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${dir.path}/sakina_audio_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final file = File('${cacheDir.path}/${option.id}.mp3');
    if (await file.exists() && await file.length() > 1024) {
      return file;
    }

    final tempFile = File('${file.path}.tmp');
    await _dio.download(url, tempFile.path);
    if (await tempFile.exists() && await tempFile.length() > 1024) {
      if (await file.exists()) await file.delete();
      return tempFile.rename(file.path);
    }
    return null;
  }

  Future<String?> _prepareNativeAudioFile(
    GlobalAudioOption option,
  ) async {
    try {
      final availableAssets = await _getAvailableBundledAudioAssets();

      final directory = await getApplicationDocumentsDirectory();
      final audioDirectory = Directory(
        '${directory.path}/sakina_native_audio',
      );

      if (!await audioDirectory.exists()) {
        await audioDirectory.create(recursive: true);
      }

      final safeId = option.id.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );

      if (availableAssets.contains(option.assetPath)) {
        final byteData = await rootBundle.load(option.assetPath);

        final file = File(
          '${audioDirectory.path}/$safeId.mp3',
        );

        await file.writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );

        return file.path;
      }

      final downloadedFile = await _resolveOrDownloadAudioFile(option);

      if (downloadedFile == null ||
          !await downloadedFile.exists() ||
          await downloadedFile.length() <= 1024) {
        return null;
      }

      final nativeFile = File(
        '${audioDirectory.path}/$safeId.mp3',
      );

      await downloadedFile.copy(nativeFile.path);

      return nativeFile.path;
    } catch (e) {
      debugPrint('Native audio preparation failed: $e');
      return null;
    }
  }

  /// الإقامة جملة منطوقة: «قد قامت الصلاة، قد قامت الصلاة».
  Future<bool> _speakIqamah(double volume) async {
    try {
      if (!_ttsReady) {
        _ttsReady = true;
        _tts.setCompletionHandler(() {
          isPlayingNotifier.value = false;
          activeAudioIdNotifier.value = null;
        });
        _tts.setCancelHandler(() {
          isPlayingNotifier.value = false;
          activeAudioIdNotifier.value = null;
        });
        _tts.setErrorHandler((_) {
          isPlayingNotifier.value = false;
          activeAudioIdNotifier.value = null;
        });
      }
      await _tts.setLanguage('ar');
      await _tts.setVolume(volume);
      await _tts.setSpeechRate(0.4);
      isPlayingNotifier.value = true;
      final r = await _tts.speak(iqamahPhrase);
      if (r == 1) return true;
      isPlayingNotifier.value = false;
      activeAudioIdNotifier.value = null;
      lastErrorNotifier.value =
          'تعذّر نطق الإقامة؛ تأكد من تثبيت محرك نطق عربي في الجهاز.';
      return false;
    } catch (e) {
      isPlayingNotifier.value = false;
      activeAudioIdNotifier.value = null;
      lastErrorNotifier.value = 'تعذّر نطق الإقامة: $e';
      return false;
    }
  }

  Future<bool> playAudioOption(GlobalAudioOption option) async {
    await init();
    lastErrorNotifier.value = null;
    final cfg = configNotifier.value;
    final targetVolume = cfg.volume;

    try {
      activeAudioIdNotifier.value = option.id;
      await _player.stop();
      if (option.id == iqamahPhraseId) {
        return await _speakIqamah(targetVolume);
      }
      await _player.setVolume(targetVolume);

      final availableAssets = await _getAvailableBundledAudioAssets();
      if (availableAssets.contains(option.assetPath)) {
        await _player.setAsset(option.assetPath);
        await _player.seek(Duration.zero);
        unawaited(_player.play());
        return true;
      }

      final cachedFile = await _resolveOrDownloadAudioFile(option);
      if (cachedFile != null) {
        await _player.setFilePath(cachedFile.path);
        await _player.seek(Duration.zero);
        unawaited(_player.play());
        return true;
      }

      if (option.audioUrl != null && option.audioUrl!.trim().isNotEmpty) {
        await _player.setUrl(option.audioUrl!.trim());
        await _player.seek(Duration.zero);
        unawaited(_player.play());
        return true;
      }

      activeAudioIdNotifier.value = null;
      await SystemSound.play(SystemSoundType.alert);
      lastErrorNotifier.value =
          'لم يُضف رابط صوتي بعد لـ (${option.title}).';
      return false;
    } catch (e) {
      activeAudioIdNotifier.value = null;
      lastErrorNotifier.value = 'تعذّر تشغيل (${option.title}): $e';
      return false;
    }
  }
  int _buildScheduleId(
    String prayerKey,
    RecitationKind kind,
    DateTime targetTime,
  ) {
    final dayStamp =
        '${targetTime.year}${targetTime.month.toString().padLeft(2, '0')}${targetTime.day.toString().padLeft(2, '0')}';
    return '${prayerKey}_${kind.name}_$dayStamp'.hashCode & 0x7fffffff;
  }

  Future<void> syncWithExistingPrayerTimes(
    Map<String, DateTime> todayPrayerTimes, {
    double? latitude,
    double? longitude,
  }) async {
    await init();
    _latestPrayerTimes = Map<String, DateTime>.from(todayPrayerTimes);
    if (latitude != null && longitude != null) {
      _latitude = latitude;
      _longitude = longitude;
    }

    await _ensureCurrentDayState();

    // المؤقت أولاً: يضمن أذان التطبيق المفتوح حتى لو تعثّرت الجدولة بعده.
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _checkAndTriggerDueEvents(todayPrayerTimes);
    });

    startPersistentCountdownNotification(todayPrayerTimes);
    unawaited(_log('sync', 'بدأت المزامنة: ${todayPrayerTimes.length} مواقيت'));

    await _scheduleBackgroundEvents(todayPrayerTimes);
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

  static const Map<String, String> _prayerNamesEn = {
    'fajr': 'Fajr',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };

  /// اسم الصلاة حسب لغة التطبيق (للإشعارات).
  static String prayerName(String key) => AppLang.isEn
      ? (_prayerNamesEn[key] ?? key)
      : (prayerArabicNames[key] ?? key);

  /// يعيد جدولة التنبيهات بعد تغيير اللغة لتتغير نصوصها.
  Future<void> refreshForLanguage() async {
    try {
      if (_latestPrayerTimes.isNotEmpty) {
        await _scheduleBackgroundEvents(_latestPrayerTimes);
      }
      await rescheduleReminders();
    } catch (e) {
      debugPrint('refreshForLanguage failed: $e');
    }
  }

  Future<void> playEvent(
    String prayerKey,
    RecitationKind kind, {
    bool fromBackground = false,
    bool forceDart = false,
  }) async {
    await init();
    final option = resolveAudioFor(prayerKey, kind);
    final prayerLabel = prayerName(prayerKey);
    final en = AppLang.isEn;
    final kindLabel = kind == RecitationKind.azan
        ? (en ? 'adhan' : 'أذان')
        : (en ? 'iqamah' : 'إقامة');
    final payload = '$prayerKey|${kind.name}';
    final notifTitle = kind == RecitationKind.iqamah
        ? (en ? 'The prayer has begun, the prayer has begun' : iqamahPhrase)
        : (en
            ? 'It is time for $prayerLabel $kindLabel'
            : 'حان الآن وقت $kindLabel $prayerLabel');
    final notifBody = kind == RecitationKind.iqamah
        ? (en ? 'Iqamah for $prayerLabel prayer' : 'إقامة صلاة $prayerLabel')
        : '${option.title} · ${option.region}';

    final nativeHandles = !forceDart && nativeAudioHandles(prayerKey, kind);

    // عند وجود خدمة أندرويد فهي تعرض الإشعار (بصوت الجهاز) وتشغّل الأذان،
    // فلا نضيف إشعاراً ثانياً يتداخل معها.
    if (fromBackground && !nativeHandles) {
      await _showNotification(
        idKey: '${prayerKey}_${kind.name}',
        title: notifTitle,
        body: notifBody,
        payload: payload,
      );
    }

    final triggeredAt = DateTime.now();
    unawaited(_log(
      'play_event',
      '$prayerKey ${kind.name} | الصوت الأصلي=${nativeHandles ? 'نعم' : 'لا'}'
          ' | ${option.id}',
    ));
    onTriggerFullScreen?.call(
      prayerKey,
      kind,
      externalPlayback: nativeHandles,
    );

    // الصوت يشغّله النظام عبر خدمة أندرويد: لا نشغّله هنا لتفادي الصدى.
    // لكن إن لم يبدأ خلال 3 ثوانٍ (لأي سبب) نشغّله من Dart حتى لا يمر بصمت،
    // وهذا لا يعتمد على ظهور الشاشة.
    if (nativeHandles) {
      unawaited(Future<void>.delayed(const Duration(seconds: 3), () async {
        final stoppedByUser = _lastStopAt != null &&
            _lastStopAt!.isAfter(triggeredAt);
        if (stoppedByUser || isPlayingNotifier.value) return;
        final nativePlaying = await isNativeAdhanPlaying();
        if (nativePlaying) {
          unawaited(_log('fallback', 'الخدمة الأصلية تشغّل الصوت'));
          return;
        }
        final ok = await playAudioOption(option);
        unawaited(_log(
          'fallback',
          'الخدمة الأصلية لم تبدأ؛ تشغيل Dart = ${ok ? 'نجح' : 'فشل'}'
              '${lastErrorNotifier.value == null ? '' : ' (${lastErrorNotifier.value})'}',
        ));
      }));
      return;
    }

    // الخدمة الأصلية تشغّل الأذان فعلاً (مثلاً لم تُسجَّل مفاتيحها بعد): لا نكرره.
    if (Platform.isAndroid && !forceDart && await isNativeAdhanPlaying()) {
      unawaited(_log('skip_dart', 'الخدمة الأصلية تشغّل الصوت'));
      return;
    }

    final played = await playAudioOption(option);
    unawaited(_log(
      'play_result',
      played
          ? 'نجح التشغيل من Dart'
          : 'فشل: ${lastErrorNotifier.value ?? 'لا يوجد ملف أو رابط صوت'}',
    ));
    if (!played) {
      await _showNotification(
        idKey: '${prayerKey}_${kind.name}_fallback',
        title: notifTitle,
        body: notifBody,
        payload: payload,
      );
    }
  }

  Future<bool> previewAudio(String audioId) async {
    final option = globalAudios.firstWhere(
      (a) => a.id == audioId,
      orElse: () => globalAudios.first,
    );
    return playAudioOption(option);
  }

  String _audioSourceLabel(GlobalAudioOption o, Iterable<String> assets) {
    if (o.id == iqamahPhraseId) return 'نطق صوتي';
    if (assets.contains(o.assetPath)) return 'ملف';
    if (o.audioUrl != null && o.audioUrl!.trim().isNotEmpty) return 'رابط';
    return '✗ بلا مصدر صوت';
  }

  /// يصف المؤذن الذي سيُستعمل فعلاً لكل صلاة ومصدر صوته، أي ما يقرؤه الأذان
  /// الحقيقي وقت الصلاة (وقد يختلف عما تعاينه).
  Future<List<String>> describeResolvedAudios() async {
    final assets = await _getAvailableBundledAudioAssets();
    return [
      for (final key in prayerArabicNames.keys)
        '${prayerArabicNames[key]}: أذان «'
            '${resolveAudioFor(key, RecitationKind.azan).title}» '
            '[${_audioSourceLabel(resolveAudioFor(key, RecitationKind.azan), assets)}]'
            ' | إقامة «${resolveAudioFor(key, RecitationKind.iqamah).title}» '
            '[${_audioSourceLabel(resolveAudioFor(key, RecitationKind.iqamah), assets)}]',
    ];
  }

  /// يحاكي دخول وقت الصلاة الآن عبر مسار الأذان الحقيقي (اختيار المؤذن حسب
  /// إعدادات الصلاة ثم الشاشة والصوت من Dart)، لعزل أي خلل في التوقيت.
  Future<String> simulatePrayerNow() async {
    await init();
    final next = _findNextPrayer(_latestPrayerTimes)?.key ?? 'fajr';
    final option = resolveAudioFor(next, RecitationKind.azan);
    await playEvent(next, RecitationKind.azan, forceDart: true);
    return 'محاكاة أذان ${prayerArabicNames[next]} بصوت «${option.title}»';
  }

  /// يجدول أذاناً حقيقياً بعد [seconds] ثانية عبر نفس مسار المنبه الأصلي
  /// (AlarmManager ثم الخدمة ثم الشاشة)، لاختبار الميزة دون انتظار الصلاة.
  /// يعيد null عند النجاح أو رسالة الخطأ.
  Future<String?> scheduleTestAzan({int seconds = 15}) async {
    if (!Platform.isAndroid) return 'الاختبار متاح على أندرويد فقط';
    await init();
    final option = resolveAudioFor('dhuhr', RecitationKind.azan);
    final path = await _prepareNativeAudioFile(option);
    if (path == null) {
      return 'تعذّر تجهيز ملف الصوت (${option.title}). '
          'تأكد من الاتصال بالإنترنت ثم أعد المحاولة.';
    }
    final volume = configNotifier.value.volume;
    try {
      await _nativeAdhanChannel.invokeMethod<bool>('scheduleTestAlarm', {
        'timestamp': DateTime.now()
            .add(Duration(seconds: seconds))
            .millisecondsSinceEpoch,
        'audioPath': path,
        'volume': volume,
        'id': 777001,
        'prayer': 'dhuhr',
        'kind': RecitationKind.azan.name,
        'title': AppLang.isEn ? 'Adhan test' : 'اختبار الأذان',
      });
      return null;
    } catch (e) {
      return 'فشلت جدولة الاختبار: $e';
    }
  }

  Future<AzanPermissionStatus> azanPermissionStatus() async {
    const permissive = AzanPermissionStatus(
      notifications: true,
      battery: true,
      fullScreen: true,
      exactAlarms: true,
      overlay: true,
      needsAutostart: false,
      autostartConfirmed: true,
    );
    if (!Platform.isAndroid) return permissive;
    try {
      final d = await _nativeAdhanChannel
          .invokeMapMethod<String, dynamic>('getAdhanDiagnostics');
      if (d == null) return permissive;
      final prefs = await SharedPreferences.getInstance();
      final maker = ((d['manufacturer'] as String?) ?? '').toLowerCase();
      return AzanPermissionStatus(
        notifications: d['notificationsEnabled'] == true,
        battery: d['batteryUnrestricted'] == true,
        fullScreen: d['fullScreenAllowed'] == true,
        exactAlarms: d['canExactAlarms'] == true,
        overlay: d['overlayAllowed'] == true,
        needsAutostart: _autostartBrands.any(maker.contains),
        autostartConfirmed: prefs.getBool(_autostartConfirmedKey) ?? false,
      );
    } catch (e) {
      debugPrint('azanPermissionStatus failed: $e');
      return permissive;
    }
  }

  Future<void> setAutostartConfirmed(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autostartConfirmedKey, value);
  }

  Future<void> requestNotificationPermission() async {
    if (!Platform.isAndroid) return;
    await init();
    try {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      if (granted != true) {
        await _nativeAdhanChannel
            .invokeMethod<bool>('openAppNotificationSettings');
      }
    } catch (e) {
      debugPrint('requestNotificationPermission failed: $e');
    }
  }

  Future<void> requestOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeAdhanChannel.invokeMethod<bool>('requestOverlayPermission');
    } catch (e) {
      debugPrint('requestOverlayPermission failed: $e');
    }
  }

  Future<void> requestBatteryExemption() async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeAdhanChannel
          .invokeMethod<bool>('requestIgnoreBatteryOptimizations');
    } catch (e) {
      debugPrint('requestBatteryExemption failed: $e');
    }
  }

  Future<void> requestFullScreenPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeAdhanChannel
          .invokeMethod<bool>('requestFullScreenIntentPermission');
    } catch (e) {
      debugPrint('requestFullScreenPermission failed: $e');
    }
  }

  /// يفتح إعدادات "التشغيل التلقائي" الخاصة بالشركة (Xiaomi وHuawei وOppo
  /// وغيرها) أو إعدادات التطبيق العامة إن لم تتوفر.
  Future<void> openAutoStartSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeAdhanChannel.invokeMethod<bool>('openAutoStartSettings');
    } catch (e) {
      debugPrint('openAutoStartSettings failed: $e');
    }
  }

  Future<Map<String, String>> _readDartLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_dartLogKey);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map)
          .map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }

  /// تقرير نصي بحالة الأذان على الجهاز (للتشخيص).
  Future<String> diagnosticsReport() async {
    if (!Platform.isAndroid) return 'التشخيص متاح على أندرويد فقط';
    try {
      final d = await _nativeAdhanChannel
          .invokeMapMethod<String, dynamic>('getAdhanDiagnostics');
      if (d == null) return 'لا توجد بيانات';

      String ok(Object? v) => v == true ? '✓ مسموح' : '✗ غير مسموح';
      final next = (d['nextAlarmMs'] as num?)?.toInt() ?? 0;
      final nextText = next == 0
          ? 'لا يوجد'
          : DateTime.fromMillisecondsSinceEpoch(next)
              .toString()
              .split('.')
              .first;

      final lines = <String>[
        'الجهاز: ${d['device']} (أندرويد ${d['sdk']})',
        'المنبهات الدقيقة: ${ok(d['canExactAlarms'])}',
        'الإشعارات: ${ok(d['notificationsEnabled'])}',
        'الشاشة الكاملة فوق القفل: ${ok(d['fullScreenAllowed'])}',
        'الظهور فوق التطبيقات الأخرى: ${ok(d['overlayAllowed'])}',
        'استثناء البطارية: ${ok(d['batteryUnrestricted'])}',
        'منبهات الأذان المجدولة: ${d['scheduledCount']}',
        'أقرب منبه: $nextText',
        'ملفات الصوت الجاهزة: ${_nativeAudioKeys.length} حدث',
        'مؤقت التحقق يعمل: ${(_tickTimer?.isActive ?? false) ? 'نعم' : 'لا'}',
        'مواقيت اليوم لدى الخدمة: ${_latestPrayerTimes.isEmpty ? 'لا شيء' : _latestPrayerTimes.entries.map((e) => '${e.key} ${e.value.hour.toString().padLeft(2, '0')}:${e.value.minute.toString().padLeft(2, '0')}').join('، ')}',
        'الأذان التلقائي: ${configNotifier.value.autoAzanEnabled ? 'مفعّل' : 'مغلق'}',
        '',
        'المؤذن المستعمل لكل صلاة:',
        ...await describeResolvedAudios(),
        '',
        'سجل آخر حدث:',
      ];

      const labels = {
        'test_scheduled': 'جدولة الاختبار',
        'alarm_received': 'وصول المنبه',
        'service_started': 'بدء الخدمة',
        'play_started': 'بدء الصوت',
        'play_error': 'آخر خطأ',
        'exact_alarm': 'تنبيه المنبهات',
      };
      final log = (d['log'] as Map?)?.cast<Object?, Object?>() ?? const {};
      final dartLog = await _readDartLog();
      if (dartLog.isNotEmpty) {
        lines.add('— من التطبيق —');
        dartLog.forEach((k, v) => lines.add('$k: $v'));
        lines.add('— من النظام —');
      }
      if (log.isEmpty) {
        lines.add('لا شيء بعد. جرّب زر اختبار الأذان.');
      } else {
        labels.forEach((key, label) {
          final v = log[key];
          if (v != null) lines.add('$label: $v');
        });
      }
      return lines.join('\n');
    } catch (e) {
      return 'تعذّر قراءة التشخيص: $e';
    }
  }

  static const String _dartLogKey = 'sakina_azan_dart_log_v1';
  DateTime? _lastStopAt;

  /// سجل مختصر لما يفعله Dart وقت الأذان، يظهر في شاشة التشخيص.
  Future<void> _log(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_dartLogKey);
      final map = raw == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final now = DateTime.now().toString().split('.').first;
      map[key] = '$now  $value';
      await prefs.setString(_dartLogKey, jsonEncode(map));
    } catch (_) {}
  }

  /// هل خدمة أندرويد تشغّل الأذان فعلاً الآن؟
  Future<bool> isNativeAdhanPlaying() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _nativeAdhanChannel.invokeMethod<bool>('isAdhanPlaying') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopAudio() async {
    _lastStopAt = DateTime.now();
    try {
      await _player.stop();
      activeAudioIdNotifier.value = null;
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    if (Platform.isAndroid) {
      try {
        await _nativeAdhanChannel.invokeMethod<bool>('stopAdhan');
      } catch (_) {}
    }
  }

  MapEntry<String, DateTime>? _findNextPrayer(Map<String, DateTime> times) {
    final now = DateTime.now();
    MapEntry<String, DateTime>? upcoming;
    for (final entry in times.entries) {
      if (entry.value.isAfter(now)) {
        if (upcoming == null || entry.value.isBefore(upcoming.value)) {
          upcoming = entry;
        }
      }
    }
    return upcoming;
  }

  String _formatRemainingShort(Duration remaining) {
    final totalMinutes = remaining.inMinutes.clamp(0, 99 * 60);
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (AppLang.isEn) {
      return hours > 0 ? '${hours}h ${minutes}m' : '$minutes min';
    }
    if (hours > 0) {
      return '$hours س و $minutes د';
    }
    return '$minutes دقيقة';
  }

  static const String _countdownPayload = 'countdown';

  int _countdownIdFor(String prayerKey, DateTime target) =>
      (_buildScheduleId(prayerKey, RecitationKind.azan, target) ^ 0x2f6b9d1) &
      0x7fffffff;

  /// عدّاد تنازلي يرسمه النظام نفسه (Chronometer)، فيتحرك كل ثانية
  /// حتى لو كان التطبيق مغلقاً. ويزول تلقائياً عند موعد الصلاة (timeoutAfter).
  AndroidNotificationDetails _countdownAndroidDetails(
    DateTime target,
    Duration visibleFor,
  ) {
    return AndroidNotificationDetails(
      _countdownChannelId,
      'العد التنازلي للصلاة',
      channelDescription: 'إشعار دائم يوضح الوقت المتبقي على الصلاة القادمة',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      category: AndroidNotificationCategory.status,
      visibility: NotificationVisibility.public,
      // FLAG_ONGOING_EVENT | FLAG_NO_CLEAR: لا يُحذف بالسحب ولا بزر "مسح الكل".
      additionalFlags: Int32List.fromList(<int>[2, 32]),
      playSound: false,
      enableVibration: false,
      showWhen: true,
      when: target.millisecondsSinceEpoch,
      usesChronometer: true,
      chronometerCountDown: true,
      timeoutAfter: visibleFor.inMilliseconds > 0
          ? visibleFor.inMilliseconds
          : null,
    );
  }

  String _countdownTitle(String prayerKey) =>
      AppLang.isEn
          ? 'Time until ${prayerName(prayerKey)} prayer'
          : 'المتبقي على صلاة ${prayerName(prayerKey)}';

  String _countdownBody(DateTime target) =>
      '${AppLang.isEn ? 'Prayer time' : 'موعد الصلاة'}: '
      '${target.hour.toString().padLeft(2, '0')}:'
      '${target.minute.toString().padLeft(2, '0')}';

  Future<void> updateCountdownNotification(
    Map<String, DateTime> prayerTimes,
  ) async {
    await init();
    _latestPrayerTimes = Map<String, DateTime>.from(prayerTimes);

    final cfg = configNotifier.value;
    final nextPrayer = _findNextPrayer(_latestPrayerTimes);

    if (!cfg.showCountdownTimer || nextPrayer == null) {
      await cancelCountdownNotification();
      return;
    }

    final remaining = nextPrayer.value.difference(DateTime.now());

    await _notifications.show(
      _countdownIdFor(nextPrayer.key, nextPrayer.value),
      _countdownTitle(nextPrayer.key),
      _countdownBody(nextPrayer.value),
      NotificationDetails(
        android: _countdownAndroidDetails(nextPrayer.value, remaining),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      ),
      payload: _countdownPayload,
    );
  }

  /// يجدول إشعارات العدّاد للفترات القادمة (من كل صلاة إلى التي تليها)
  /// حتى يستمر العدّاد بعد كل صلاة دون فتح التطبيق. أندرويد فقط.
  Future<void> _scheduleCountdownSlots(
    List<Map<String, DateTime>> batches,
  ) async {
    if (!Platform.isAndroid) return;
    await _cancelPendingCountdowns();
    if (!configNotifier.value.showCountdownTimer) return;

    final now = DateTime.now();
    final upcoming = <MapEntry<String, DateTime>>[
      for (final batch in batches)
        for (final e in batch.entries)
          if (e.value.isAfter(now)) e,
    ]..sort((a, b) => a.value.compareTo(b.value));

    for (var i = 1; i < upcoming.length; i++) {
      final start = upcoming[i - 1].value;
      final next = upcoming[i];
      try {
        await _notifications.zonedSchedule(
          _countdownIdFor(next.key, next.value),
          _countdownTitle(next.key),
          _countdownBody(next.value),
          tz.TZDateTime.from(start, tz.local),
          NotificationDetails(
            android: _countdownAndroidDetails(
              next.value,
              next.value.difference(start),
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: _countdownPayload,
        );
      } catch (e) {
        debugPrint('Countdown slot scheduling failed: $e');
      }
    }
  }

  /// إشعارات متجددة: تذكير بعد كل صلاة + أذكار الصباح (تعمل والتطبيق مغلق).
  String lastReminderReport = '';
  int _nativeReminderCount = 0;

  Future<void> _scheduleReminders(List<Map<String, DateTime>> batches) async {
    if (!Platform.isAndroid) return;
    var scheduled = 0;
    var failed = 0;
    var planned = 0;
    final modeUsed = <String, int>{};
    String? firstError;
    try {
      final pending = await _notifications.pendingNotificationRequests();
      for (final p in pending) {
        final pl = p.payload ?? '';
        if (pl.startsWith('reminder|') || pl.startsWith('adhkar|')) {
          await _notifications.cancel(p.id);
        }
      }
      final plans = await ReminderService.plan(batches, DateTime.now());
      planned = plans.length;

      // الأولوية للمنبهات الأصلية (نفس آلية الأذان التي تعمل على الهاتف).
      var nativeOk = false;
      try {
        await _nativeAdhanChannel.invokeMethod<bool>(
          'scheduleReminders',
          plans
              .map((r) => {
                    'timestamp': r.time.millisecondsSinceEpoch,
                    'id': r.id,
                    'title': r.title,
                    'body': r.body,
                  })
              .toList(),
        );
        nativeOk = true;
        scheduled = plans.length;
        modeUsed['native'] = plans.length;
        _nativeReminderCount = plans.length;
      } catch (e) {
        firstError ??= 'native: $e';
        unawaited(_log('reminders', 'فشلت الجدولة الأصلية: $e'));
      }

      for (final r in (nativeOk ? const <ReminderPlan>[] : plans)) {
        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            'sakina_reminders',
            'تذكيرات وأذكار',
            channelDescription: 'تذكير بعد الصلاة وأذكار الصباح',
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(r.body),
          ),
        );
        final when = tz.TZDateTime.from(r.time, tz.local);
        var ok = false;
        // جرّب exactAllowWhileIdle أولاً، ثم inexactAllowWhileIdle
        // كخيار متوافق عند رفض إذن المنبهات الدقيقة. اجعل alarmClock
        // آخر بديل لتجنب اعتماد كل التذكيرات على نوع منبه واحد.
        for (final mode in const [
          AndroidScheduleMode.exactAllowWhileIdle,
          AndroidScheduleMode.inexactAllowWhileIdle,
          AndroidScheduleMode.alarmClock,
        ]) {
          try {
            await _notifications.zonedSchedule(
              r.id,
              r.title,
              r.body,
              when,
              details,
              androidScheduleMode: mode,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: r.payload,
            );
            ok = true;
            modeUsed['${mode.name}'] = (modeUsed['${mode.name}'] ?? 0) + 1;
            break;
          } catch (e) {
            firstError ??= '$e';
            unawaited(_log('reminders', 'فشل ($mode): $e'));
          }
        }
        if (ok) {
          scheduled++;
        } else {
          failed++;
        }
      }
      unawaited(_log('reminders', 'جُدولت $scheduled تذكيراً، فشل $failed'));
      final sorted = [...plans]..sort((a, b) => a.time.compareTo(b.time));
      String hm(DateTime t) =>
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      final next = sorted
          .take(4)
          .map((r) => '${r.title.replaceFirst('لا تنسَ ', '')} ${hm(r.time)}')
          .join(' | ');
      lastReminderReport =
          'القادم: $next\nمخطط: $planned، نجح: $scheduled، فشل: $failed، الوضع: $modeUsed${firstError != null ? '، السبب: $firstError' : ''}';
    } catch (e) {
      lastReminderReport = 'استثناء: $e';
      unawaited(_log('reminders', 'تعثّرت جدولة التذكيرات: $e'));
      debugPrint('reminders schedule failed: $e');
    }
  }

  /// يعيد الجدولة ثم يعيد عدد التذكيرات المجدولة فعلاً عند النظام.
  Future<int> reminderPendingCount() async {
    try {
      await rescheduleReminders();
      final pending = await _notifications.pendingNotificationRequests();
      return pending.where((p) {
        final pl = p.payload ?? '';
        return pl.startsWith('reminder|') || pl.startsWith('adhkar|');
      }).length + _nativeReminderCount;
    } catch (_) {
      return -1;
    }
  }

  /// إشعار تجريبي فوري للتأكد من أن التذكيرات تظهر على الجهاز.
  Future<bool> showReminderTest() async {
    try {
      await _notifications.show(
        990001,
        'لا تنسَ صلاة العصر',
        'قال ﷺ: «من صلى البردين دخل الجنة» متفق عليه.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'sakina_reminders',
            'تذكيرات وأذكار',
            channelDescription: 'تذكير بعد الصلاة وأذكار الصباح',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      return true;
    } catch (e) {
      unawaited(_log('reminders', 'فشل الإشعار التجريبي: $e'));
      return false;
    }
  }

  /// يعيد جدولة التذكيرات بعد تغيير الإعدادات.
  Future<void> rescheduleReminders() async {
    try {
      await init();
    } catch (e) {
      lastReminderReport = 'فشل التهيئة: $e';
    }
    if (_latestPrayerTimes.isEmpty) lastReminderReport = 'لا مواقيت';
    if (_latestPrayerTimes.isEmpty) {
      // لا تعتمد على فتح الرئيسية: استخدم آخر مواقيت محفوظة أو احسبها محلياً.
      try {
        final cached = await PrayerService.instance.getCachedSchedule() ??
            await PrayerService.instance.getTodaySchedule(forceGps: false);
        _latestPrayerTimes = Map<String, DateTime>.from(cached.times);
      } catch (e) {
        unawaited(_log('reminders', 'تعذّر تحميل المواقيت: $e'));
      }
    }
    if (_latestPrayerTimes.isEmpty) return;
    await _scheduleReminders([
      _latestPrayerTimes,
      ..._upcomingDaysPrayerTimes(_latestPrayerTimes),
    ]);
  }

  Future<void> _cancelPendingCountdowns() async {
    try {
      final pending = await _notifications.pendingNotificationRequests();
      for (final request in pending) {
        if (request.payload == _countdownPayload) {
          await _notifications.cancel(request.id);
        }
      }
    } catch (e) {
      debugPrint('Cancel pending countdowns failed: $e');
    }
  }

  void startPersistentCountdownNotification(
    Map<String, DateTime> prayerTimes,
  ) {
    _latestPrayerTimes = Map<String, DateTime>.from(prayerTimes);
    unawaited(updateCountdownNotification(_latestPrayerTimes));

    // الإشعار يتحرك بنفسه؛ هذا المؤقت فقط ينتقل للصلاة التالية والتطبيق مفتوح.
    _countdownNotifTimer?.cancel();
    _countdownNotifTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(updateCountdownNotification(_latestPrayerTimes));
    });
  }

  Future<void> cancelCountdownNotification() async {
    _countdownNotifTimer?.cancel();
    _countdownNotifTimer = null;
    await _cancelPendingCountdowns();
    try {
      final active = await _notifications.getActiveNotifications();
      for (final n in active) {
        if (n.channelId == _countdownChannelId && n.id != null) {
          await _notifications.cancel(n.id!);
        }
      }
    } catch (_) {}
    await _notifications.cancel(_countdownNotificationId);
  }

  Future<void> _showNotification({
    required String idKey,
    required String title,
    required String body,
    String? payload,
  }) async {
    const channelId = 'sakina_azan_notice_v3';
    const androidDetails = AndroidNotificationDetails(
      channelId,
      'الأذان والإقامة',
      channelDescription: 'تنبيهات الأذان والإقامة للصلوات الخمس',
      importance: Importance.high,
      priority: Priority.high,
      fullScreenIntent: true,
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
      payload: payload,
    );
  }

  /// جدولة الأذان على مرحلتين حتى لا يعطّل أي تعثّر في الإشعارات المنبهات
  /// الأصلية: (1) المنبهات الأصلية أولاً، (2) الإشعارات الاحتياطية والعدّاد.
  Future<void> _scheduleBackgroundEvents(
    Map<String, DateTime> todayPrayerTimes,
  ) async {
    // التذكيرات خفيفة، تُجدول أولاً وبمعزل عن مراحل الأذان الثقيلة
    // حتى لا تضيع إذا انتهت مهلة الجدولة.
    await _scheduleReminders([
      todayPrayerTimes,
      ..._upcomingDaysPrayerTimes(todayPrayerTimes),
    ]);
    try {
      await _scheduleBackgroundEventsPhase(todayPrayerTimes, nativePhase: true)
          .timeout(const Duration(seconds: 75));
    } catch (e) {
      unawaited(_log('schedule', 'تعثّرت الجدولة الأصلية: $e'));
      debugPrint('Native phase failed: $e');
    }
    try {
      await _scheduleBackgroundEventsPhase(todayPrayerTimes, nativePhase: false)
          .timeout(const Duration(seconds: 90));
      unawaited(_log('schedule_notifs', 'اكتملت إشعارات الجدولة والعدّاد'));
    } catch (e) {
      unawaited(_log('schedule_notifs', 'تعثّرت الإشعارات: $e'));
      debugPrint('Notification phase failed: $e');
    }
  }

  Future<void> _scheduleBackgroundEventsPhase(
    Map<String, DateTime> todayPrayerTimes, {
    required bool nativePhase,
  }) async {
    final cfg = configNotifier.value;
    final now = DateTime.now();
    const channelId = 'sakina_azan_scheduled_v3';

    final List<Map<String, dynamic>> nativeEvents = [];
    final List<String> noNativeAudio = [];
    // نبني المجموعة الجديدة على جنب ثم نبدّلها دفعة واحدة؛ لو مُسحت المجموعة
    // أثناء التحضير لظنّ Dart أن الصوت ليس أصلياً فشغّله فوق أذان الخدمة.
    final newNativeKeys = <String>{};

    final dayBatches = <Map<String, DateTime>>[
      todayPrayerTimes,
      ..._upcomingDaysPrayerTimes(todayPrayerTimes),
    ];

    // نسخ ملف الصوت مرة واحدة لكل خيار بدل نسخه لكل حدث.
    final audioPathCache = <String, String?>{};
    Future<String?> nativePathFor(
      GlobalAudioOption option, {
      bool azanFallback = false,
    }) async {
      if (!audioPathCache.containsKey(option.id)) {
        audioPathCache[option.id] = await _prepareNativeAudioFile(option)
            .timeout(const Duration(seconds: 25), onTimeout: () => null);
      }
      final own = audioPathCache[option.id];
      if (own != null || !azanFallback) return own;

      // فشل تحميل المؤذن المختار: لا نترك الأذان صامتاً، نستعمل الأذان الافتراضي.
      final fb = globalAudios.firstWhere(
          (a) => a.id == _defaultAzanId,
          orElse: () => globalAudios.first);
      if (fb.id == option.id) return null;
      if (!audioPathCache.containsKey(fb.id)) {
        audioPathCache[fb.id] = await _prepareNativeAudioFile(fb)
            .timeout(const Duration(seconds: 25), onTimeout: () => null);
      }
      if (audioPathCache[fb.id] != null) {
        unawaited(_log('fallback_audio', '${option.id} → ${fb.id}'));
      }
      return audioPathCache[fb.id];
    }

    for (final batch in dayBatches) {
      for (final entry in batch.entries) {
        final prayerKey = entry.key;
        final prayerTime = entry.value;
        final prayerLabel = prayerName(prayerKey);

        final rule = cfg.prayerRules[prayerKey] ??
            const PrayerCustomRule(
              azanEnabled: true,
              iqamahEnabled: true,
              iqamahDelayMinutes: 15,
            );

        final azanId = _buildScheduleId(
          prayerKey,
          RecitationKind.azan,
          prayerTime,
        );
        final iqamahTime = prayerTime.add(
          Duration(minutes: rule.iqamahDelayMinutes),
        );
        final iqamahId = _buildScheduleId(
          prayerKey,
          RecitationKind.iqamah,
          iqamahTime,
        );

        if (!nativePhase) {
          await _notifications.cancel(azanId);
          await _notifications.cancel(iqamahId);
        }

        // جدولة الأذان
        if (cfg.autoAzanEnabled &&
            rule.azanEnabled &&
            prayerTime.isAfter(now)) {
          final azanAudio = resolveAudioFor(
            prayerKey,
            RecitationKind.azan,
          );

          String? nativeAudioPath;

          if (Platform.isAndroid) {
            nativeAudioPath =
                await nativePathFor(azanAudio, azanFallback: true);
            if (nativeAudioPath == null) {
              noNativeAudio.add('${prayerKey}_azan(${azanAudio.id})');
            }

            if (nativeAudioPath != null) {
              nativeEvents.add({
                'timestamp': prayerTime.millisecondsSinceEpoch,
                'audioPath': nativeAudioPath,
                'volume': cfg.volume,
                'id': azanId,
                'prayer': prayerKey,
                'kind': RecitationKind.azan.name,
                'title': AppLang.isEn
                    ? 'Time for $prayerLabel adhan'
                    : 'حان وقت أذان $prayerLabel',
              });
              newNativeKeys.add(
                _nativeKey(prayerKey, RecitationKind.azan, prayerTime),
              );
            }
          }

          // عند وجود صوت أصلي يتكفل به إشعار الخدمة، فلا إشعار مكرر.
          if (!nativePhase && nativeAudioPath == null) await _notifications.zonedSchedule(
            azanId,
            'حان وقت أذان $prayerLabel',
            '${azanAudio.title} · ${azanAudio.region}',
            tz.TZDateTime.from(prayerTime, tz.local),
            NotificationDetails(
              android: AndroidNotificationDetails(
                channelId,
                'جدولة الأذان والإقامة',
                channelDescription: 'جدولة الأذان والإقامة التلقائية',
                importance: Importance.max,
                priority: Priority.max,
                category: AndroidNotificationCategory.alarm,
                fullScreenIntent: true,
                playSound: nativeAudioPath == null,
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: '$prayerKey|${RecitationKind.azan.name}',
          );
        }

        // جدولة الإقامة
        if (cfg.autoIqamahEnabled &&
            rule.iqamahEnabled &&
            iqamahTime.isAfter(now)) {
          final iqamahAudio = resolveAudioFor(
            prayerKey,
            RecitationKind.iqamah,
          );

          String? nativeAudioPath;

          if (Platform.isAndroid) {
            nativeAudioPath = await nativePathFor(iqamahAudio);
            if (nativeAudioPath == null) {
              noNativeAudio.add('${prayerKey}_iqamah(${iqamahAudio.id})');
            }

            if (nativeAudioPath != null) {
              nativeEvents.add({
                'timestamp': iqamahTime.millisecondsSinceEpoch,
                'audioPath': nativeAudioPath,
                'volume': cfg.volume,
                'id': iqamahId,
                'prayer': prayerKey,
                'kind': RecitationKind.iqamah.name,
                'title': AppLang.isEn
                    ? 'Time for $prayerLabel iqamah'
                    : 'حان وقت إقامة $prayerLabel',
              });
              newNativeKeys.add(
                _nativeKey(prayerKey, RecitationKind.iqamah, iqamahTime),
              );
            }
          }

          if (!nativePhase && nativeAudioPath == null) await _notifications.zonedSchedule(
            iqamahId,
            iqamahPhrase,
            'إقامة صلاة $prayerLabel',
            tz.TZDateTime.from(iqamahTime, tz.local),
            NotificationDetails(
              android: AndroidNotificationDetails(
                channelId,
                'جدولة الأذان والإقامة',
                channelDescription: 'جدولة الأذان والإقامة التلقائية',
                importance: Importance.max,
                priority: Priority.max,
                category: AndroidNotificationCategory.alarm,
                fullScreenIntent: true,
                playSound: nativeAudioPath == null,
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: '$prayerKey|${RecitationKind.iqamah.name}',
          );
        }
      }
    }

    // عدّاد الإشعار الدائم للفترات القادمة (يعمل والتطبيق مغلق)
    if (!nativePhase) await _scheduleCountdownSlots(dayBatches);

    // إرسال مواعيد الأذان والإقامة إلى Android (المرحلة الأولى فقط)
    if (nativePhase && Platform.isAndroid) {
      try {
        await _nativeAdhanChannel.invokeMethod<bool>(
          'scheduleAlarms',
          nativeEvents,
        );
        _nativeAudioKeys
          ..clear()
          ..addAll(newNativeKeys);
        unawaited(_log(
          'schedule',
          'أحداث أصلية: ${nativeEvents.length}'
              '${noNativeAudio.isEmpty ? '' : ' | بلا ملف صوت: ${noNativeAudio.take(6).join(', ')}'}',
        ));
      } catch (e) {
        unawaited(_log('schedule', 'فشل الجدولة الأصلية: $e'));
        debugPrint('Native alarm scheduling failed: $e');
        // فشلت الجدولة الأصلية: يعود Dart لتشغيل الصوت بنفسه.
        _nativeAudioKeys.clear();
      }
    }
  }

  void dispose() {
    _tickTimer?.cancel();
    _countdownNotifTimer?.cancel();
    _player.dispose();
  }
}

  
