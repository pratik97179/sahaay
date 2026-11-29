import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../core/database/app_database.dart';
import '../features/garden/domain/flower.dart';
import '../features/medicines/domain/medicine.dart';
import '../features/reminders/data/reminder_row_mapper.dart';
import '../features/reminders/domain/calendar.dart';
import '../features/reminders/domain/day_reminders.dart';
import '../features/reminders/domain/recurrence.dart';
import '../features/reminders/domain/reminder.dart';
import '../features/reminders/domain/reminder_schedule.dart';

/// Demo branch only: fills an empty database with about seven months of
/// someone's use, counted back from [now], so a fresh install looks lived
/// in. Medicines, reminders, the prints the person made and the garden's
/// kept days are written; today's flower is left to the app to keep.
/// Does nothing when any medicine is already there.
Future<void> seedDemo(
  AppDatabase db, {
  required Directory documents,
  required DateTime now,
}) async {
  final existing = await db.select(db.medicines).get();
  if (existing.isNotEmpty) return;

  final today = LocalDate.fromDateTime(now);
  final nowTime = LocalTime(now.hour, now.minute);
  // Same history on every install made the same day.
  final random = Random(today.hashCode);
  final photos = Directory(p.join(documents.path, 'medicine_photos'));
  await photos.create(recursive: true);

  final medicines = <_DemoMedicine>[
    _DemoMedicine('metformin', 'Metformin 500', 'metformin.jpg', 205, [
      _DemoReminder(
        'metformin-morning',
        LocalTime(8, 30),
        DailyRecurrence(),
        quantity: '1 tablet',
        instruction: 'After breakfast',
        keep: 0.93,
      ),
      _DemoReminder(
        'metformin-night',
        LocalTime(20, 30),
        DailyRecurrence(),
        quantity: '1 tablet',
        instruction: 'After dinner',
        keep: 0.84,
      ),
    ]),
    _DemoMedicine('vitamin-d', 'Vitamin D3 60K', 'vitamin-d.jpg', 190, [
      _DemoReminder(
        'vitamin-d-sunday',
        LocalTime(10, 0),
        WeeklyRecurrence(weekdays: {DateTime.sunday}),
        quantity: '1 capsule',
        instruction: 'With milk',
        keep: 0.9,
      ),
    ]),
    _DemoMedicine('b12', 'Vitamin B12', 'b12.jpg', 180, [
      _DemoReminder(
        'b12-monthly',
        LocalTime(11, 0),
        MonthlyRecurrence(days: {1, 15}),
        quantity: '1 tablet',
        keep: 0.95,
      ),
    ]),
    _DemoMedicine('amlodipine', 'Amlodipine 5', 'amlodipine.jpg', 170, [
      _DemoReminder(
        'amlodipine-morning',
        LocalTime(9, 0),
        DailyRecurrence(),
        quantity: '1 tablet',
        instruction: 'Same time every day',
        rings: true,
        keep: 0.9,
      ),
    ]),
    _DemoMedicine('calcium', 'Calcium + D3', 'calcium.jpg', 140, [
      _DemoReminder(
        'calcium-lunch',
        LocalTime(14, 0),
        DailyRecurrence(),
        quantity: '1 tablet',
        instruction: 'After lunch',
        pausedDaysAgo: 9,
        keep: 0.78,
      ),
    ]),
  ];

  // Reminders as they were on a day: the paused one counts until its pause.
  final active = <Reminder>[];
  final paused = <Reminder, LocalDate>{};
  final printedOn = <LocalDate, Set<String>>{};

  await db.transaction(() async {
    for (final m in medicines) {
      final bytes = await rootBundle.load('assets/demo/${m.photo}');
      await File(p.join(photos.path, m.photo))
          .writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      final start = today.addDays(-m.startedDaysAgo);
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              id: 'demo-${m.id}',
              name: Value(m.name),
              form: MedicineForm.oral,
              photoKey: m.photo,
              createdAt: _at(start, LocalTime(9, 12)),
            ),
          );
      for (final r in m.reminders) {
        final reminder = Reminder(
          id: 'demo-${r.id}',
          medicineId: 'demo-${m.id}',
          schedule: ReminderSchedule(
            time: r.time,
            recurrence: r.recurrence,
            startDate: start,
          ),
          quantity: r.quantity,
          instruction: r.instruction,
          rings: r.rings,
        );
        final pausedFrom = r.pausedDaysAgo == null
            ? null
            : today.addDays(-r.pausedDaysAgo!);
        await db
            .into(db.reminders)
            .insert(
              ReminderRowMapper.toCompanion(
                reminder.copyWith(isPaused: pausedFrom != null),
                createdAt: _at(start, LocalTime(9, 15)),
              ),
            );
        active.add(reminder);
        if (pausedFrom != null) paused[reminder] = pausedFrom;
      }
    }

    final keep = {
      for (final m in medicines)
        for (final r in m.reminders) 'demo-${r.id}': r.keep,
    };
    final first = today.addDays(
      -medicines.map((m) => m.startedDaysAgo).reduce(max),
    );
    for (var day = first; !day.isAfter(today); day = day.addDays(1)) {
      // Most days everything; some days a busy stretch; now and then a day
      // that got away.
      final mood = random.nextDouble();
      final scale = mood < 0.62
          ? 1.0
          : mood < 0.84
          ? 0.8
          : mood < 0.95
          ? 0.45
          : 0.0;
      final prints = <PrintsCompanion>[];
      for (final r in remindersOn(day, _asOn(day, active, paused))) {
        if (r.isPaused) continue;
        if (day == today &&
            r.schedule.time.minutesSinceMidnight + 20 >
                nowTime.minutesSinceMidnight) {
          continue;
        }
        if (scale < 1 && random.nextDouble() > keep[r.id]! * scale) continue;
        final late = random.nextInt(45) - 10;
        final made = _at(day, r.schedule.time).add(Duration(minutes: late));
        prints.add(
          PrintsCompanion.insert(
            reminderId: r.id,
            day: day.toString(),
            madeAt: made,
          ),
        );
        (printedOn[day] ??= {}).add(r.id);
      }
      await db.batch((b) => b.insertAll(db.prints, prints));
    }

    await db.batch(
      (b) => b.insertAll(db.gardenDays, [
        for (var day = first; day.isBefore(today); day = day.addDays(1))
          GardenDaysCompanion.insert(
            day: day.toString(),
            flower: Value(
              flowerOn(
                day,
                _asOn(day, active, paused),
                printedOn[day] ?? const {},
              ),
            ),
          ),
      ]),
    );
  });
}

List<Reminder> _asOn(
  LocalDate day,
  List<Reminder> reminders,
  Map<Reminder, LocalDate> paused,
) => [
  for (final r in reminders)
    r.copyWith(isPaused: paused[r] != null && !day.isBefore(paused[r]!)),
];

DateTime _at(LocalDate day, LocalTime time) =>
    DateTime(day.year, day.month, day.day, time.hour, time.minute);

final class _DemoMedicine {
  const _DemoMedicine(
    this.id,
    this.name,
    this.photo,
    this.startedDaysAgo,
    this.reminders,
  );

  final String id;
  final String name;
  final String photo;
  final int startedDaysAgo;
  final List<_DemoReminder> reminders;
}

final class _DemoReminder {
  const _DemoReminder(
    this.id,
    this.time,
    this.recurrence, {
    required this.keep,
    this.quantity,
    this.instruction,
    this.rings = false,
    this.pausedDaysAgo,
  });

  final String id;
  final LocalTime time;
  final Recurrence recurrence;

  /// How likely a print is on a day that isn't a full one.
  final double keep;
  final String? quantity;
  final String? instruction;
  final bool rings;
  final int? pausedDaysAgo;
}
