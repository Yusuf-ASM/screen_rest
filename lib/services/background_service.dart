import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'settings_service.dart';

const String fgsChannelId = 'screen_rest_foreground';
const String alertChannelId = 'screen_rest_alerts';
const int notificationId = 888;
const int alertNotificationId = 999;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

const Map<String, Map<String, String>> _localizedNotificationStrings = {
  'en': {
    'fgs_channel_name': 'Active Timer',
    'fgs_channel_desc': 'Shows the active countdown timer.',
    'alert_channel_name': 'Timer Alerts',
    'alert_channel_desc': 'Notifies when it is time to rest or return to work.',
    'initial_title': 'Screen Rest Timer',
    'initial_content': 'Ready to start',
    'time_to_focus': 'Time to focus',
    'rest_break_in': 'Rest break in {}',
    'rest_break_active': 'Rest Break Active',
    'return_to_work_in': 'Return to work in {}',
    'paused': ' (Paused)',
    'close_app': 'Close App',
    'time_to_rest_title': 'Time to Rest!',
    'time_to_rest_body': 'Look away from the screen at something 20 feet (6 meters) away for 20 seconds.',
    'break_over_title': 'Break Over!',
    'break_over_body': 'Great job taking care of your eyes. Let\'s get back to work.',
  },
  'es': {
    'fgs_channel_name': 'Temporizador Activo',
    'fgs_channel_desc': 'Muestra el temporizador de cuenta regresiva activo.',
    'alert_channel_name': 'Alertas de Temporizador',
    'alert_channel_desc': 'Notifica cuando es hora de descansar o volver al trabajo.',
    'initial_title': 'Temporizador de Screen Rest',
    'initial_content': 'Listo para comenzar',
    'time_to_focus': 'Tiempo de concentrarse',
    'rest_break_in': 'Descanso en {}',
    'rest_break_active': 'Descanso Activo',
    'return_to_work_in': 'Volver al trabajo en {}',
    'paused': ' (Pausado)',
    'close_app': 'Cerrar App',
    'time_to_rest_title': '¡Hora de Descansar!',
    'time_to_rest_body': 'Mire a algo a 20 pies (6 metros) de distancia durante 20 segundos.',
    'break_over_title': '¡Descanso Terminado!',
    'break_over_body': 'Gran trabajo cuidando sus ojos. Volvamos al trabajo.',
  },
  'ar': {
    'fgs_channel_name': 'المؤقت النشط',
    'fgs_channel_desc': 'يعرض مؤقت العد التنازلي النشط.',
    'alert_channel_name': 'تنبيهات المؤقت',
    'alert_channel_desc': 'ينبهك عندما يحين وقت الراحة أو العودة للعمل.',
    'initial_title': 'مؤقت Screen Rest',
    'initial_content': 'جاهز للبدء',
    'time_to_focus': 'وقت التركيز',
    'rest_break_in': 'الاستراحة بعد {}',
    'rest_break_active': 'الاستراحة نشطة الآن',
    'return_to_work_in': 'العودة للعمل بعد {}',
    'paused': ' (متوقف مؤقتًا)',
    'close_app': 'إغلاق التطبيق',
    'time_to_rest_title': 'حان وقت الراحة!',
    'time_to_rest_body': 'انظر بعيدًا عن الشاشة إلى شيء يبعد 20 قدمًا (6 أمتار) لمدة 20 ثانية.',
    'break_over_title': 'انتهت الاستراحة!',
    'break_over_body': 'عمل رائع في العناية بعينيك. لنعد إلى العمل.',
  },
  'fr': {
    'fgs_channel_name': 'Minuteur Actif',
    'fgs_channel_desc': 'Affiche le compte à rebours actif.',
    'alert_channel_name': 'Alertes de Minuteur',
    'alert_channel_desc': 'Notifie lorsqu\'il est temps de se reposer ou de reprendre le travail.',
    'initial_title': 'Minuteur Screen Rest',
    'initial_content': 'Prêt à démarrer',
    'time_to_focus': 'Temps de concentration',
    'rest_break_in': 'Pause dans {}',
    'rest_break_active': 'Pause Active',
    'return_to_work_in': 'Retour au travail dans {}',
    'paused': ' (Suspendu)',
    'close_app': 'Fermer l\'application',
    'time_to_rest_title': 'C\'est l\'heure de se reposer !',
    'time_to_rest_body': 'Regardez un objet situé à 20 pieds (6 mètres) pendant 20 secondes.',
    'break_over_title': 'Fin de la pause !',
    'break_over_body': 'Bon travail pour vos yeux. Retournons au travail.',
  },
  'ja': {
    'fgs_channel_name': 'アクティブタイマー',
    'fgs_channel_desc': 'カウントダウンタイマーを表示します。',
    'alert_channel_name': 'タイマーアラート',
    'alert_channel_desc': '休憩時間や作業に戻る時間を通知します。',
    'initial_title': 'Screen Rest タイマー',
    'initial_content': '開始の準備ができました',
    'time_to_focus': '集中の時間',
    'rest_break_in': '休憩まであと {}',
    'rest_break_active': '休憩中',
    'return_to_work_in': '作業再開まであと {}',
    'paused': '（一時停止中）',
    'close_app': 'アプリを閉じる',
    'time_to_rest_title': '休憩の時間です！',
    'time_to_rest_body': '20フィート（約6メートル）先を20秒間見つめてください。',
    'break_over_title': '休憩終了！',
    'break_over_body': '目を休めることができました。作業に戻りましょう。',
  }
};

