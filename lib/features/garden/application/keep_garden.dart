import '../../prints/domain/print_repository.dart';
import '../../reminders/domain/calendar.dart';
import '../../reminders/domain/reminder.dart';
import '../domain/flower.dart';
import '../domain/garden_repository.dart';

/// Keeps the garden in step with the reminders and the prints: today's
/// flower as it is now, and each earlier day that isn't kept yet, from the
/// day after the last kept one (or the first of the month, when that is
/// later), so the end of a month the app wasn't opened on is kept too. An earlier day already kept never changes, so pausing, editing or
/// deleting a reminder later leaves its flower as it was.
final class KeepGarden {
  KeepGarden({required this._garden, required this._prints});

  final GardenRepository _garden;
  final PrintRepository _prints;

  Future<void> call({
    required LocalDate today,
    required List<Reminder> reminders,
  }) async {
    final last = await _garden.lastKept();
    var first = LocalDate(today.year, today.month, 1);
    if (last != null && last.addDays(1).isBefore(first)) {
      first = last.addDays(1);
    }
    final printed = <LocalDate, Set<String>>{};
    for (final p in await _prints.watchBetween(first, today).first) {
      (printed[p.day] ??= {}).add(p.reminderId);
    }
    GardenDay on(LocalDate day) =>
        GardenDay(day, flowerOn(day, reminders, printed[day] ?? const {}));
    await _garden.keepMissing([
      for (var d = first; d.isBefore(today); d = d.addDays(1)) on(d),
    ]);
    await _garden.keepToday(on(today));
  }
}
