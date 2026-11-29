import '../../reminders/domain/calendar.dart';
import '../../reminders/domain/reminder.dart';

/// How early before its time a reminder can be printed.
const printWindowBefore = Duration(minutes: 30);

/// Whether [reminder] can be printed for [day] at [now]: only today, never
/// while paused, from [printWindowBefore] before its time until the day
/// ends.
bool canPrint(Reminder reminder, LocalDate day, LocalDateTime now) {
  if (reminder.isPaused || day != now.date) return false;
  final opens =
      reminder.schedule.time.minutesSinceMidnight - printWindowBefore.inMinutes;
  return now.time.minutesSinceMidnight >= opens;
}
