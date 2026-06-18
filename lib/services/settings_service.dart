import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyWorkDuration = 'work_duration_minutes';
  static const String _keyRestDuration = 'rest_duration_seconds';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyUseMaterialYou = 'use_material_you';
  static const String _keyThemeColor = 'theme_color';
  static const String _keyLanguage = 'language_code';

  static const int defaultWorkMinutes = 20;
  static const int defaultRestSeconds = 20;
  static const int defaultThemeColor = 0xFF0D6E49; // Calming green

  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  static Future<SettingsService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsService(prefs);
  }

  int get workDurationMinutes => _prefs.getInt(_keyWorkDuration) ?? defaultWorkMinutes;
  
  Future<void> setWorkDurationMinutes(int minutes) async {
    await _prefs.setInt(_keyWorkDuration, minutes);
  }

  int get restDurationSeconds => _prefs.getInt(_keyRestDuration) ?? defaultRestSeconds;

  Future<void> setRestDurationSeconds(int seconds) async {
    await _prefs.setInt(_keyRestDuration, seconds);
  }

  String get themeMode => _prefs.getString(_keyThemeMode) ?? 'system';

  Future<void> setThemeMode(String mode) async {
    await _prefs.setString(_keyThemeMode, mode);
  }

  bool get useMaterialYou => _prefs.getBool(_keyUseMaterialYou) ?? true;

  Future<void> setUseMaterialYou(bool value) async {
    await _prefs.setBool(_keyUseMaterialYou, value);
  }

  int get themeColor => _prefs.getInt(_keyThemeColor) ?? defaultThemeColor;

  Future<void> setThemeColor(int colorValue) async {
    await _prefs.setInt(_keyThemeColor, colorValue);
  }

  String get languageCode => _prefs.getString(_keyLanguage) ?? 'system';

  Future<void> setLanguageCode(String code) async {
    await _prefs.setString(_keyLanguage, code);
  }
}
