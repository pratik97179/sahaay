import 'notification_requests.dart';

/// An alarm ringing on the device now.
final class RingingAlarm {
  const RingingAlarm({required this.id, required this.reminderId});

  /// The [NotificationRequest.id] it was scheduled with.
  final int id;
  final String reminderId;
}

/// The device's notification service, as the app needs it. The plugin sits
/// behind this so the scheduling rules stay testable without one.
abstract interface class NotificationScheduler {
  /// Replaces every pending reminder notification and alarm with
  /// [requests]. One already showing or ringing is left alone.
  Future<void> replaceAll(List<NotificationRequest> requests);

  /// Asks the person to allow notifications. With [exactTiming], on Android
  /// it also asks to time them exactly; with [alarms], to show a ringing
  /// alarm over the lock screen. A refusal is accepted quietly.
  Future<void> requestPermission({
    required bool exactTiming,
    required bool alarms,
  });

  /// The reminder whose notification opened the app, if one did.
  Future<String?> launchReminderId();

  /// The reminder of each notification the person taps while the app runs.
  Stream<String> get taps;

  /// An alarm ringing now, if there is one.
  Future<RingingAlarm?> ringingAlarm();

  /// Silences [alarm]. It may also take the alarm's later rings off the
  /// pending ones, so the reminders are synced again afterwards.
  Future<void> stopAlarm(RingingAlarm alarm);
}
