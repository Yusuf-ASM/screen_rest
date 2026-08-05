// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Screen Rest';

  @override
  String get settings => 'Settings';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get durations => 'Durations';

  @override
  String get workDuration => 'Work Duration';

  @override
  String get restDuration => 'Rest Break Duration';

  @override
  String get appearance => 'Appearance';

  @override
  String get systemDefault => 'System Default';

  @override
  String get lightTheme => 'Light Theme';

  @override
  String get darkTheme => 'Dark Theme';

  @override
  String get materialYou => 'Material You (Dynamic Colors)';

  @override
  String get materialYouSubtitle => 'Use system colors when supported';

  @override
  String get colorPresets => 'Theme Color Presets';

  @override
  String get focusSession => 'Focus Session';

  @override
  String get eyeRestBreak => 'Eye Rest Break';

  @override
  String get untilNextBreak => 'until next break';

  @override
  String get lookAway20Feet => 'look away 20 feet (6 meters)';

  @override
  String get relaxInstructions =>
      'Focus on something at least 20 feet (6 meters) away to relax your eye muscles.';

  @override
  String get language => 'Language';

  @override
  String minutesCount(num count) {
    return '$count min';
  }

  @override
  String secondsCount(num count) {
    return '$count sec';
  }
}
