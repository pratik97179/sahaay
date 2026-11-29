import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/navigation/navigation.dart';
import '../../medicines/domain/medicine.dart';
import '../../medicines/medicines_providers.dart';
import '../../medicines/presentation/medicine_labels.dart';
import '../../reminders/domain/reminder.dart';
import '../../reminders/reminders_providers.dart';
import '../application/notification_scheduler.dart';
import '../notifications_providers.dart';

/// A reminder ringing as an alarm: its time, its medicine, and a drawn stop
/// button. Stopping only silences it; it never makes a print.
class AlarmPage extends ConsumerWidget {
  const AlarmPage({required this.alarmId, required this.reminderId, super.key});

  final int alarmId;
  final String reminderId;

  Future<void> _stop(BuildContext context, WidgetRef ref) async {
    // Taken before the wait: the page may be gone by then.
    final navigator = AppNavigator.of(context);
    await ref.read(stopAlarmProvider)(
      RingingAlarm(id: alarmId, reminderId: reminderId),
    );
    navigator.back();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final light = DayLight.screen;
    final reminder = ref.watch(reminderProvider(reminderId)).value;
    final medicine = reminder == null
        ? null
        : ref.watch(medicineProvider(reminder.medicineId)).value;
    return Scaffold(
      backgroundColor: light.page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, box.maxHeight - 52),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BackLink('today'),
                    const SizedBox(height: 24),
                    if (reminder != null) _Time(reminder: reminder),
                    if (medicine != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        medicine.displayName,
                        style: figtree(24, FontWeight.w800, light.ink),
                      ),
                      const SizedBox(height: 20),
                      _Photo(medicine: medicine, maxHeight: box.maxHeight * .4),
                    ],
                    if (reminder != null) _Details(reminder: reminder),
                    const Spacer(),
                    const SizedBox(height: 28),
                    Center(child: _StopStamp(onTap: () => _stop(context, ref))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time({required this.reminder});
  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final t = reminder.schedule.time;
    return Text(
      clockText(context, t.hour, t.minute),
      style: figtree(
        64,
        FontWeight.w800,
        DayLight.screen.ink,
        letterSpacing: -2,
      ),
    );
  }
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.medicine, required this.maxHeight});
  final Medicine medicine;
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight),
    child: AspectRatio(
      aspectRatio: 4 / 3,
      child: Semantics(
        image: true,
        label: 'Photo of ${medicine.displayName}',
        child: MedPhoto(
          radius: 28,
          image: FileImage(
            ref.watch(medicinePhotoStorageProvider).resolve(medicine.photoPath),
          ),
        ),
      ),
    ),
  );
}

/// The amount and note exactly as entered, if there are any.
class _Details extends StatelessWidget {
  const _Details({required this.reminder});
  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final details = [?reminder.quantity, ?reminder.instruction];
    if (details.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Text(
        details.join(' · '),
        style: figtree(20, FontWeight.w700, DayLight.screen.soft),
      ),
    );
  }
}

/// A large drawn stop: an inked disc with a rounded square, "stop" beneath.
class _StopStamp extends StatelessWidget {
  const _StopStamp({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final light = DayLight.screen;
    final size = MediaQuery.textScalerOf(context).scale(96);
    return Semantics(
      button: true,
      label: 'Stop the alarm',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: CustomPaint(painter: _Stop(light.ink, light.page)),
            ),
            const SizedBox(height: 10),
            Text('stop', style: figtree(20, FontWeight.w800, light.ink)),
          ],
        ),
      ),
    );
  }
}

class _Stop extends CustomPainter {
  _Stop(this.ink, this.page);
  final Color ink;
  final Color page;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    canvas.drawCircle(c, s.shortestSide / 2, Paint()..color = ink);
    final side = s.shortestSide * .3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: side, height: side),
        Radius.circular(side * .22),
      ),
      Paint()..color = page,
    );
  }

  @override
  bool shouldRepaint(_Stop old) => old.ink != ink || old.page != page;
}
