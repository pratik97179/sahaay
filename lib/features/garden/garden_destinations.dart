// The garden feature's screens, for anyone to open (docs/architecture.md,
// Navigation).
import '../../core/navigation/destination.dart';
import '../reminders/domain/calendar.dart';

/// This month's garden.
final class GardenDestination extends Destination {
  const GardenDestination();
}

/// The gardens of earlier months, opened from the garden.
final class GardensDestination extends Destination {
  const GardensDestination();
}

/// An earlier month's garden, opened from the gardens.
final class PastGardenDestination extends Destination {
  const PastGardenDestination(this.month);

  /// The month's first day.
  final LocalDate month;
}
