import 'package:flutter/material.dart';

/// Which script Gurbani is shown in.
enum GurbaniScript { gurmukhi, devanagari, roman }

/// Which language meanings are shown in.
enum MeaningLanguage { pa, hi, en }

/// Every user preference that lives in `shared_preferences` (PRD §7.2).
@immutable
class AppSettings {
  const AppSettings({
    this.locale = const Locale('en'),
    this.script = GurbaniScript.gurmukhi,
    this.showRomanUnderGurmukhi = false,
    this.meaningsOn = true,
    this.meaningsLang = MeaningLanguage.en,
    this.visraamOn = true,
    this.larivaarOn = false,
    this.readerFontSize = 22,
    this.keepScreenOn = true,
    this.followAudio = true,
    this.themeMode = ThemeMode.system,
    this.elderMode = false,
    this.speed = 1.0,
    this.onboardingDone = false,
    this.analyticsEnabled = false,
    this.crashReportsEnabled = true,
  });

  final Locale locale;
  final GurbaniScript script;
  final bool showRomanUnderGurmukhi;
  final bool meaningsOn;
  final MeaningLanguage meaningsLang;
  final bool visraamOn;
  final bool larivaarOn;
  final double readerFontSize;
  final bool keepScreenOn;
  final bool followAudio;
  final ThemeMode themeMode;
  final bool elderMode;
  final double speed;
  final bool onboardingDone;
  final bool analyticsEnabled;

  /// Crash reports (19-crash-reports.md CR4): on unless switched off.
  final bool crashReportsEnabled;

  /// In elder mode the reader never goes below 30 sp (PRD 1.12).
  double get effectiveReaderFontSize =>
      elderMode ? (readerFontSize < 30 ? 30 : readerFontSize) : readerFontSize;

  AppSettings copyWith({
    Locale? locale,
    GurbaniScript? script,
    bool? showRomanUnderGurmukhi,
    bool? meaningsOn,
    MeaningLanguage? meaningsLang,
    bool? visraamOn,
    bool? larivaarOn,
    double? readerFontSize,
    bool? keepScreenOn,
    bool? followAudio,
    ThemeMode? themeMode,
    bool? elderMode,
    double? speed,
    bool? onboardingDone,
    bool? analyticsEnabled,
    bool? crashReportsEnabled,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      script: script ?? this.script,
      showRomanUnderGurmukhi: showRomanUnderGurmukhi ?? this.showRomanUnderGurmukhi,
      meaningsOn: meaningsOn ?? this.meaningsOn,
      meaningsLang: meaningsLang ?? this.meaningsLang,
      visraamOn: visraamOn ?? this.visraamOn,
      larivaarOn: larivaarOn ?? this.larivaarOn,
      readerFontSize: readerFontSize ?? this.readerFontSize,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      followAudio: followAudio ?? this.followAudio,
      themeMode: themeMode ?? this.themeMode,
      elderMode: elderMode ?? this.elderMode,
      speed: speed ?? this.speed,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      crashReportsEnabled: crashReportsEnabled ?? this.crashReportsEnabled,
    );
  }

  /// The defaults each app language implies (PRD 1.2, step 1).
  ///
  /// Punjabi reads in Gurmukhi, Hindi in Devanagari, and English in Gurmukhi
  /// with the Roman line underneath.
  static AppSettings defaultsForLocale(Locale locale, AppSettings base) {
    switch (locale.languageCode) {
      case 'pa':
        return base.copyWith(
          locale: locale,
          script: GurbaniScript.gurmukhi,
          showRomanUnderGurmukhi: false,
          meaningsLang: MeaningLanguage.pa,
        );
      case 'hi':
        return base.copyWith(
          locale: locale,
          script: GurbaniScript.devanagari,
          showRomanUnderGurmukhi: false,
          meaningsLang: MeaningLanguage.hi,
        );
      default:
        return base.copyWith(
          locale: locale,
          script: GurbaniScript.gurmukhi,
          showRomanUnderGurmukhi: true,
          meaningsLang: MeaningLanguage.en,
        );
    }
  }
}
