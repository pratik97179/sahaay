import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/database/app_database.dart';
import '../core/database/database_provider.dart';
import '../features/medicines/domain/medicine.dart';
import '../features/reminders/data/reminder_row_mapper.dart';
import '../features/reminders/domain/calendar.dart';
import '../features/reminders/domain/day_reminders.dart';
import '../features/reminders/domain/recurrence.dart';
import '../features/reminders/domain/reminder.dart';
import '../features/reminders/domain/reminder_schedule.dart';
import 'demo_photos.dart';

// Photos (Wikimedia Commons):
// metformin     File:Metformin 500mg Tablets.jpg              public domain
// amlodipine    File:Apo-amlo 5 mg tbl.jpg                    CC BY-SA 4.0
// atorvastatin  File:Sortis 40 mg tbl.jpg                     CC BY-SA 4.0
// levothyroxine File:Levothyroxine 25mcg Tablets.jpg          public domain
// insulin       File:Green insulin pen (Insulatard insulin).jpg CC BY-SA 4.0
// pantoprazole  File:Pantoprazole 20mg.jpg                    public domain
// azithromycin  File:Zithromax (Azithromycin) tablets.jpg     CC BY-SA 4.0
// b12           File:SampleCyanocobalaminn.jpg                CC BY-SA 3.0

/// Fills an empty database with demo medicines, reminders and prints, dated
/// from the day it first runs: last month and this month so far.
///
/// Demo build only. The prints stand in for ones a person would have made.
Future<void> seedDemoData(
  ProviderContainer container,
  Directory documents,
) async {
  final db = container.read(appDatabaseProvider);
  final hasData = await db.select(db.medicines).get().then((r) => r.isNotEmpty);
  if (hasData) return;

  final now = DateTime.now();
  final today = LocalDate.fromDateTime(now);
  final nowTime = LocalDateTime.fromDateTime(now);
  final since = DateTime(now.year, now.month - 1, 1);
  final start = LocalDate.fromDateTime(since);
  LocalDate daysAgo(int n) =>
      LocalDate.fromDateTime(DateTime(now.year, now.month, now.day - n));

  final photoDir = Directory(p.join(documents.path, 'medicine_photos'));
  await photoDir.create(recursive: true);

  final medicines = <(String, String?, MedicineForm, String)>[
    ('metformin', 'Metformin 500 mg', MedicineForm.oral, 'metformin'),
    ('amlodipine', 'Amlodipine 5 mg', MedicineForm.oral, 'amlodipine'),
    ('atorvastatin', 'Atorvastatin 40 mg', MedicineForm.oral, 'atorvastatin'),
    ('thyroxine', 'Levothyroxine 25 mcg', MedicineForm.oral, 'levothyroxine'),
    ('insulin', 'Insulatard', MedicineForm.injectable, 'insulin'),
    ('pantoprazole', 'Pantoprazole 20 mg', MedicineForm.oral, 'pantoprazole'),
    ('azithromycin', 'Azithromycin 500 mg', MedicineForm.oral, 'azithromycin'),
    ('b12', 'Vitamin B12 injection', MedicineForm.injectable, 'b12'),
  ];

  Reminder daily(
    String id,
    String medicineId,
    int h,
    int m, {
    String? quantity,
    String? instruction,
    LocalDate? from,
    LocalDate? to,
    bool paused = false,
  }) => Reminder(
    id: id,
    medicineId: medicineId,
    schedule: ReminderSchedule(
      time: LocalTime(h, m),
      recurrence: DailyRecurrence(),
      startDate: from ?? start,
      endDate: to,
    ),
    quantity: quantity,
    instruction: instruction,
    isPaused: paused,
  );

  final reminders = [
    daily(
      'thyroxine-am',
      'thyroxine',
      6,
      30,
      quantity: '1 tablet',
      instruction: 'Empty stomach, with water',
    ),
    daily(
      'pantoprazole-am',
      'pantoprazole',
      7,
      30,
      quantity: '1 tablet',
      instruction: 'Before breakfast',
      paused: true,
    ),
    daily(
      'metformin-am',
      'metformin',
      8,
      30,
      quantity: '1 tablet',
      instruction: 'After breakfast',
    ),
    daily('amlodipine-am', 'amlodipine', 9, 0, quantity: '1 tablet'),
    daily(
      'azithromycin',
      'azithromycin',
      10,
      0,
      quantity: '1 tablet',
      from: daysAgo(12),
      to: daysAgo(10),
    ),
    Reminder(
      id: 'b12-sunday',
      medicineId: 'b12',
      schedule: ReminderSchedule(
        time: LocalTime(11, 0),
        recurrence: WeeklyRecurrence(weekdays: {DateTime.sunday}),
        startDate: start,
      ),
      quantity: '1 ml',
      instruction: 'At the clinic',
    ),
    daily(
      'metformin-pm',
      'metformin',
      20,
      30,
      quantity: '1 tablet',
      instruction: 'After dinner',
    ),
    daily(
      'atorvastatin-pm',
      'atorvastatin',
      21,
      30,
      quantity: '1 tablet',
      instruction: 'At bedtime',
    ),
    daily(
      'insulin-pm',
      'insulin',
      22,
      0,
      quantity: '10 units',
      instruction: 'Thigh or belly, change the spot',
    ),
  ];

  // Pantoprazole was paused ten days into last month.
  final pausedFrom = LocalDate(start.year, start.month, 10);
  final random = Random(7);

  await db.transaction(() async {
    for (final (i, (id, name, form, photo)) in medicines.indexed) {
      final key = 'demo-$photo.jpg';
      await File(p.join(photoDir.path, key))
          .writeAsBytes(base64Decode(demoPhotos[photo]!));
      await db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              id: id,
              name: Value(name),
              form: form,
              photoKey: key,
              createdAt: since.add(Duration(minutes: i)),
            ),
          );
    }
    for (final (i, reminder) in reminders.indexed) {
      await db
          .into(db.reminders)
          .insert(
            ReminderRowMapper.toCompanion(
              reminder,
              createdAt: since.add(Duration(minutes: 30 + i)),
            ),
          );
    }

    for (var day = start; !day.isAfter(today); day = _next(day)) {
      for (final r in remindersOn(day, reminders)) {
        if (r.isPaused && !day.isBefore(pausedFrom)) continue;
        final due = LocalDateTime(day, r.schedule.time);
        if (day == today && nowTime.isBefore(due)) continue;
        // Now and then a dose goes without a print.
        if (day != today && random.nextInt(100) < 8) continue;
        final at = DateTime(
          day.year,
          day.month,
          day.day,
          r.schedule.time.hour,
          r.schedule.time.minute,
        ).add(Duration(minutes: random.nextInt(45) - 10));
        await db
            .into(db.prints)
            .insert(
              PrintsCompanion.insert(
                reminderId: r.id,
                day: day.toString(),
                madeAt: at.isAfter(now) ? now : at,
              ),
            );
      }
    }
  });
}

LocalDate _next(LocalDate day) =>
    LocalDate.fromDateTime(DateTime(day.year, day.month, day.day + 1));
