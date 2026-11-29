import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_provider.dart';
import '../../core/time/clock.dart';
import '../prints/prints_providers.dart';
import '../reminders/domain/calendar.dart';
import '../reminders/reminders_providers.dart';
import 'application/keep_garden.dart';
import 'data/drift_garden_repository.dart';
import 'domain/flower.dart';
import 'domain/garden_repository.dart';

final gardenRepositoryProvider = Provider<GardenRepository>(
  (ref) => DriftGardenRepository(ref.watch(appDatabaseProvider)),
);

final keepGardenProvider = Provider<KeepGarden>(
  (ref) => KeepGarden(
    garden: ref.watch(gardenRepositoryProvider),
    prints: ref.watch(printRepositoryProvider),
  ),
);

/// Watched by the app for as long as it runs: every change to the
/// reminders or to today's prints keeps the garden again. Invalidating it
/// starts over from the current day, such as when the app comes back to
/// the foreground.
final gardenInStepProvider = Provider<void>((ref) {
  final today = LocalDateTime.fromDateTime(ref.read(clockProvider)()).date;
  // One keep at a time, in order, so an older one never lands last.
  var queue = Future<void>.value();
  void keep() {
    final reminders = ref.read(allRemindersProvider).value;
    if (reminders == null) return;
    final keepGarden = ref.read(keepGardenProvider);
    queue = queue
        .then((_) => keepGarden(today: today, reminders: reminders))
        // A failed keep is reported; the next change keeps again.
        .catchError(Zone.current.handleUncaughtError);
  }

  ref.listen(allRemindersProvider, (_, _) => keep(), fireImmediately: true);
  ref.listen(dayPrintsProvider(today), (_, _) => keep());
});

/// A month's kept days, by day of the month; [month] is its first day.
typedef KeptMonth = ({LocalDate month, Map<int, Flower?> days});

/// The gardens of the months before this one that have at least one
/// flower, newest first.
final pastGardensProvider = StreamProvider.autoDispose<List<KeptMonth>>((ref) {
  final today = LocalDateTime.fromDateTime(ref.watch(clockProvider)()).date;
  final end = LocalDate(today.year, today.month, 1).addDays(-1);
  return ref
      .watch(gardenRepositoryProvider)
      .watchBetween(LocalDate(1, 1, 1), end)
      .map((kept) {
        final months = <LocalDate, Map<int, Flower?>>{};
        for (final d in kept) {
          final first = LocalDate(d.day.year, d.day.month, 1);
          (months[first] ??= {})[d.day.day] = d.flower;
        }
        return [
          for (final MapEntry(key: month, value: days) in months.entries)
            if (days.values.any((f) => f != null)) (month: month, days: days),
        ]..sort((a, b) => b.month.compareTo(a.month));
      });
});

/// How many flowers have been planted, every state counted alike, and the
/// year of the first; `null` before the first.
final plantedProvider = StreamProvider.autoDispose<({int count, int since})?>((
  ref,
) {
  final today = LocalDateTime.fromDateTime(ref.watch(clockProvider)()).date;
  return ref
      .watch(gardenRepositoryProvider)
      .watchBetween(LocalDate(1, 1, 1), today)
      .map((kept) {
        final planted = [
          for (final d in kept)
            if (d.flower != null) d.day,
        ];
        if (planted.isEmpty) return null;
        return (
          count: planted.length,
          since: planted.reduce((a, b) => a.isBefore(b) ? a : b).year,
        );
      });
});

/// The kept days of [anyDay]'s month, by day of the month.
final gardenMonthProvider = StreamProvider.autoDispose
    .family<Map<int, Flower?>, LocalDate>((ref, anyDay) {
      final first = LocalDate(anyDay.year, anyDay.month, 1);
      final last = LocalDate(
        anyDay.year,
        anyDay.month,
        LocalDate.daysInMonth(anyDay.year, anyDay.month),
      );
      return ref
          .watch(gardenRepositoryProvider)
          .watchBetween(first, last)
          .map((days) => {for (final d in days) d.day.day: d.flower});
    });
