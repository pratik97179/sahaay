import '../../reminders/domain/calendar.dart';
import 'flower.dart';

/// Persistence contract for the garden's kept days.
abstract interface class GardenRepository {
  /// The kept days from [from] to [to], inclusive.
  Stream<List<GardenDay>> watchBetween(LocalDate from, LocalDate to);

  /// The latest kept day, or `null` when nothing is kept yet.
  Future<LocalDate?> lastKept();

  /// Keeps each of [days] that isn't kept yet; a kept day never changes.
  Future<void> keepMissing(List<GardenDay> days);

  /// Keeps [day], replacing what was kept for it: only for today, while
  /// the day is still going.
  Future<void> keepToday(GardenDay day);
}
