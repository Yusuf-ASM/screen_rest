// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Screen Rest';

  @override
  String get settings => 'الإعدادات';

  @override
  String get durations => 'الفترات';

  @override
  String get workDuration => 'مدة العمل';

  @override
  String get restDuration => 'مدة الاستراحة';

  @override
  String get appearance => 'المظهر';

  @override
  String get systemDefault => 'تلقائي النظام';

  @override
  String get lightTheme => 'المظهر الفاتح';

  @override
  String get darkTheme => 'المظهر الداكن';

  @override
  String get materialYou => 'ألوان ديناميكية (Material You)';

  @override
  String get materialYouSubtitle => 'استخدم ألوان النظام عندما تكون مدعومة';

  @override
  String get colorPresets => 'ألوان السمة الجاهزة';

  @override
  String get version => 'Screen Rest إصدار 0.1.0';

  @override
  String get focusSession => 'جلسة التركيز';

  @override
  String get eyeRestBreak => 'استراحة العين';

  @override
  String get untilNextBreak => 'حتى الاستراحة التالية';

  @override
  String get lookAway20Feet => 'انظر على بعد 20 قدمًا (6 أمتار)';

  @override
  String get relaxInstructions =>
      'ركز على شيء يبعد 20 قدمًا (6 أمتار) على الأقل لترييح عضلات العين.';

  @override
  String get language => 'اللغة';

  @override
  String minutesCount(num count) {
    return '$count دقيقة';
  }

  @override
  String secondsCount(num count) {
    return '$count ثانية';
  }
}
