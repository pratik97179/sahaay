// The gardens of earlier months, as an open scrapbook
// (docs/design-system.md, The garden).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/navigation/navigation.dart';
import '../../../core/time/clock.dart';
import '../../reminders/domain/calendar.dart';
import '../garden_destinations.dart';
import '../garden_providers.dart';
import 'garden_page.dart';
import 'scrapbook_drawing.dart';

/// An open scrapbook with one page for each earlier month that has a
/// flower, newest first, each with a small bouquet of its own taped to it.
/// A few faint doodled flowers grow from the bottom edge, with a
/// butterfly among them.
/// Dragging turns the pages; tapping one opens that month's garden. Beneath
/// it, how many flowers have been planted.
class GardensPage extends ConsumerWidget {
  const GardensPage({super.key});

  /// Where the butterfly flies, as shares of the width; no doodle grows
  /// there.
  static const _gap = (.6, .76);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = LocalDateTime.fromDateTime(ref.watch(clockProvider)()).date;
    final gardens = ref.watch(pastGardensProvider).value;
    final planted = ref.watch(plantedProvider).value;

    return Scaffold(
      backgroundColor: Paper.sheet,
      body: LayoutBuilder(
        builder: (context, screen) {
          // The doodles' band along the bottom edge, a share of the screen.
          final band = screen.maxHeight * .13;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: band,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const CustomPaint(
                          painter: ScrapbookDoodlesPainter(gap: _gap),
                        ),
                        Align(
                          alignment: Alignment(_gap.$1 + _gap.$2 - 1, -.6),
                          child: SizedBox(
                            width: band * .35,
                            height: band * .3,
                            child: const _Butterfly(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(0, 20, 0, band + 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28),
                        child: BackLink('garden'),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          'your gardens.',
                          style: figtree(
                            40,
                            FontWeight.w800,
                            GardenColours.text,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: gardens == null
                              ? const SizedBox.shrink()
                              : _Scrapbook(gardens: gardens, today: today),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Reserved even before the first flower, so nothing
                      // moves.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: SizedBox(
                          width: double.infinity,
                          child: Opacity(
                            opacity: planted == null ? 0 : 1,
                            child: Text(
                              _plantedLine(planted, today),
                              textAlign: TextAlign.center,
                              style: figtree(
                                16,
                                FontWeight.w700,
                                GardenColours.soft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _plantedLine(
    ({int count, int since})? planted,
    LocalDate today,
  ) {
    if (planted == null) return ' ';
    final flowers = planted.count == 1 ? 'flower' : 'flowers';
    final when = planted.since == today.year
        ? 'this year'
        : 'since ${planted.since}';
    return '${planted.count} $flowers planted $when';
  }
}

class _Scrapbook extends StatefulWidget {
  const _Scrapbook({required this.gardens, required this.today});

  final List<KeptMonth> gardens;
  final LocalDate today;

  @override
  State<_Scrapbook> createState() => _ScrapbookState();
}

/// The scrapbook lies open: on the right, a month's page; on the left, the
/// back of the page turned before it. Dragged, the right page lifts from
/// its outer edge, comes up towards the reader and turns over the spine
/// onto the left, shading a little as it rises, and its back, with its
/// month written large, lands on the left. Let go, it springs to the
/// nearest page, or on to the next with a quick flick.
class _ScrapbookState extends State<_Scrapbook>
    with SingleTickerProviderStateMixin {
  /// Which page is open, with how far it has turned as the fraction.
  late final _turn = AnimationController.unbounded(vsync: this);

  int get _last => widget.gardens.length - 1;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _drag(double dx, double width) {
    _turn.stop();
    var by = -dx / width;
    final at = _turn.value;
    // Past the first or last page it resists, and stops a little way on.
    if ((at <= 0 && by < 0) || (at >= _last && by > 0)) by *= .3;
    _turn.value = (at + by).clamp(-.12, _last + .12);
  }

  void _settle(double velocity, double width) {
    final v = -velocity / width;
    final at = _turn.value;
    var to = at.roundToDouble();
    if (v.abs() > .9) {
      to = v > 0 ? at.floorToDouble() + 1 : at.ceilToDouble() - 1;
    }
    to = to.clamp(0, _last.toDouble());
    unawaited(
      _turn.animateWith(
        SpringSimulation(
          SpringDescription.withDampingRatio(
            mass: 1,
            stiffness: 260,
            ratio: .92,
          ),
          at,
          to,
          v,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Compact: two 3:4 pages side by side, well inside the room.
      final page = math.min(
        box.maxWidth * .48,
        box.maxHeight * .9 * scrapbookPage.width / scrapbookPage.height,
      );
      final pageSize = Size(
        page,
        page * scrapbookPage.height / scrapbookPage.width,
      );
      final gardens = widget.gardens;
      final turns = gardens.length > 1;
      return Center(
        child: SizedBox(
          width: page * 2,
          height: pageSize.height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: turns
                ? (d) => _drag(d.delta.dx, page * 2)
                : null,
            onHorizontalDragEnd: turns
                ? (d) => _settle(d.velocity.pixelsPerSecond.dx, page * 2)
                : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1F3D2618),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                if (gardens.isEmpty) ...[
                  _left(pageSize, null),
                  _right(pageSize, _Page(garden: null, today: widget.today)),
                ] else
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _turn,
                      builder: (context, _) => _spread(pageSize),
                    ),
                  ),
                // The fold of the spine.
                Positioned(
                  left: page - 14,
                  top: 0,
                  bottom: 0,
                  width: 28,
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0x003C2814),
                            Color(0x1F3C2814),
                            Color(0x003C2814),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _spread(Size pageSize) {
    final gardens = widget.gardens;
    final at = _turn.value.clamp(0.0, _last.toDouble());
    final open = at.floor().clamp(0, _last);
    final t = at - open;
    final degrees = 180 * t;
    final over = t > .5;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _left(pageSize, open > 0 ? gardens[open - 1] : null),
        if (t > 0)
          _right(
            pageSize,
            ExcludeSemantics(
              child: open < _last
                  ? _Page(garden: gardens[open + 1], today: widget.today)
                  : const _Back(name: null),
            ),
          ),
        _right(
          pageSize,
          Transform(
            alignment: Alignment.centerLeft,
            // Turning out, towards the reader: the outer edge comes forward.
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateY(math.pi * t),
            child: _Shaded(
              shade: (degrees < 90 ? degrees : 180 - degrees) / 90 * .12,
              child: over
                  // Past upright its back shows, the right way round.
                  ? Transform.flip(
                      flipX: true,
                      child: ExcludeSemantics(
                        child: _Back(name: monthName(gardens[open].month)),
                      ),
                    )
                  : _Page(garden: gardens[open], today: widget.today),
            ),
          ),
        ),
      ],
    );
  }

  Widget _left(Size pageSize, KeptMonth? garden) => Positioned(
    left: 0,
    top: 0,
    width: pageSize.width,
    height: pageSize.height,
    child: ExcludeSemantics(
      child: _Back(name: garden == null ? null : monthName(garden.month)),
    ),
  );

  Widget _right(Size pageSize, Widget child) => Positioned(
    left: pageSize.width,
    top: 0,
    width: pageSize.width,
    height: pageSize.height,
    child: child,
  );
}

/// [child] darkened by [shade], as a page in another's shadow.
class _Shaded extends StatelessWidget {
  const _Shaded({required this.shade, required this.child});

  final double shade;
  final Widget child;

  @override
  Widget build(BuildContext context) => shade <= 0
      ? child
      : ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: shade),
            BlendMode.srcATop,
          ),
          child: child,
        );
}

/// A page's back, on the left of the spread: [name]'s month written large,
/// or a plain back with no [name].
class _Back extends StatelessWidget {
  const _Back({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: ScrapbookLeftPainter(
        name: name,
        textScaler: MediaQuery.textScalerOf(context),
      ),
    ),
  );
}

/// One month's page: its bouquet and its tag. Tapped, it opens that
/// month's garden. With no [garden], a blank page until a month has ended.
class _Page extends StatelessWidget {
  const _Page({required this.garden, required this.today});

  final KeptMonth? garden;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final garden = this.garden;
    if (garden == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: ScrapbookPagePainter(
              seed: 1,
              label: const [],
              textScaler: scaler,
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(
                'when a month ends, its garden is pressed here.',
                textAlign: TextAlign.center,
                style: figtree(15, FontWeight.w700, GardenColours.soft),
              ),
            ),
          ),
        ],
      );
    }
    final month = garden.month;
    final name = monthName(month);
    final label = [name, if (month.year != today.year) '${month.year}'];
    return Semantics(
      button: true,
      label: "${label.join(' ')}'s garden",
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () =>
            AppNavigator.of(context).open(PastGardenDestination(month)),
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: ScrapbookPagePainter(
              seed: (month.year * 100 + month.month) * 7919,
              label: label,
              textScaler: scaler,
            ),
          ),
        ),
      ),
    );
  }
}

/// The butterfly among the doodles, slowly opening and closing its wings;
/// still with Reduce Motion.
class _Butterfly extends StatefulWidget {
  const _Butterfly();

  @override
  State<_Butterfly> createState() => _ButterflyState();
}

class _ButterflyState extends State<_Butterfly>
    with SingleTickerProviderStateMixin {
  late final _wings = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  late final _painter = ScrapbookButterflyPainter(
    CurvedAnimation(parent: _wings, curve: Curves.easeInOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wings
        ..stop()
        ..value = 1;
    } else if (!_wings.isAnimating) {
      unawaited(_wings.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _wings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _painter);
}
