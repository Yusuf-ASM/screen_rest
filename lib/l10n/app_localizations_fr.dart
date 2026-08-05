// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Screen Rest';

  @override
  String get settings => 'Paramètres';

  @override
  String get privacyPolicy => 'Politique de Confidentialité';

  @override
  String get durations => 'Durées';

  @override
  String get workDuration => 'Durée du travail';

  @override
  String get restDuration => 'Durée de la pause';

  @override
  String get appearance => 'Apparence';

  @override
  String get systemDefault => 'Option par défaut';

  @override
  String get lightTheme => 'Thème clair';

  @override
  String get darkTheme => 'Thème sombre';

  @override
  String get materialYou => 'Material You (Couleurs dynamiques)';

  @override
  String get materialYouSubtitle =>
      'Utiliser les couleurs du système si possible';

  @override
  String get colorPresets => 'Couleurs prédéfinies';

  @override
  String get focusSession => 'Session de concentration';

  @override
  String get eyeRestBreak => 'Pause oculaire';

  @override
  String get untilNextBreak => 'jusqu\'à la prochaine pause';

  @override
  String get lookAway20Feet => 'regardez à 20 pieds (6 mètres)';

  @override
  String get relaxInstructions =>
      'Concentrez-vous sur un objet situé à au moins 20 pieds (6 mètres) pour détendre vos muscles oculaires.';

  @override
  String get language => 'Langue';

  @override
  String minutesCount(num count) {
    return '$count min';
  }

  @override
  String secondsCount(num count) {
    return '$count s';
  }
}
