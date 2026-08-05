import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:screen_rest/l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/color_schemes.dart';
import '../constants.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService settingsService;
  final VoidCallback onThemeChanged;
  final VoidCallback onLanguageChanged;
  final VoidCallback onDurationsChanged;

  const SettingsScreen({
    super.key,
    required this.settingsService,
    required this.onThemeChanged,
    required this.onLanguageChanged,
    required this.onDurationsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _workMinutes;
  late int _restSeconds;
  late String _themeMode;
  late bool _useMaterialYou;
  late int _selectedThemeColor;
  late String _languageCode;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _workMinutes = widget.settingsService.workDurationMinutes;
    _restSeconds = widget.settingsService.restDurationSeconds;
    _themeMode = widget.settingsService.themeMode;
    _useMaterialYou = widget.settingsService.useMaterialYou;
    _selectedThemeColor = widget.settingsService.themeColor;
    _languageCode = widget.settingsService.languageCode;
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _appVersion = packageInfo.version;
      });
    }
  }

  // While the thumb is moving we only touch local state. Persisting on every
  // drag frame would push a duration change to the running service dozens of
  // times per gesture, and each of those resizes the active phase.
  void _previewWorkMinutes(double value) {
    setState(() {
      _workMinutes = value.round();
    });
  }

  void _previewRestSeconds(double value) {
    setState(() {
      _restSeconds = value.round();
    });
  }

  Future<void> _commitWorkMinutes(double value) async {
    await widget.settingsService.setWorkDurationMinutes(value.round());
    widget.onDurationsChanged();
  }

  Future<void> _commitRestSeconds(double value) async {
    await widget.settingsService.setRestDurationSeconds(value.round());
    widget.onDurationsChanged();
  }

  Future<void> _updateThemeMode(String mode) async {
    setState(() {
      _themeMode = mode;
    });
    await widget.settingsService.setThemeMode(mode);
    widget.onThemeChanged();
  }

  Future<void> _updateLanguageCode(String code) async {
    setState(() {
      _languageCode = code;
    });
    await widget.settingsService.setLanguageCode(code);
    widget.onLanguageChanged();
  }

  String _getCurrentLanguageName() {
    switch (_languageCode) {
      case 'system':
        return AppLocalizations.of(context)!.systemDefault;
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'ar':
        return 'العربية';
      case 'ja':
        return '日本語';
      default:
        return '';
    }
  }

  String _getCurrentThemeName() {
    switch (_themeMode) {
      case 'system':
        return AppLocalizations.of(context)!.systemDefault;
      case 'light':
        return AppLocalizations.of(context)!.lightTheme;
      case 'dark':
        return AppLocalizations.of(context)!.darkTheme;
      default:
        return '';
    }
  }

  void _showSelectionBottomSheet({
    required String title,
    required String currentValue,
    required List<Map<String, String>> options,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              ...options.map((opt) {
                final isSelected = opt['value'] == currentValue;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24.0),
                  title: Text(
                    opt['label']!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? theme.colorScheme.primary : null,
                    ),
                  ),
                  trailing: isSelected ? Icon(Icons.check, color: theme.colorScheme.primary) : null,
                  onTap: () {
                    onSelected(opt['value']!);
                    Navigator.of(context).pop();
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settings),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context)!.durations,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
                child: Column(
                  children: [
                    ListTile(
                      title: Text(AppLocalizations.of(context)!.workDuration),
                      trailing: Text(
                        AppLocalizations.of(context)!.minutesCount(_workMinutes),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    Slider(
                      value: _workMinutes.toDouble(),
                      min: 1,
                      max: 60,
                      divisions: 59,
                      label: AppLocalizations.of(context)!.minutesCount(_workMinutes),
                      onChanged: _previewWorkMinutes,
                      onChangeEnd: _commitWorkMinutes,
                    ),
                    const Divider(height: 32, indent: 16, endIndent: 16),
                    ListTile(
                      title: Text(AppLocalizations.of(context)!.restDuration),
                      trailing: Text(
                        AppLocalizations.of(context)!.secondsCount(_restSeconds),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    Slider(
                      value: _restSeconds.toDouble(),
                      min: 5,
                      max: 120,
                      divisions: 23,
                      label: AppLocalizations.of(context)!.secondsCount(_restSeconds),
                      onChanged: _previewRestSeconds,
                      onChangeEnd: _commitRestSeconds,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              AppLocalizations.of(context)!.language,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
              ),
              child: ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(AppLocalizations.of(context)!.language),
                subtitle: Text(_getCurrentLanguageName()),
                trailing: const Icon(Icons.keyboard_arrow_down_rounded),
                onTap: () {
                  _showSelectionBottomSheet(
                    title: AppLocalizations.of(context)!.language,
                    currentValue: _languageCode,
                    options: [
                      {'value': 'system', 'label': AppLocalizations.of(context)!.systemDefault},
                      {'value': 'en', 'label': 'English'},
                      {'value': 'es', 'label': 'Español'},
                      {'value': 'fr', 'label': 'Français'},
                      {'value': 'ar', 'label': 'العربية'},
                      {'value': 'ja', 'label': '日本語'},
                    ],
                    onSelected: _updateLanguageCode,
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            Text(
              AppLocalizations.of(context)!.appearance,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(AppLocalizations.of(context)!.appearance),
                    subtitle: Text(_getCurrentThemeName()),
                    trailing: const Icon(Icons.keyboard_arrow_down_rounded),
                    onTap: () {
                      _showSelectionBottomSheet(
                        title: AppLocalizations.of(context)!.appearance,
                        currentValue: _themeMode,
                        options: [
                          {'value': 'system', 'label': AppLocalizations.of(context)!.systemDefault},
                          {'value': 'light', 'label': AppLocalizations.of(context)!.lightTheme},
                          {'value': 'dark', 'label': AppLocalizations.of(context)!.darkTheme},
                        ],
                        onSelected: _updateThemeMode,
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: const Icon(Icons.color_lens_outlined),
                    title: Text(AppLocalizations.of(context)!.materialYou),
                    subtitle: Text(AppLocalizations.of(context)!.materialYouSubtitle),
                    value: _useMaterialYou,
                    onChanged: (bool value) async {
                      setState(() {
                        _useMaterialYou = value;
                      });
                      await widget.settingsService.setUseMaterialYou(value);
                      widget.onThemeChanged();
                    },
                  ),
                  if (!_useMaterialYou) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.colorPresets,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: AppThemes.presetColors.map((preset) {
                              final colorValue = preset['value'] as int;
                              final isSelected = _selectedThemeColor == colorValue;
                              final color = Color(colorValue);

                              return GestureDetector(
                                onTap: () async {
                                  setState(() {
                                    _selectedThemeColor = colorValue;
                                  });
                                  await widget.settingsService.setThemeColor(colorValue);
                                  widget.onThemeChanged();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: isSelected
                                        ? Border.all(color: colorScheme.onSurface, width: 3)
                                        : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: isSelected
                                      ? Icon(
                                          Icons.check,
                                          color:
                                              ThemeData.estimateBrightnessForColor(color) ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : Colors.black,
                                          size: 18,
                                        )
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            Center(
              child: Column(
                children: [
                  TextButton(
                    onPressed: () async {
                      final url = Uri.parse(AppConstants.privacyPolicyUrl);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: Text(
                      AppLocalizations.of(context)!.privacyPolicy,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Screen Rest v$_appVersion',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
