import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:screen_rest/l10n/app_localizations.dart';
import '../services/settings_service.dart';
import 'settings_screen.dart';

class TimerScreen extends StatefulWidget {
  final SettingsService settingsService;
  final VoidCallback onThemeChanged;
  final VoidCallback onLanguageChanged;

  const TimerScreen({
    super.key,
    required this.settingsService,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  
  // Local state mirrored from the service
  String _mode = 'work'; // 'work' or 'rest'
  int _secondsRemaining = 20 * 60;
  bool _isPaused = true;
  bool _isServiceRunning = false;
  bool _isStopping = false;
  bool _isStarting = false;

  int _workDurationSeconds = 20 * 60;
  int _restDurationSeconds = 20;

  StreamSubscription? _serviceSubscription;
  Timer? _localUIUpdateTimer;

  // Backoff for the crash-recovery restart below, so a start that keeps failing
  // is not retried on every single watchdog tick.
  static const Duration _restartBackoff = Duration(seconds: 30);
  DateTime? _lastRestartAttempt;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _loadLocalSettings();
    _checkServiceStatus();
    _setupServiceListener();
    _requestNotificationPermissions();
  }

  Future<void> _requestNotificationPermissions() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  void _loadLocalSettings() {
    setState(() {
      _workDurationSeconds = widget.settingsService.workDurationMinutes * 60;
      _restDurationSeconds = widget.settingsService.restDurationSeconds;
      if (!_isServiceRunning) {
        _secondsRemaining = _workDurationSeconds;
      }
    });
  }

  Future<void> _checkServiceStatus() async {
    final service = FlutterBackgroundService();
    final running = await service.isRunning();
    if (!mounted) return;
    setState(() {
      _isServiceRunning = running;
    });

    if (running) {
      service.invoke('get_status');
    }
  }

  void _setupServiceListener() {
    final service = FlutterBackgroundService();
    _serviceSubscription = service.on('update').listen((event) {
      if (event != null && mounted) {
        // The service is alive and reporting, so any earlier restart attempt
        // succeeded — let the next genuine kill recover without waiting out
        // the backoff.
        _lastRestartAttempt = null;
        setState(() {
          _isServiceRunning = true;
          _mode = event['mode'] ?? 'work';
          _secondsRemaining = event['secondsRemaining'] ?? 0;
          _isPaused = event['isPaused'] ?? true;
          _workDurationSeconds = event['workDurationSeconds'] ?? (20 * 60);
          _restDurationSeconds = event['restDurationSeconds'] ?? 20;
        });
      }
    });

    // Fallback timer to check if service stopped unexpectedly
    _localUIUpdateTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      final running = await service.isRunning();
      if (_isStopping) {
        if (!running && mounted) {
          setState(() {
            _isStopping = false;
            _isServiceRunning = false;
          });
        }
        return;
      }

      // We believed the service was running but it is gone. If the isolate
      // never cleared its 'is_running' sentinel, this was an unexpected OS
      // kill (e.g. the Android 15 dataSync 6h foreground-service timeout)
      // rather than an intentional stop — restart and resume saved progress.
      //
      // The guard is claimed synchronously, before any await: this callback
      // fires every 2s, and awaiting first would let a second tick slip past
      // the check and launch a duplicate service.
      if (!running && _isServiceRunning && !_isStarting) {
        final lastAttempt = _lastRestartAttempt;
        if (lastAttempt != null &&
            DateTime.now().difference(lastAttempt) < _restartBackoff) {
          return;
        }

        _isStarting = true;
        _lastRestartAttempt = DateTime.now();
        SharedPreferences? prefs;
        try {
          prefs = await SharedPreferences.getInstance();
          await prefs.reload();
          final killedUnexpectedly = prefs.getBool('is_running') ?? false;
          if (!killedUnexpectedly) {
            _lastRestartAttempt = null;
          } else {
            await prefs.setBool('pending_start', true);
            await prefs.setBool('resume_session', true);
            // startService reports failure by returning false, not by throwing.
            final restarted = await service.startService();
            if (!restarted) {
              throw StateError('startService() returned false');
            }
            return;
          }
        } catch (error) {
          // Leave no half-armed state behind: the flags would otherwise make
          // the next successful start resume a session the user can no longer
          // see. A failure reading preferences lands here too.
          debugPrint('Failed to restart background service: $error');
          await prefs?.setBool('pending_start', false);
          await prefs?.setBool('resume_session', false);
          if (mounted) {
            setState(() {
              _isServiceRunning = false;
              _isPaused = true;
            });
          }
          return;
        } finally {
          _isStarting = false;
        }
      }

      if (running != _isServiceRunning && mounted) {
        setState(() {
          _isServiceRunning = running;
          if (!running) {
            _isPaused = true;
            _mode = 'work';
            _loadLocalSettings();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _serviceSubscription?.cancel();
    _localUIUpdateTimer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _toggleTimer() async {
    final service = FlutterBackgroundService();
    final running = await service.isRunning();

    if (!running) {
      // Guard against double taps while the service is spinning up.
      if (_isStarting) return;
      _isStarting = true;

      // Everything after the guard runs inside the try so that a failure
      // anywhere — including the preference reads — still releases _isStarting;
      // leaking it would wedge the start button for the rest of the session.
      SharedPreferences? prefs;
      try {
        // Set a flag so the background isolate auto-starts counting as soon
        // as it is ready. This is the single source of truth for the initial
        // start — no separate invoke('start') is needed (and sending one after
        // a delay would race with a pause tapped during the spin-up window).
        prefs = await SharedPreferences.getInstance();
        await prefs.setBool('pending_start', true);

        if (mounted) {
          setState(() {
            _isStopping = false;
            _isServiceRunning = true;
            _isPaused = false;
          });
        }

        // startService reports failure by returning false, not by throwing.
        final started = await service.startService();
        if (!started) {
          throw StateError('startService() returned false');
        }
      } catch (error) {
        debugPrint('Failed to start background service: $error');
        await prefs?.setBool('pending_start', false);
        if (mounted) {
          setState(() {
            _isServiceRunning = false;
            _isPaused = true;
          });
        }
      } finally {
        _isStarting = false;
      }
    } else {
      if (_isPaused) {
        service.invoke('start');
      } else {
        service.invoke('pause');
      }
    }
  }

  void _resetTimer() {
    final service = FlutterBackgroundService();
    service.invoke('reset');
    if (!_isServiceRunning) {
      setState(() {
        _secondsRemaining = _workDurationSeconds;
        _mode = 'work';
        _isPaused = true;
      });
    }
  }

  void _stopTimer() {
    final service = FlutterBackgroundService();
    service.invoke('stop');
    setState(() {
      _isStopping = true;
      _isServiceRunning = false;
      _isPaused = true;
      _mode = 'work';
      _loadLocalSettings();
    });
  }

  String _formatTime(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  double _getProgress() {
    final int total = _mode == 'work' ? _workDurationSeconds : _restDurationSeconds;
    if (total == 0) return 0;
    return (_secondsRemaining / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final double progress = _getProgress();
    final bool isWorkMode = _mode == 'work';
    
    // Choose theme colors based on state
    final Color progressColor = isWorkMode ? colorScheme.primary : colorScheme.secondary;
    final Color cardColor = isWorkMode 
        ? colorScheme.primaryContainer.withValues(alpha: 0.3) 
        : colorScheme.secondaryContainer.withValues(alpha: 0.3);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Action Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)!.appTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => SettingsScreen(
                            settingsService: widget.settingsService,
                            onThemeChanged: widget.onThemeChanged,
                            onLanguageChanged: () {
                              widget.onLanguageChanged();
                              final service = FlutterBackgroundService();
                              service.invoke('update_language');
                            },
                            onDurationsChanged: () {
                              _loadLocalSettings();
                              final service = FlutterBackgroundService();
                              service.invoke('update_durations');
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const Spacer(),

              // Mode Info Card
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: progressColor.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isWorkMode ? Icons.laptop_mac : Icons.remove_red_eye_outlined,
                        color: progressColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isWorkMode
                            ? AppLocalizations.of(context)!.focusSession
                            : AppLocalizations.of(context)!.eyeRestBreak,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: progressColor,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // Interactive Progress Ring & Countdown Timer
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer soft glow ring
                    Container(
                      width: 290,
                      height: 290,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: progressColor.withValues(alpha: 0.08),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    // Background Track Ring
                    SizedBox(
                      width: 270,
                      height: 270,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 12,
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      ),
                    ),
                    // Active Progress Ring
                    SizedBox(
                      width: 270,
                      height: 270,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 12,
                        strokeCap: StrokeCap.round,
                        color: progressColor,
                      ),
                    ),
                    // Content inside Ring
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatTime(_secondsRemaining),
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.w300,
                            color: colorScheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isWorkMode
                              ? AppLocalizations.of(context)!.untilNextBreak
                              : AppLocalizations.of(context)!.lookAway20Feet,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Relax instructions during break
              if (!isWorkMode)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      AppLocalizations.of(context)!.relaxInstructions,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.secondary,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(height: 44), // Maintain spacing

              const Spacer(),

              // Control Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Reset Button
                  OutlinedButton(
                    onPressed: _resetTimer,
                    style: OutlinedButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(16),
                      side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
                    ),
                    child: Icon(Icons.refresh, color: colorScheme.onSurface),
                  ),

                  // Play/Pause Floating Action Button
                  ElevatedButton(
                    onPressed: _toggleTimer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: progressColor,
                      foregroundColor: isWorkMode ? colorScheme.onPrimary : colorScheme.onSecondary,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(24),
                      elevation: 6,
                      shadowColor: progressColor.withValues(alpha: 0.4),
                    ),
                    child: Icon(
                      (!_isServiceRunning || _isPaused) ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 36,
                    ),
                  ),

                  // Stop Button
                  OutlinedButton(
                    onPressed: _isServiceRunning ? _stopTimer : null,
                    style: OutlinedButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(16),
                      side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
                    ),
                    child: Icon(
                      Icons.stop,
                      color: _isServiceRunning 
                          ? colorScheme.error 
                          : colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
