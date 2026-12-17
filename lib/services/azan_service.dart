import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart' as adhan;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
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
        defaultAzanId: 'azan_01_makkah',
        defaultIqamahId: 'iqamah_01_makkah',
        fajrAzanId: 'azan_04_fajr_madinah',
        useSeparateFajrAzan: true,
        volume: 0.85,
        favoriteIds: const [
          'azan_01_makkah',
          'azan_02_madinah',
          'iqamah_01_makkah',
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
      defaultAzanId: (json['defaultAzanId'] as String?) ?? 'azan_01_makkah',
      defaultIqamahId:
          (json['defaultIqamahId'] as String?) ?? 'iqamah_01_makkah',
      fajrAzanId:
          (json['fajrAzanId'] as String?) ?? 'azan_04_fajr_madinah',
      useSeparateFajrAzan: (json['useSeparateFajrAzan'] as bool?) ?? true,
      volume: ((json['volume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      favoriteIds: ((json['favoriteIds'] as List<dynamic>?) ??
              const ['azan_01_makkah', 'azan_02_madinah'])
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

  static const List<GlobalAudioOption> globalAudios = [
    // أذانات (المصدر: islamweb.net) — الثلاثة الأولى مجرَّبة
    GlobalAudioOption(
      id: 'azan_01_makkah',
      title: 'أذان المسجد الحرام — مكة',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي كلاسيكي',
      assetPath: 'assets/audio/01_azan_makkah.mp3',
      audioUrl:
          'https://archive.org/download/KoleksiAdzan/Adzan-Masjid-Al-Harom-Makkah.MP3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_02_madinah',
      title: 'أذان المسجد النبوي — المدينة',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'أذان · مدني خاشع',
      assetPath: 'assets/audio/02_azan_madinah.mp3',
      audioUrl:
          'https://archive.org/download/KoleksiAdzan/Adzan-Masjid-Nabawiy-Madinah.MP3',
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
      id: 'azan_w_253116',
      title: 'أذان محمد الدمرداش — مسجد الملك فهد',
      region: 'السعودية · حائل',
      styleTag: 'أذان · مؤثر',
      assetPath: 'assets/audio/azan_w_253116.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=253116',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_253572',
      title: 'أذان محمد أبو المكارم',
      region: 'أذان من القلب',
      styleTag: 'أذان · خاشع',
      assetPath: 'assets/audio/azan_w_253572.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=253572',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_254618',
      title: 'أذان الشيخ الدوكالي محمد العالم',
      region: 'ليبيا',
      styleTag: 'أذان · ليبي',
      assetPath: 'assets/audio/azan_w_254618.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=254618',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_317546',
      title: 'أذان الشيخ أحمد البطل',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_317546.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=317546',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_317698',
      title: 'أذان الشيخ رياض الجزائري',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_317698.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=317698',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_317776',
      title: 'أذان الفجر — ياسين العساف',
      region: 'العراق',
      styleTag: 'أذان · فجر',
      assetPath: 'assets/audio/azan_w_317776.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=317776',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_283864',
      title: 'أذان عمر القزابري',
      region: 'المغرب',
      styleTag: 'أذان · مغربي',
      assetPath: 'assets/audio/azan_w_283864.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=283864',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_283980',
      title: 'أذان الشيخ محمد السعيد ماهر',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_283980.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=283980',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_284019',
      title: 'أذان إبراهيم جبر (1)',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_284019.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=284019',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_318148',
      title: 'أذان إبراهيم جبر (2)',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_318148.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=318148',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_284811',
      title: 'أذان مصطفى وليد',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_284811.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=284811',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_253765',
      title: 'أذان محمود التوخي',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_253765.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=253765',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_285101',
      title: 'أذان الشيخ كمال محمد المروش',
      region: 'المغرب',
      styleTag: 'أذان · مغربي',
      assetPath: 'assets/audio/azan_w_285101.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=285101',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_308318',
      title: 'أذان آدم بوسخرة',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_308318.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=308318',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_308426',
      title: 'أذان أحمد علي',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_308426.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=308426',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_308427',
      title: 'أذان الفجر — الحاج ربيع عبد الرحيم عيسى',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · فجر',
      assetPath: 'assets/audio/azan_w_308427.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=308427',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_308842',
      title: 'أذان أحمد علي مرتضى',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_308842.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=308842',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_317311',
      title: 'أذان الشيخ ناصر القطامي',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_317311.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=317311',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_453573',
      title: 'أذان ياسر عبد الله الحوري',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_453573.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=453573',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_321782',
      title: 'أذان المدني',
      region: 'مجموعة الأذان العالمية',
      styleTag: 'أذان · مرتل',
      assetPath: 'assets/audio/azan_w_321782.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=321782',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_1',
      title: 'أذان الحرم المكي (1) — علي أحمد ملا',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_1.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=1',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_2',
      title: 'أذان الحرم المكي (2) — علي أحمد ملا',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_2.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=2',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_3',
      title: 'أذان الحرم المكي (3) — علي أحمد ملا',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_3.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=3',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122647',
      title: 'أذان مكة المكرمة',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_122647.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122647',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122648',
      title: 'أذان علي ملا — مكة المكرمة',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_122648.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122648',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_85149',
      title: 'أذان الحرم المكي (4)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_85149.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=85149',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_85158',
      title: 'أذان الحرم المكي (5)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_85158.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=85158',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_85173',
      title: 'أذان الحرم المكي (6)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_85173.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=85173',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_4',
      title: 'أذان الحرم المكي (7)',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'أذان · حجازي',
      assetPath: 'assets/audio/azan_w_4.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=4',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_5',
      title: 'أذان الحرم المدني (1)',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'أذان · مدني',
      assetPath: 'assets/audio/azan_w_5.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=5',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_88633',
      title: 'أذان عبد الباسط عبد الصمد (1)',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_88633.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=88633',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_88634',
      title: 'أذان عبد الباسط عبد الصمد (2)',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_88634.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=88634',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122664',
      title: 'أذان عبد الباسط عبد الصمد — القاهرة',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_122664.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122664',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_176760',
      title: 'أذان مصطفى إسماعيل',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_176760.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=176760',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122667',
      title: 'أذان محمود خليل الحصري — القاهرة',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_122667.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122667',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_88639',
      title: 'أذان محمد صديق المنشاوي',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_88639.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=88639',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122662',
      title: 'أذان أبو العينين شعيشع — القاهرة',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_122662.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122662',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_88640',
      title: 'أذان أحمد النعينع',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_88640.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=88640',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    GlobalAudioOption(
      id: 'azan_w_122663',
      title: 'أذان أحمد النعينع — القاهرة',
      region: 'مصر · القاهرة',
      styleTag: 'أذان · مدرسة مصرية',
      assetPath: 'assets/audio/azan_w_122663.mp3',
      audioUrl:
          'https://audio.islamweb.net/audio/downloadmp3.php?audioid=122663',
      supportsAzan: true,
      supportsIqamah: false,
    ),
    // الإقامة: بلا مصادر صوت حالياً
    GlobalAudioOption(
      id: 'iqamah_01_makkah',
      title: 'إقامة الصلاة — المسجد الحرام',
      region: 'السعودية · مكة المكرمة',
      styleTag: 'إقامة · حجازية واضحة',
      assetPath: 'assets/audio/21_iqamah_makkah.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_02_madinah',
      title: 'إقامة الصلاة — المسجد النبوي',
      region: 'السعودية · المدينة المنورة',
      styleTag: 'إقامة · مدنية خاشعة',
      assetPath: 'assets/audio/22_iqamah_madinah.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_03_egypt_cairo',
      title: 'إقامة الصلاة — المقام المصري',
      region: 'مصر · القاهرة',
      styleTag: 'إقامة · مصرية',
      assetPath: 'assets/audio/23_iqamah_egypt_cairo.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_04_egypt_azhar',
      title: 'إقامة الصلاة — الجامع الأزهر',
      region: 'مصر · القاهرة',
      styleTag: 'إقامة · أزهرية متزنة',
      assetPath: 'assets/audio/24_iqamah_egypt_azhar.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_05_al_aqsa',
      title: 'إقامة الصلاة — المسجد الأقصى',
      region: 'فلسطين · القدس',
      styleTag: 'إقامة · مقدسية',
      assetPath: 'assets/audio/25_iqamah_al_aqsa.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_06_damascus',
      title: 'إقامة الصلاة — الجامع الأموي',
      region: 'سوريا · دمشق',
      styleTag: 'إقامة · شامية',
      assetPath: 'assets/audio/26_iqamah_damascus.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_07_levant',
      title: 'إقامة الصلاة — المقام الشامي',
      region: 'بلاد الشام · دمشق والقدس',
      styleTag: 'إقامة · شامية واضحة',
      assetPath: 'assets/audio/27_iqamah_levant.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_08_istanbul',
      title: 'إقامة الصلاة — جامع السلطان أحمد',
      region: 'تركيا · إسطنبول',
      styleTag: 'إقامة · عثمانية',
      assetPath: 'assets/audio/28_iqamah_istanbul.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_09_morocco',
      title: 'إقامة الصلاة — جامع الكتبية',
      region: 'المغرب · مراكش',
      styleTag: 'إقامة · مغربية',
      assetPath: 'assets/audio/29_iqamah_morocco.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_10_tunisia',
      title: 'إقامة الصلاة — جامع الزيتونة',
      region: 'تونس · تونس العاصمة',
      styleTag: 'إقامة · تونسية',
      assetPath: 'assets/audio/30_iqamah_tunisia.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_11_kuwait',
      title: 'إقامة الصلاة — المسجد الكبير',
      region: 'الكويت · مدينة الكويت',
      styleTag: 'إقامة · خليجية',
      assetPath: 'assets/audio/31_iqamah_kuwait.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_12_uae',
      title: 'إقامة الصلاة — جامع الشيخ زايد',
      region: 'الإمارات · أبوظبي',
      styleTag: 'إقامة · إماراتية',
      assetPath: 'assets/audio/32_iqamah_uae.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_13_qatar',
      title: 'إقامة الصلاة — الدوحة',
      region: 'قطر · الدوحة',
      styleTag: 'إقامة · قطرية',
      assetPath: 'assets/audio/33_iqamah_qatar.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_14_indonesia',
      title: 'إقامة الصلاة — مسجد الاستقلال',
      region: 'إندونيسيا · جاكرتا',
      styleTag: 'إقامة · إندونيسية',
      assetPath: 'assets/audio/34_iqamah_indonesia.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_15_malaysia',
      title: 'إقامة الصلاة — المسجد الوطني',
      region: 'ماليزيا · كوالالمبور',
      styleTag: 'إقامة · ماليزية',
      assetPath: 'assets/audio/35_iqamah_malaysia.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_16_bosnia',
      title: 'إقامة الصلاة — سراييفو',
      region: 'البوسنة · سراييفو',
      styleTag: 'إقامة · بلقانية',
      assetPath: 'assets/audio/36_iqamah_bosnia.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_17_oman',
      title: 'إقامة الصلاة — مسقط',
      region: 'عُمان · مسقط',
      styleTag: 'إقامة · عُمانية',
      assetPath: 'assets/audio/37_iqamah_oman.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_18_jordan',
      title: 'إقامة الصلاة — عمّان',
      region: 'الأردن · عمّان',
      styleTag: 'إقامة · أردنية',
      assetPath: 'assets/audio/38_iqamah_jordan.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_19_algeria',
      title: 'إقامة الصلاة — الجزائر',
      region: 'الجزائر · الجزائر العاصمة',
      styleTag: 'إقامة · جزائرية',
      assetPath: 'assets/audio/39_iqamah_algeria.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
    GlobalAudioOption(
      id: 'iqamah_20_fast_clear',
      title: 'إقامة الصلاة — إقامة سريعة واضحة',
      region: 'عام · ترتيل سريع',
      styleTag: 'إقامة · سريعة ومباشرة',
      assetPath: 'assets/audio/40_iqamah_fast_clear.mp3',
      audioUrl: null,
      supportsAzan: false,
      supportsIqamah: true,
    ),
  ];

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _player = AudioPlayer();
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

    final dir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${dir.path}/sakina_audio_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final file = File('${cacheDir.path}/${option.id}.mp3');
    if (await file.exists() && await file.length() > 1024) {
      if (await _looksLikeAudio(file)) return file;
      await file.delete(); // ملف تالف (مثل صفحة خطأ) — أعد التحميل
    }

    final tempFile = File('${file.path}.tmp');
    await _dio.download(
      url,
      tempFile.path,
      options: Options(
        followRedirects: true,
        headers: const {'User-Agent': 'Mozilla/5.0 (Android) Sakina'},
      ),
    );
    if (await tempFile.exists() &&
        await tempFile.length() > 1024 &&
        await _looksLikeAudio(tempFile)) {
      if (await file.exists()) await file.delete();
      return tempFile.rename(file.path);
    }
    if (await tempFile.exists()) await tempFile.delete();
    return null;
  }

  /// يتأكد أن الملف صوت فعلاً (MP3/OGG/WAV/MP4) وليس صفحة HTML أو خطأ.
  Future<bool> _looksLikeAudio(File f) async {
    try {
      final raf = await f.open();
      final head = await raf.read(12);
      await raf.close();
      if (head.length < 4) return false;
      final isId3 = head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33;
      final isMpegFrame = head[0] == 0xFF && (head[1] & 0xE0) == 0xE0;
      final isOgg = head[0] == 0x4F && head[1] == 0x67 && head[2] == 0x67;
      final isRiff = head[0] == 0x52 && head[1] == 0x49 && head[2] == 0x46;
      final isMp4 = head.length >= 8 &&
          head[4] == 0x66 &&
          head[5] == 0x74 &&
          head[6] == 0x79 &&
          head[7] == 0x70;
      return isId3 || isMpegFrame || isOgg || isRiff || isMp4;
    } catch (_) {
      return false;
    }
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

  Future<bool> playAudioOption(GlobalAudioOption option) async {
    await init();
    lastErrorNotifier.value = null;
    final cfg = configNotifier.value;
    final targetVolume = cfg.volume > 0 ? cfg.volume : 0.85;

    try {
      activeAudioIdNotifier.value = option.id;
      await _player.stop();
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

  Future<void> playEvent(
    String prayerKey,
    RecitationKind kind, {
    bool fromBackground = false,
    bool forceDart = false,
  }) async {
    await init();
    final option = resolveAudioFor(prayerKey, kind);
    final prayerLabel = prayerArabicNames[prayerKey] ?? prayerKey;
    final kindLabel = kind == RecitationKind.azan ? 'أذان' : 'إقامة';
    final payload = '$prayerKey|${kind.name}';

    if (fromBackground) {
      await _showNotification(
        idKey: '${prayerKey}_${kind.name}',
        title: 'حان الآن وقت $kindLabel $prayerLabel',
        body: '${option.title} · ${option.region}',
        payload: payload,
      );
    }

    final nativeHandles = !forceDart && nativeAudioHandles(prayerKey, kind);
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
        title: 'حان الآن وقت $kindLabel $prayerLabel',
        body: '${option.title} · ${option.region}',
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
        'volume': volume > 0 ? volume : 0.85,
        'id': 777001,
        'prayer': 'dhuhr',
        'kind': RecitationKind.azan.name,
        'title': 'اختبار الأذان',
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
      'المتبقي على صلاة ${prayerArabicNames[prayerKey] ?? prayerKey}';

  String _countdownBody(DateTime target) =>
      'موعد الصلاة: ${target.hour.toString().padLeft(2, '0')}:'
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
    const channelId = 'sakina_global_azan_iqamah_channel';
    const androidDetails = AndroidNotificationDetails(
      channelId,
      'الأذان والإقامة',
      channelDescription: 'تنبيهات الأذان والإقامة للصلوات الخمس',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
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
    const channelId = 'sakina_global_azan_iqamah_scheduled';

    final List<Map<String, dynamic>> nativeEvents = [];
    final List<String> noNativeAudio = [];
    if (nativePhase) _nativeAudioKeys.clear();

    final dayBatches = <Map<String, DateTime>>[
      todayPrayerTimes,
      ..._upcomingDaysPrayerTimes(todayPrayerTimes),
    ];

    // نسخ ملف الصوت مرة واحدة لكل خيار بدل نسخه لكل حدث.
    final audioPathCache = <String, String?>{};
    Future<String?> nativePathFor(GlobalAudioOption option) async {
      if (!audioPathCache.containsKey(option.id)) {
        audioPathCache[option.id] = await _prepareNativeAudioFile(option)
            .timeout(const Duration(seconds: 25), onTimeout: () => null);
      }
      return audioPathCache[option.id];
    }

    for (final batch in dayBatches) {
      for (final entry in batch.entries) {
        final prayerKey = entry.key;
        final prayerTime = entry.value;
        final prayerLabel = prayerArabicNames[prayerKey] ?? prayerKey;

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
            nativeAudioPath = await nativePathFor(azanAudio);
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
                'title': 'حان وقت أذان $prayerLabel',
              });
              _nativeAudioKeys.add(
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
                'title': 'حان وقت إقامة $prayerLabel',
              });
              _nativeAudioKeys.add(
                _nativeKey(prayerKey, RecitationKind.iqamah, iqamahTime),
              );
            }
          }

          if (!nativePhase && nativeAudioPath == null) await _notifications.zonedSchedule(
            iqamahId,
            'حان وقت إقامة $prayerLabel',
            '${iqamahAudio.title} · ${iqamahAudio.region}',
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

  
