import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../application/notification_requests.dart';
import '../application/notification_scheduler.dart';
import '../domain/notification_plan.dart';

/// [NotificationScheduler] on `flutter_local_notifications`, in the
/// device's own time zone. On iOS 26 and later, reminders that ring go to
/// AlarmKit instead, through the app's `sahaay/alarms` channel.
final class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler._(this._plugin, {required this._alarmKit});

  final FlutterLocalNotificationsPlugin _plugin;

  static const _alarms = MethodChannel('sahaay/alarms');

  /// Whether AlarmKit rings this device's alarms.
  final bool _alarmKit;
  // Lives as long as the app; never closed.
  // ignore: close_sinks
  final _taps = StreamController<String>.broadcast();

  /// Sets up time zones and the plugin. Permission is not asked here.
  static Future<LocalNotificationScheduler> create() async {
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));

    final scheduler = LocalNotificationScheduler._(
      FlutterLocalNotificationsPlugin(),
      alarmKit:
          defaultTargetPlatform == TargetPlatform.iOS &&
          (await _alarms.invokeMethod<bool>('available') ?? false),
    );
    await scheduler._plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = response.payload;
        if (id != null && id.isNotEmpty) scheduler._taps.add(id);
      },
      // The alarm's stop button silences it natively; nothing to run here.
      onDidReceiveBackgroundNotificationResponse: _stoppedInBackground,
    );
    return scheduler;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Your medicine reminders.',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _alarmChannel = 'alarms';

  /// Rings with the phone's alarm sound, on the alarm volume, over and over
  /// until stopped, and fills the lock screen.
  static final _alarm = NotificationDetails(
    android: AndroidNotificationDetails(
      _alarmChannel,
      'Alarms',
      channelDescription: 'Medicine reminders that ring until you stop them.',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: const UriAndroidNotificationSound(
        'content://settings/system/alarm_alert',
      ),
      // FLAG_INSISTENT: the sound repeats until the alarm is stopped.
      additionalFlags: Int32List.fromList([4]),
      ongoing: true,
      autoCancel: false,
      visibility: NotificationVisibility.public,
      actions: const [AndroidNotificationAction('stop', 'Stop')],
    ),
    iOS: const DarwinNotificationDetails(
      interruptionLevel: InterruptionLevel.timeSensitive,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> replaceAll(List<NotificationRequest> requests) async {
    await _plugin.cancelAllPendingNotifications();
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    if (_alarmKit) {
      await _alarms.invokeMethod('replaceAll', [
        for (final r in requests)
          if (r.rings) _alarmKitAlarm(r),
      ]);
    }
    for (final r in requests) {
      if (_alarmKit && r.rings) continue;
      final at = r.at;
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        payload: r.reminderId,
        scheduledDate: tz.TZDateTime(
          tz.local,
          at.date.year,
          at.date.month,
          at.date.day,
          at.time.hour,
          at.time.minute,
        ),
        notificationDetails: r.rings ? _alarm : _details,
        androidScheduleMode: mode,
        matchDateTimeComponents: switch (r.repeat) {
          null => null,
          NotificationRepeat.daily => DateTimeComponents.time,
          NotificationRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
          NotificationRepeat.monthly => DateTimeComponents.dayOfMonthAndTime,
          NotificationRepeat.yearly => DateTimeComponents.dateAndTime,
        },
      );
    }
  }

  @override
  Future<void> requestPermission({
    required bool exactTiming,
    required bool alarms,
  }) async {
    final android = _android;
    if (android != null) {
      await android.requestNotificationsPermission();
      if (exactTiming &&
          !(await android.canScheduleExactNotifications() ?? true)) {
        await android.requestExactAlarmsPermission();
      }
      if (alarms) await android.requestFullScreenIntentPermission();
      return;
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    if (alarms && _alarmKit) await _alarms.invokeMethod('authorize');
  }

  /// [r] as AlarmKit takes it: every day and every week repeat on their
  /// weekdays; anything else rings once, at [NotificationRequest.at], and is
  /// scheduled again at the next sync.
  static Map<String, Object> _alarmKitAlarm(NotificationRequest r) => {
    'title': r.title,
    'hour': r.at.time.hour,
    'minute': r.at.time.minute,
    ...switch (r.repeat) {
      NotificationRepeat.daily => {
        'weekdays': const [1, 2, 3, 4, 5, 6, 7],
      },
      NotificationRepeat.weekly => {
        'weekdays': [r.at.date.weekday],
      },
      _ => {
        'year': r.at.date.year,
        'month': r.at.date.month,
        'day': r.at.date.day,
      },
    },
  };

  @override
  Future<String?> launchReminderId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final id = details.notificationResponse?.payload;
    return id == null || id.isEmpty ? null : id;
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<RingingAlarm?> ringingAlarm() async {
    final active = await _android?.getActiveNotifications() ?? const [];
    for (final n in active) {
      final id = n.id;
      final reminderId = n.payload;
      if (n.channelId == _alarmChannel &&
          id != null &&
          reminderId != null &&
          reminderId.isNotEmpty) {
        return RingingAlarm(id: id, reminderId: reminderId);
      }
    }
    return null;
  }

  @override
  Future<void> stopAlarm(RingingAlarm alarm) => _plugin.cancel(id: alarm.id);
}

@pragma('vm:entry-point')
void _stoppedInBackground(NotificationResponse response) {}
