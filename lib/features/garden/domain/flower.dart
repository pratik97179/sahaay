import '../../reminders/domain/calendar.dart';
import '../../reminders/domain/day_reminders.dart';
import '../../reminders/domain/reminder.dart';

/// How far a day's flower has opened. Nothing in the garden wilts: a bulb
/// is only resting.
enum Flower { bulb, low, medium, full }

/// [day]'s flower: how many of its reminders are printed, out of the ones
/// not paused. `null` when the day has none: no flower is planted.
///
/// None printed is a bulb, some a low bloom, half or more a medium bloom,
/// all of them a full bloom.
Flower? flowerOn(
  LocalDate day,
  Iterable<Reminder> reminders,
  Set<String> printedReminderIds,
) {
  final counted = [
    for (final r in remindersOn(day, reminders))
      if (!r.isPaused) r.id,
  ];
  if (counted.isEmpty) return null;
  final printed = counted.where(printedReminderIds.contains).length;
  if (printed == 0) return Flower.bulb;
  if (printed == counted.length) return Flower.full;
  return printed * 2 >= counted.length ? Flower.medium : Flower.low;
}

/// One day of the garden as it is kept.
final class GardenDay {
  const GardenDay(this.day, this.flower);

  final LocalDate day;

  /// `null` when the day had no reminders.
  final Flower? flower;
}