String _resolveLanguageCode(String code) {
  if (code == 'system') {
    try {
      final sysLocale = Platform.localeName.split('_')[0].toLowerCase();
      if (_localizedNotificationStrings.containsKey(sysLocale)) {
        return sysLocale;
      }
    } catch (_) {}
    return 'en';
  }
  return code;
}

String _t(String langCode, String key, [String? arg]) {
  final strings = _localizedNotificationStrings[langCode] ?? _localizedNotificationStrings['en']!;
  final template = strings[key] ?? _localizedNotificationStrings['en']![key] ?? '';
  if (arg != null) {
    return template.replaceAll('{}', arg);
  }
  return template;
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsService(prefs);
  final langCode = _resolveLanguageCode(settings.languageCode);

  // 1. Initialize notification channels for Android
  final AndroidNotificationChannel fgsChannel = AndroidNotificationChannel(
    fgsChannelId,
    _t(langCode, 'fgs_channel_name'),
    description: _t(langCode, 'fgs_channel_desc'),
    importance: Importance.low,
    showBadge: false,
    playSound: false,
    enableVibration: false,
  );

  final AndroidNotificationChannel alertChannel = AndroidNotificationChannel(
    alertChannelId,
    _t(langCode, 'alert_channel_name'),
    description: _t(langCode, 'alert_channel_desc'),
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(fgsChannel);

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(alertChannel);

  // Initialize notifications for iOS/Android
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('ic_eye');
  
  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  
  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      if (response.actionId == 'close_app') {
        final service = FlutterBackgroundService();
        service.invoke('stop');
      }
    },
    onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
  );

  // 2. Configure background service
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      // Stop the plugin's BootReceiver from launching the service on every
      // device reboot. This defaults to true, which is why the app was
      // starting itself in the background after a restart.
      autoStartOnBoot: false,
      isForegroundMode: true,
      notificationChannelId: fgsChannelId,
      initialNotificationTitle: _t(langCode, 'initial_title'),
      initialNotificationContent: _t(langCode, 'initial_content'),
      foregroundServiceNotificationId: notificationId,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  if (response.actionId == 'close_app') {
    final SendPort? sendPort = IsolateNameServer.lookupPortByName('background_service_port');
    sendPort?.send('stop');
  }
}

