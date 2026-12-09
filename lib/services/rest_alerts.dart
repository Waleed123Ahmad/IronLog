import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../l10n/l10n.dart';

const _actionPort = 'ironlog_rest_actions';
const _alertId = 1, _liveId = 2;

const _darwin = DarwinInitializationSettings(
  requestAlertPermission: false,
  requestSoundPermission: false,
  requestBadgePermission: false,
);
const _initSettings = InitializationSettings(
  android: AndroidInitializationSettings('@drawable/ic_stat_ironlog'),
  iOS: _darwin,
  macOS: _darwin,
);

/// Buttons on the lock-screen countdown run in a background isolate. Pass the
/// tap on to the app if it is running; if Android has closed the app there's
/// no in-app timer left to change, so "Skip" just clears the alert.
@pragma('vm:entry-point')
void restActionInBackground(NotificationResponse r) {
  final port = IsolateNameServer.lookupPortByName(_actionPort);
  if (port != null) {
    port.send(r.actionId);
  } else if (r.actionId == 'skip') {
    final plugin = FlutterLocalNotificationsPlugin();
    plugin.initialize(settings: _initSettings).then((_) => plugin.cancelAll());
  }
}

/// Schedules a "rest over" notification so the phone buzzes when rest ends,
/// even with the screen locked or the app in the background.
///
/// Only Android, iOS and macOS show it; elsewhere this is a no-op and the
/// in-app timer (sound + vibration) does the job.
class RestAlerts {
  RestAlerts._();
  static final RestAlerts instance = RestAlerts._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  /// Whether Android lets the alert fire exactly on time. Listenable so the
  /// settings row updates when the user comes back from system Settings.
  final exact = ValueNotifier<bool>(false);
  bool get _exact => exact.value;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> init() async {
    if (!supported || _ready) return;
    try {
      _listenForActions();
      await _plugin.initialize(
        settings: _initSettings,
        onDidReceiveNotificationResponse: (r) => _handle(r.actionId),
        onDidReceiveBackgroundNotificationResponse: restActionInBackground,
      );
      _ready = true;
      await _refreshExact();
    } catch (e) {
      debugPrint('IronLog: notifications unavailable: $e');
    }
  }

  /// Called with 'minus', 'plus' or 'skip' when a lock-screen button is tapped.
  void Function(String action)? onAction;
  ReceivePort? _port;

  void _listenForActions() {
    _port?.close();
    final port = _port = ReceivePort();
    IsolateNameServer.removePortNameMapping(_actionPort);
    IsolateNameServer.registerPortWithName(port.sendPort, _actionPort);
    port.listen((m) => _handle(m as String?));
  }

  void _handle(String? action) {
    if (action != null && action.isNotEmpty) onAction?.call(action);
  }

  Future<void> _refreshExact() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    exact.value = android == null || (await android.canScheduleExactNotifications() ?? false);
  }

  /// Re-reads the exact-alarm permission (call when the app returns to the foreground).
  Future<void> refreshExact() async {
    if (_ready) await _refreshExact();
  }

  /// Asks for permission to notify (call when the first workout starts).
  Future<void> requestPermission() async {
    if (!_ready) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true);
      await _plugin
          .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true);
    } catch (e) {
      debugPrint('IronLog: permission request failed: $e');
    }
  }


  Future<void> requestExactAlarms() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.requestExactAlarmsPermission();
    await _refreshExact();
  }

  Future<void> schedule(Duration after, String body) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _alertId);
      await _showCountdown(after, body);
      await _refreshExact(); // the user may have allowed exact alarms in Settings since
      await _plugin.zonedSchedule(
        id: _alertId,
        scheduledDate: tz.TZDateTime.now(tz.UTC).add(after),
        title: t('Rest over'),
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'rest_timer',
            t('Rest timer'),
            channelDescription: t('Tells you when your rest between sets is over'),
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            icon: 'ic_stat_ironlog',
            color: Color(0xFFC8F169),
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
          macOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
        ),
        androidScheduleMode:
            _exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('IronLog: could not schedule rest alert: $e');
    }
  }

  /// Android: a silent, ongoing countdown on the lock screen and in the
  /// shade, with −15 s / +15 s / Skip. On Android 16 it is promoted to a Live
  /// Update chip in the status bar. It removes itself when rest ends, just as
  /// the "Rest over" alert fires.
  Future<void> _showCountdown(Duration after, String body) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final ends = DateTime.now().add(after);
    await _plugin.show(
      id: _liveId,
      title: t('Resting'),
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_live',
          t('Rest countdown'),
          channelDescription: t('Live rest countdown with quick buttons, on the lock screen'),
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: false,
          enableVibration: false,
          silent: true,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          requestPromotedOngoing: true,
          category: AndroidNotificationCategory.stopwatch,
          visibility: NotificationVisibility.public,
          icon: 'ic_stat_ironlog',
          color: const Color(0xFFC8F169),
          showWhen: true,
          when: ends.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          timeoutAfter: after.inMilliseconds,
          actions: [
            AndroidNotificationAction('minus', t('−15 s'), cancelNotification: false),
            AndroidNotificationAction('plus', t('+15 s'), cancelNotification: false),
            AndroidNotificationAction('skip', t('Skip'), cancelNotification: true),
          ],
        ),
      ),
    );
  }

  Future<void> cancel() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _alertId);
      await _plugin.cancel(id: _liveId);
    } catch (_) {}
  }
}
