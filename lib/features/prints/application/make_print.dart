import '../../reminders/domain/calendar.dart';
import '../../reminders/domain/reminder.dart';
import '../domain/print.dart';
import '../domain/print_repository.dart';
import '../domain/print_rules.dart';

/// Makes a print. Only the person's deliberate hold calls this; nothing
/// else creates a print, and nothing removes one.
final class MakePrint {
  MakePrint({required this._prints, required this._now});

  final PrintRepository _prints;
  final LocalDateTime Function() _now;

  /// Returns whether [reminder] is printed for [day] afterwards. A print
  /// already made stays as it is; a reminder that can't be printed now is
  /// left unprinted.
  Future<bool> call(Reminder reminder, LocalDate day) async {
    if (await _prints.find(reminder.id, day) != null) return true;
    final now = _now();
    if (!canPrint(reminder, day, now)) return false;
    await _prints.add(Print(reminderId: reminder.id, day: day, madeAt: now));
    return true;
  }
}
