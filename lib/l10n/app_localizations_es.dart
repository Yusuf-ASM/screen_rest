// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Screen Rest';

  @override
  String get settings => 'Ajustes';

  @override
  String get privacyPolicy => 'Política de Privacidad';

  @override
  String get durations => 'Duraciones';

  @override
  String get workDuration => 'Duración del Trabajo';

  @override
  String get restDuration => 'Duración del Descanso';

  @override
  String get appearance => 'Apariencia';

  @override
  String get systemDefault => 'Predeterminado del Sistema';

  @override
  String get lightTheme => 'Tema Claro';

  @override
  String get darkTheme => 'Tema Oscuro';

  @override
  String get materialYou => 'Material You (Colores Dinámicos)';

  @override
  String get materialYouSubtitle => 'Usar colores del sistema si es compatible';

  @override
  String get colorPresets => 'Ajustes Preestablecidos de Color';

  @override
  String get focusSession => 'Sesión de Enfoque';

  @override
  String get eyeRestBreak => 'Descanso para Ojos';

  @override
  String get untilNextBreak => 'hasta el próximo descanso';

  @override
  String get lookAway20Feet => 'mire a 20 pies (6 metros)';

  @override
  String get relaxInstructions =>
      'Mire a algo a al menos 20 pies (6 metros) de distancia para relajar los músculos oculares.';

  @override
  String get language => 'Idioma';

  @override
  String minutesCount(num count) {
    return '$count min';
  }

  @override
  String secondsCount(num count) {
    return '$count seg';
  }
}
