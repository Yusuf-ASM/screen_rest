// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Screen Rest';

  @override
  String get settings => '設定';

  @override
  String get durations => '時間設定';

  @override
  String get workDuration => '作業時間';

  @override
  String get restDuration => '休憩時間';

  @override
  String get appearance => '外観';

  @override
  String get systemDefault => 'システムデフォルト';

  @override
  String get lightTheme => 'ライトテーマ';

  @override
  String get darkTheme => 'ダークテーマ';

  @override
  String get materialYou => 'Material You (ダイナミックカラー)';

  @override
  String get materialYouSubtitle => 'サポートされている場合にシステムカラーを使用';

  @override
  String get colorPresets => 'カラープリセット';

  @override
  String get version => 'Screen Rest v0.1.0';

  @override
  String get focusSession => '集中セッション';

  @override
  String get eyeRestBreak => '目を休める休憩';

  @override
  String get untilNextBreak => '次の休憩まで';

  @override
  String get lookAway20Feet => '20フィート（約6メートル）先を見る';

  @override
  String get relaxInstructions =>
      '目の筋肉をリラックスさせるために、少なくとも20フィート（約6m）離れた場所に焦点を合わせてください。';

  @override
  String get language => '言語';

  @override
  String minutesCount(num count) {
    return '$count 分';
  }

  @override
  String secondsCount(num count) {
    return '$count 秒';
  }
}
