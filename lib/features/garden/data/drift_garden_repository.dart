import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../reminders/domain/calendar.dart';
import '../domain/flower.dart';
import '../domain/garden_repository.dart';

final class DriftGardenRepository implements GardenRepository {
  DriftGardenRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<GardenDay>> watchBetween(LocalDate from, LocalDate to) =>
      // ISO dates sort as text, so a text range is a date range.
      (_db.select(_db.gardenDays)..where(
            (t) => t.day.isBetweenValues(from.toString(), to.toString()),
          ))
          .watch()
          .map(
            (rows) => [
              for (final row in rows)
                GardenDay(LocalDate.parse(row.day), row.flower),
            ],
          );

  @override
  Future<LocalDate?> lastKept() async {
    final row =
        await (_db.select(_db.gardenDays)
              ..orderBy([(t) => OrderingTerm.desc(t.day)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : LocalDate.parse(row.day);
  }

  @override
  Future<void> keepMissing(List<GardenDay> days) => _db.batch(
    (b) => b.insertAll(_db.gardenDays, [
      for (final d in days) _row(d),
    ], mode: InsertMode.insertOrIgnore),
  );

  @override
  Future<void> keepToday(GardenDay day) =>
      _db.into(_db.gardenDays).insertOnConflictUpdate(_row(day));

  static GardenDaysCompanion _row(GardenDay d) => GardenDaysCompanion.insert(
    day: d.day.toString(),
    flower: Value(d.flower),
  );
}
