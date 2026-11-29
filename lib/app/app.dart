import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../core/launch/launch_handoff.dart';
import '../core/navigation/go_router_navigator.dart';
import '../core/navigation/navigation.dart';
import '../features/day/day_destinations.dart';
import '../features/garden/garden_providers.dart';
import '../features/notifications/notifications_destinations.dart';
import '../features/notifications/notifications_providers.dart';
import '../features/reminders/reminders_destinations.dart';
import 'app_screens.dart';
import 'launch_curtain.dart';

class SahaayApp extends ConsumerStatefulWidget {
  const SahaayApp({
    this.start = const TodayDestination(),
    this.launchCurtain = true,
    super.key,
  });

  /// Where the app opens; tests start some flows elsewhere.
  final Destination start;

  /// Carries the launch screen into the first screen; tests leave it out.
  final bool launchCurtain;

  @override
  ConsumerState<SahaayApp> createState() => _SahaayAppState();
}

class _SahaayAppState extends ConsumerState<SahaayApp> {
  late final GoRouterNavigator _navigator = GoRouterNavigator(
    screens: appScreens(),
    start: widget.start,
  );
  late final StreamSubscription<String> _taps;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final notifications = ref.read(notificationSchedulerProvider);
    // A tapped notification opens its reminder, with Today beneath it; a
    // ringing alarm opens over everything.
    _taps = notifications.taps.listen((id) async {
      if (!await _showRinging()) _openReminder(id);
    });
    unawaited(_start());
    // Back in the foreground: time has moved on, so plan and keep again.
    // An alarm ringing over the lock screen brings the app forward this way
    // too.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref
          ..invalidate(notificationsInSyncProvider)
          ..invalidate(gardenInStepProvider);
        unawaited(_showRinging());
      },
    );
  }

  Future<void> _start() async {
    final notifications = ref.read(notificationSchedulerProvider);
    if (await _showRinging()) return _skipLanding();
    final id = await notifications.launchReminderId();
    if (id == null) return;
    _skipLanding();
    _openReminder(id);
  }

  /// Opened on another screen, not Today: the launch screen just fades.
  void _skipLanding() =>
      ref.read(launchHandoffProvider).land(const LaunchLanding.none());

  /// The alarm screen last opened, so coming back to the app while the same
  /// alarm rings doesn't open it again.
  int? _shownAlarm;

  /// Opens the alarm screen if an alarm is ringing; says whether one is.
  Future<bool> _showRinging() async {
    final alarm = await ref.read(notificationSchedulerProvider).ringingAlarm();
    if (!mounted) return false;
    if (alarm == null) {
      _shownAlarm = null;
      return false;
    }
    if (_shownAlarm != alarm.id) {
      _shownAlarm = alarm.id;
      _navigator.reset(
        AlarmDestination(alarmId: alarm.id, reminderId: alarm.reminderId),
      );
    }
    return true;
  }

  void _openReminder(String id) => _navigator.reset(ReminderDestination(id));

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_taps.cancel());
    _navigator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(notificationsInSyncProvider)
      ..watch(gardenInStepProvider);
    return NavigationScope(
      navigator: _navigator,
      child: MaterialApp.router(
        title: 'sahaay',
        theme: SahaayTheme.light(),
        routerConfig: _navigator.router,
        builder: widget.launchCurtain
            ? (context, child) =>
                  Stack(children: [?child, const LaunchCurtain()])
            : null,
      ),
    );
  }
}