@pragma('vm:entry-point')
bool onIosBackground(ServiceInstance service) {
  WidgetsFlutterBinding.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  // Setup port for notification action communication
  final ReceivePort receivePort = ReceivePort();
  IsolateNameServer.removePortNameMapping('background_service_port');
  IsolateNameServer.registerPortWithName(receivePort.sendPort, 'background_service_port');

  receivePort.listen((message) {
    if (message == 'stop') {
      service.stopSelf();
    }
  });

  // Initialize notifications in this isolate
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('ic_eye');
  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      if (response.actionId == 'close_app') {
        service.stopSelf();
      }
    },
    onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
  );

  // Promote to foreground immediately — critical for release builds.
  // Without this the OS silently kills the service on Android 8+.
  // Awaited so the service is genuinely foreground before the first
  // notification/status is emitted at the end of onStart.
  if (service is AndroidServiceInstance) {
    await service.setAsForegroundService();
  }

  // Load preferences
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsService(prefs);

  int workDurationSeconds = settings.workDurationMinutes * 60;
  int restDurationSeconds = settings.restDurationSeconds;
  String languageCode = _resolveLanguageCode(settings.languageCode);

  String currentMode = 'work'; // 'work' or 'rest'
  int secondsRemaining = workDurationSeconds;
  bool isPaused = true;
  Timer? timer;

  // Absolute epoch-ms at which the current phase ends. While the timer is
  // running this is the source of truth for the countdown; secondsRemaining is
  // derived from it on every tick. Using wall-clock time keeps the countdown
  // accurate even when Timer.periodic ticks are dropped (doze / isolate
  // throttling). Only meaningful while !isPaused.
  int phaseEndMs = 0;
  int nowMs() => DateTime.now().millisecondsSinceEpoch;

  // Check if the UI requested a start before this isolate was ready.
  // This eliminates the race condition where invoke('start') arrives
  // before listeners are wired up and gets silently dropped.
  final bool pendingStart = prefs.getBool('pending_start') ?? false;
  final bool resumeSession = prefs.getBool('resume_session') ?? false;
  if (pendingStart) {
    await prefs.setBool('pending_start', false);
    if (resumeSession) {
      // Recovery restart after an unexpected OS kill (e.g. the Android 15
      // dataSync 6h foreground-service timeout). Resume the saved progress
      // instead of starting a fresh work session.
      await prefs.setBool('resume_session', false);
      currentMode = prefs.getString('saved_mode') ?? 'work';
      isPaused = prefs.getBool('saved_is_paused') ?? false;
      if (isPaused) {
        secondsRemaining = prefs.getInt('saved_seconds') ?? workDurationSeconds;
      } else {
        // Restore the absolute end time so the resumed countdown reflects the
        // real time that elapsed while the service was dead. The first tick()
        // reconciles any phase boundaries crossed in the meantime.
        phaseEndMs = prefs.getInt('saved_phase_end_ms') ??
            (nowMs() + workDurationSeconds * 1000);
        secondsRemaining = ((phaseEndMs - nowMs()) / 1000).ceil();
        if (secondsRemaining < 0) secondsRemaining = 0;
      }
    } else {
      isPaused = false;
    }
  }

  // Persist progress so the UI can detect an unexpected OS kill and resume.
  // 'is_running' stays true until an intentional stop clears it; an OS kill
  // never runs the stop handler, so a lingering true flag signals a crash.
  void persistSession() {
    prefs.setBool('is_running', true);
    prefs.setBool('saved_is_paused', isPaused);
    prefs.setString('saved_mode', currentMode);
    if (isPaused) {
      prefs.setInt('saved_seconds', secondsRemaining);
    } else {
      // While running, the absolute end time is what must survive a kill —
      // the frozen seconds would be stale by resume time.
      prefs.setInt('saved_phase_end_ms', phaseEndMs);
    }
  }

  void sendStatus() {
    persistSession();
    service.invoke('update', {
      'mode': currentMode,
      'secondsRemaining': secondsRemaining,
      'isPaused': isPaused,
      'workDurationSeconds': workDurationSeconds,
      'restDurationSeconds': restDurationSeconds,
    });
  }

  void updateNotification() async {
    if (service is AndroidServiceInstance) {
      final int mins = secondsRemaining ~/ 60;
      final int secs = secondsRemaining % 60;
      final String timeStr = '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

      String title = '';
      String content = '';

      if (currentMode == 'work') {
        title = _t(languageCode, 'time_to_focus');
        content = _t(languageCode, 'rest_break_in', timeStr);
      } else {
        title = _t(languageCode, 'rest_break_active');
        content = _t(languageCode, 'return_to_work_in', timeStr);
      }

      if (isPaused) {
        title += _t(languageCode, 'paused');
      }

      final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
        fgsChannelId,
        _t(languageCode, 'fgs_channel_name'),
        channelDescription: _t(languageCode, 'fgs_channel_desc'),
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        showWhen: false,
        onlyAlertOnce: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            'close_app',
            _t(languageCode, 'close_app'),
            cancelNotification: true,
          ),
        ],
      );

      final NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
      );

      await flutterLocalNotificationsPlugin.show(
        id: notificationId,
        title: title,
        body: content,
        notificationDetails: platformChannelSpecifics,
      );
    }
  }


  void triggerAlertNotification(String title, String body) async {
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      alertChannelId,
      _t(languageCode, 'alert_channel_name'),
      channelDescription: _t(languageCode, 'alert_channel_desc'),
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      playSound: true,
      enableVibration: true,
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin.show(
      id: alertNotificationId,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }

  void tick() {
    if (isPaused) return;

    final int now = nowMs();
    bool transitioned = false;
    // Advance through every phase boundary that has already passed in real
    // time. The loop handles long gaps (e.g. doze) crossing multiple phases
    // and lands on the correct current phase.
    //
    // IMPORTANT: We anchor the new phaseEndMs to `now` rather than adding to
    // the old phaseEndMs. Adding to the old value would cause any accumulated
    // Timer.periodic drift (ticks firing slightly late) to shorten the next
    // phase — e.g. a 20-minute work period with ~5ms/tick drift would steal
    // ~6 seconds from the subsequent rest period.
    while (now >= phaseEndMs) {
      if (currentMode == 'work') {
        currentMode = 'rest';
        phaseEndMs = now + restDurationSeconds * 1000;
      } else {
        currentMode = 'work';
        phaseEndMs = now + workDurationSeconds * 1000;
      }
      transitioned = true;
    }

    secondsRemaining = ((phaseEndMs - now) / 1000).ceil();
    if (secondsRemaining < 0) secondsRemaining = 0;

    if (transitioned) {
      // Fire a single alert for the phase actually entered — no spam even if
      // several boundaries elapsed while the device was asleep.
      if (currentMode == 'rest') {
        triggerAlertNotification(
          _t(languageCode, 'time_to_rest_title'),
          _t(languageCode, 'time_to_rest_body'),
        );
      } else {
        triggerAlertNotification(
          _t(languageCode, 'break_over_title'),
          _t(languageCode, 'break_over_body'),
        );
      }
    }

    updateNotification();
    sendStatus();
  }

  void startTimer() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) => tick());
  }

  // Handle incoming control actions from UI
  service.on('start').listen((event) {
    isPaused = false;
    // Anchor the end time to now + remaining so the countdown is measured
    // against the wall clock rather than tick count.
    phaseEndMs = nowMs() + secondsRemaining * 1000;
    startTimer();
    updateNotification();
    sendStatus();
  });

  service.on('pause').listen((event) {
    // Freeze the displayed remaining from the live anchor before pausing.
    secondsRemaining = ((phaseEndMs - nowMs()) / 1000).ceil();
    if (secondsRemaining < 0) secondsRemaining = 0;
    isPaused = true;
    updateNotification();
    sendStatus();
  });

  service.on('reset').listen((event) async {
    // Reload durations
    await prefs.reload();
    workDurationSeconds = settings.workDurationMinutes * 60;
    restDurationSeconds = settings.restDurationSeconds;

    currentMode = 'work';
    secondsRemaining = workDurationSeconds;
    isPaused = true;
    updateNotification();
    sendStatus();
  });

  service.on('update_durations').listen((event) async {
    await prefs.reload();
    workDurationSeconds = settings.workDurationMinutes * 60;
    restDurationSeconds = settings.restDurationSeconds;
    
    // If currently running, reset/adjust remaining time if needed
    // For simplicity, reset the remaining time to new durations
    if (currentMode == 'work') {
      secondsRemaining = workDurationSeconds;
    } else {
      secondsRemaining = restDurationSeconds;
    }
    if (!isPaused) {
      phaseEndMs = nowMs() + secondsRemaining * 1000;
    }
    updateNotification();
    sendStatus();
  });

  service.on('update_language').listen((event) async {
    await prefs.reload();
    languageCode = _resolveLanguageCode(settings.languageCode);
    updateNotification();
    sendStatus();
  });

  service.on('stop').listen((event) async {
    timer?.cancel();
    // Clear the sentinel before stopping so the UI treats this as an
    // intentional stop and does not auto-restart the service.
    await prefs.setBool('is_running', false);
    service.stopSelf();
  });

  service.on('get_status').listen((event) {
    sendStatus();
  });

  // If pending_start was set, kick off the timer immediately.
  if (!isPaused) {
    // Anchor the end time for a fresh start; a resumed session already
    // restored phaseEndMs from the saved timestamp above.
    if (phaseEndMs == 0) {
      phaseEndMs = nowMs() + secondsRemaining * 1000;
    }
    startTimer();
  }

  // Send initial status so the UI reflects the current state.
  updateNotification();
  sendStatus();
}
