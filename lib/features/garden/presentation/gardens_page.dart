// The gardens of earlier months (docs/design-system.md, The garden).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/navigation/navigation.dart';
import '../../../core/time/clock.dart';
import '../../reminders/domain/calendar.dart';
import '../garden_destinations.dart';
import '../garden_providers.dart';
import 'garden_drawing.dart';
import 'garden_page.dart';

/// Each earlier month with a flower, newest first: its bed on a patch of
/// lawn and its name. Tapped, it opens that month's garden.
class GardensPage extends ConsumerWidget {
  const GardensPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = LocalDateTime.fromDateTime(ref.watch(clockProvider)()).date;
    final gardens = ref.watch(pastGardensProvider).value;

    return Scaffold(
      backgroundColor: GardenColours.skyBottom,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: BackLink('garden'),
            ),
            const SizedBox(height: 10),
            Text(
              'your gardens.',
              style: figtree(
                40,
                FontWeight.w800,
                GardenColours.text,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 24),
            if (gardens != null && gardens.isEmpty)
              Text(
                'when a month ends, its garden rests here.',
                style: figtree(17, FontWeight.w600, GardenColours.soft),
              ),
            for (final g in gardens ?? const <KeptMonth>[])
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _MonthCard(
                  garden: g,
                  name: g.month.year == today.year
                      ? monthName(g.month)
                      : '${monthName(g.month)} ${g.month.year}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.garden, required this.name});

  final KeptMonth garden;
  final String name;

  @override
  Widget build(BuildContext context) {
    final month = garden.month;
    final plants = plantsOf(
      month,
      garden.days,
      through: LocalDate.daysInMonth(month.year, month.month),
    );
    return Semantics(
      button: true,
      label: "$name's garden",
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            AppNavigator.of(context).open(PastGardenDestination(month)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [GardenColours.lawnTop, GardenColours.lawnBottom],
                ),
                boxShadow: [
                  BoxShadow(
                    color: GardenColours.ink.withValues(alpha: .1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: AspectRatio(
                aspectRatio: 340 / 210,
                child: RepaintBoundary(
                  child: CustomPaint(painter: MonthBedPainter(plants)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(name, style: figtree(20, FontWeight.w800, GardenColours.text)),
          ],
        ),
      ),
    );
  }
}
