import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/garden/domain/flower.dart';
import '../../features/medicines/domain/medicine.dart';

part 'app_database.g.dart';

@DataClassName('MedicineRow')
class Medicines extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().nullable()();
  TextColumn get form => textEnum<MedicineForm>()();

  /// Storage key of the photo, relative to the photo directory.
  TextColumn get photoKey => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ReminderRow')
class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get medicineId =>
      text().references(Medicines, #id, onDelete: KeyAction.cascade)();
  IntColumn get timeMinutes => integer()();

  /// One of: once, daily, weekly, monthly, yearly.
  TextColumn get recurrenceType => text()();
  IntColumn get interval => integer().withDefault(const Constant(1))();

  /// Comma-separated ISO weekdays (weekly) or days of month (monthly).
  TextColumn get recurrenceDays => text().nullable()();
  IntColumn get yearlyMonth => integer().nullable()();
  IntColumn get yearlyDay => integer().nullable()();

  /// ISO dates (yyyy-MM-dd), stored without zone.
  TextColumn get startDate => text()();
  TextColumn get endDate => text().nullable()();
  TextColumn get quantity => text().nullable()();
  TextColumn get instruction => text().nullable()();
  BoolColumn get isPaused => boolean().withDefault(const Constant(false))();

  /// Rings as an alarm instead of a notification.
  BoolColumn get rings => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The person's own record that they took one reminder's dose on one day.
/// Made only by the person, and never removed except with its reminder.
@DataClassName('PrintRow')
class Prints extends Table {
  TextColumn get reminderId =>
      text().references(Reminders, #id, onDelete: KeyAction.cascade)();

  /// The day it is for, as an ISO date (yyyy-MM-dd).
  TextColumn get day => text()();

  /// When the person made it, as local wall-clock time.
  DateTimeColumn get madeAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {reminderId, day};
}

/// One day of the garden as it is kept. Today's is rewritten while the day
/// goes on; an earlier day's never changes.
@DataClassName('GardenDayRow')
class GardenDays extends Table {
  /// The day, as an ISO date (yyyy-MM-dd).
  TextColumn get day => text()();

  /// Its flower; `null` when the day had no reminders.
  TextColumn get flower => textEnum<Flower>().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {day};
}

@DriftDatabase(tables: [Medicines, Reminders, Prints, GardenDays])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Opens the on-device database.
  factory AppDatabase.local() => AppDatabase(driftDatabase(name: 'sahaay'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // 2: prints. Existing medicines and reminders are kept.
      if (from < 2) await m.createTable(prints);
      // 3: alarms. Existing reminders stay notifications.
      if (from < 3) await m.addColumn(reminders, reminders.rings);
      // 4: the garden's kept days.
      if (from < 4) await m.createTable(gardenDays);
    },
    beforeOpen: (details) async {
      // Required for ON DELETE CASCADE from medicines to reminders to prints.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
