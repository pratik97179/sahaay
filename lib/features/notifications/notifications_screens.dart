// Where the notifications feature's destinations sit and what they show
// (docs/architecture.md, Navigation).
import '../../core/navigation/screen_route.dart';
import '../day/day_destinations.dart';
import 'notifications_destinations.dart';
import 'presentation/alarm_page.dart';

final List<ScreenRoute> notificationsScreens = [
  // Under Today, so stopping the alarm goes back to the day.
  ScreenRoute<AlarmDestination>(
    path: 'alarms/:id/:reminder',
    parent: TodayDestination,
    decode: (v) => AlarmDestination(
      alarmId: int.parse(v['id']!),
      reminderId: v['reminder']!,
    ),
    encode: (d) => {'id': '${d.alarmId}', 'reminder': d.reminderId},
    build: (d) => AlarmPage(alarmId: d.alarmId, reminderId: d.reminderId),
  ),
];
