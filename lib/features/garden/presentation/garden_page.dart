// The garden: one flower for every day of the month
// (docs/design-system.md, The garden).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/navigation/navigation.dart';
import '../../../core/time/clock.dart';
import '../../reminders/domain/calendar.dart';
import '../garden_destinations.dart';
import '../garden_providers.dart';
import 'garden_drawing.dart';
import 'garden_guide.dart';

const _months = [
  'january',
  'february',
  'march',
  'april',
  'may',
  'june',
  'july',
  'august',
  'september',
  'october',
  'november',
  'december',
];

/// [month]'s name as the garden says it: "october".
String monthName(LocalDate month) => _months[month.month - 1];

/// A month's garden: this month's when [month] is `null`, growing day by
/// day with today's flower ringed; otherwise an earlier month's, as it was
/// kept, opened from the gardens.
class GardenPage extends ConsumerWidget {
  const GardenPage({this.month, super.key});

  /// The first day of an earlier month.
  final LocalDate? month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = LocalDateTime.fromDateTime(ref.watch(clockProvider)()).date;
    final past = month;
    final shown = past ?? today;
    final kept = ref.watch(gardenMonthProvider(shown)).value ?? const {};
    final plants = plantsOf(
      shown,
      kept,
      through: past == null
          ? today.day
          : LocalDate.daysInMonth(past.year, past.month),
    );
    // The plants run day by day up to today, so today's is the last one.
    final todays = past == null && kept[today.day] != null ? plants.last : null;

    return Scaffold(
      backgroundColor: GardenColours.skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              painter: GardenScenePainter(plants: plants, today: todays),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BackLink(past == null ? 'today' : 'gardens'),
                        const SizedBox(height: 10),
                        Text(
                          "${monthName(shown)}'s garden.",
                          style: figtree(
                            40,
                            FontWeight.w800,
                            GardenColours.text,
                            letterSpacing: -1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (past == null) ...[
                    _MarkButton(
                      label: 'gardens',
                      semantics: 'Gardens of earlier months',
                      mark: const GardensMark(),
                      onTap: () =>
                          AppNavigator.of(context)
                              .open(const GardensDestination()),
                    ),
                    _MarkButton(
                      label: 'guide',
                      semantics: 'How the garden grows',
                      mark: const GuideMark(),
                      onTap: () => showGardenGuide(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A drawn mark with its word beneath, laid out like Today's buttons: the
/// seed packet that opens the guide, and the way to the gardens.
class _MarkButton extends StatelessWidget {
  const _MarkButton({
    required this.label,
    required this.semantics,
    required this.mark,
    required this.onTap,
  });

  final String label;
  final String semantics;
  final CustomPainter mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantics,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 0, 12),
        child: Column(
          children: [
            SizedBox(width: 40, height: 40, child: CustomPaint(painter: mark)),
            const SizedBox(height: 4),
            Text(
              label,
              style: figtree(13, FontWeight.w700, GardenColours.text),
            ),
          ],
        ),
      ),
    ),
  );
}
