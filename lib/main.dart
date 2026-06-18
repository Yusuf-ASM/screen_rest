import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:screen_rest/l10n/app_localizations.dart';
import 'services/settings_service.dart';
import 'services/background_service.dart';
import 'theme/color_schemes.dart';
import 'screens/timer_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize settings
  final settingsService = await SettingsService.init();

  // Initialize background service configurations asynchronously
  // so it doesn't block the first frame rendering (splash screen hang)
  initializeService().catchError((e) {
    debugPrint("Failed to initialize background service: $e");
  });

  runApp(MainApp(settingsService: settingsService));
}

class MainApp extends StatefulWidget {
  final SettingsService settingsService;
  const MainApp({super.key, required this.settingsService});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late ThemeMode _themeMode;
  Locale? _locale;

  @override
  void initState() {
    super.initState();
    _updateThemeMode();
    _updateLocale();
  }

  void _updateThemeMode() {
    final modeStr = widget.settingsService.themeMode;
    setState(() {
      if (modeStr == 'light') {
        _themeMode = ThemeMode.light;
      } else if (modeStr == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
    });
  }

  void _updateLocale() {
    final langStr = widget.settingsService.languageCode;
    setState(() {
      if (langStr == 'system') {
        _locale = null;
      } else {
        _locale = Locale(langStr);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        ColorScheme lightColorScheme;
        ColorScheme darkColorScheme;

        final useMaterialYou = widget.settingsService.useMaterialYou;
        final customColor = Color(widget.settingsService.themeColor);

        if (useMaterialYou && lightDynamic != null && darkDynamic != null) {
          lightColorScheme = lightDynamic;
          darkColorScheme = darkDynamic;
        } else {
          lightColorScheme = ColorScheme.fromSeed(
            seedColor: customColor,
            brightness: Brightness.light,
          );
          darkColorScheme = ColorScheme.fromSeed(
            seedColor: customColor,
            brightness: Brightness.dark,
          );
        }

        return MaterialApp(
          title: 'Screen Rest',
          theme: AppThemes.buildTheme(colorScheme: lightColorScheme),
          darkTheme: AppThemes.buildTheme(colorScheme: darkColorScheme),
          themeMode: _themeMode,
          locale: _locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TimerScreen(
            settingsService: widget.settingsService,
            onThemeChanged: _updateThemeMode,
            onLanguageChanged: _updateLocale,
          ),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
