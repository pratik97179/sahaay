// The notifications feature's screens, for anyone to open
// (docs/architecture.md, Navigation).
import '../../core/navigation/destination.dart';

/// A reminder ringing as an alarm, with the way to stop it.
final class AlarmDestination extends Destination {
  const AlarmDestination({required this.alarmId, required this.reminderId});
  final int alarmId;
  final String reminderId;
}
