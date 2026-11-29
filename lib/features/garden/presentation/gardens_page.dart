// The gardens of earlier months, as an open scrapbook
// (docs/design-system.md, The garden).
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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
                        child: gardens == null
                            ? const SizedBox.shrink()
                            : _Scrapbook(gardens: gardens, today: today),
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

/// The scrapbook lies open, seen close up: on the right, a month's page;
/// on the left, running off the screen, the back of the page turned before
/// it. Dragged, the right page bends up like paper from its outer edge and
/// turns over the spine onto the left. Let go, it springs to the nearest
/// page, or on to the next with a quick flick.
class _ScrapbookState extends State<_Scrapbook>
    with SingleTickerProviderStateMixin {
  /// Which page is open, with how far it has turned as the fraction.
  late final _turn = AnimationController.unbounded(vsync: this);

  /// Each page drawn once, by what it shows; redrawn only when the page's
  /// size, the text size or the screen's density changes.
  final _pages = <String, ui.Image>{};
  Object? _drawnFor;

  int get _last => widget.gardens.length - 1;

  /// The page that was open when the finger came down.
  double _from = 0;

  @override
  void didUpdateWidget(_Scrapbook old) {
    super.didUpdateWidget(old);
    if (old.gardens != widget.gardens) _forget();
  }

  @override
  void dispose() {
    _turn.dispose();
    _forget();
    super.dispose();
  }

  void _forget() {
    for (final image in _pages.values) {
      image.dispose();
    }
    _pages.clear();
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
    // A page turns once it is a fifth of the way over or flicked; short of
    // that it falls back.
    final moved = at - _from;
    var to = _from;
    if (v.abs() > .35) {
      to = v > 0 ? at.floorToDouble() + 1 : at.ceilToDouble() - 1;
    } else if (moved.abs() > .2) {
      to = _from + moved.sign * math.max(1, moved.abs().round());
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

  /// Lets go of pages more than two months from [open].
  void _keepNear(int open) {
    _pages.removeWhere((key, image) {
      final i = int.tryParse(key.split(' ').last);
      final far = i != null && (i - open).abs() > 2;
      if (far) image.dispose();
      return far;
    });
  }

  /// The page showing [key], drawn by [painter] the first time it is asked
  /// for.
  ui.Image _page(String key, CustomPainter Function() painter, Size size) =>
      _pages[key] ??= rasterize(
        painter(),
        size,
        MediaQuery.devicePixelRatioOf(context),
      );

  /// Month [i]'s page, or a blank page with no month.
  ui.Image _right(int? i, Size size, TextScaler scaler) {
    final garden = i == null ? null : widget.gardens[i];
    final month = garden?.month;
    return _page(
      'right $i',
      () => ScrapbookPagePainter(
        seed: month == null ? 1 : (month.year * 100 + month.month) * 7919,
        label: month == null
            ? const []
            : [
                monthName(month),
                if (month.year != widget.today.year) '${month.year}',
              ],
        textScaler: scaler,
      ),
      size,
    );
  }

  /// Month [i]'s page seen from behind, or a plain page back.
  ui.Image _left(int? i, Size size, TextScaler scaler) => _page(
    'left $i',
    () => ScrapbookLeftPainter(
      name: i == null ? null : monthName(widget.gardens[i].month),
      textScaler: scaler,
    ),
    size,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Close up on the right page: the left page runs off the screen's
      // left edge, with only its inner strip in view.
      final page = math.min(
        box.maxWidth * .8,
        box.maxHeight * .92 * scrapbookPage.width / scrapbookPage.height,
      );
      final size = Size(
        page,
        page * scrapbookPage.height / scrapbookPage.width,
      );
      final spine = (box.maxWidth - page) * .65;
      final scaler = MediaQuery.textScalerOf(context);
      final drawnFor = (size, scaler, MediaQuery.devicePixelRatioOf(context));
      if (drawnFor != _drawnFor) {
        _forget();
        _drawnFor = drawnFor;
      }
      final gardens = widget.gardens;
      final turns = gardens.length > 1;
      final book = Rect.fromLTWH(
        spine - page,
        (box.maxHeight - size.height) / 2,
        page * 2,
        size.height,
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: turns
            ? (_) => _from = _turn.value.roundToDouble()
            : null,
        onHorizontalDragUpdate: turns
            ? (d) => _drag(d.delta.dx, page * 2)
            : null,
        onHorizontalDragEnd: turns
            ? (d) => _settle(d.velocity.pixelsPerSecond.dx, page * 2)
            : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: book,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1F3D2618),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _turn,
                    builder: (context, _) {
                      if (gardens.isEmpty) {
                        final blank = _right(null, size, scaler);
                        return CustomPaint(
                          painter: ScrapbookSpreadPainter(
                            left: _left(null, size, scaler),
                            front: blank,
                            back: blank,
                            under: blank,
                            turn: 0,
                          ),
                        );
                      }
                      final at = _turn.value.clamp(0.0, _last.toDouble());
                      final open = at.floor().clamp(0, _last);
                      _keepNear(open);
                      return CustomPaint(
                        painter: ScrapbookSpreadPainter(
                          left: _left(open > 0 ? open - 1 : null, size, scaler),
                          front: _right(open, size, scaler),
                          back: _left(open, size, scaler),
                          under: _right(
                            open < _last ? open + 1 : null,
                            size,
                            scaler,
                          ),
                          turn: at - open,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            // The right page: it says its month, and tapped, opens its
            // garden; with no month yet, why it is blank.
            Positioned(
              left: spine,
              top: book.top,
              width: page,
              height: size.height,
              child: gardens.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'when a month ends, its garden is pressed here.',
                          textAlign: TextAlign.center,
                          style: figtree(
                            17,
                            FontWeight.w700,
                            GardenColours.soft,
                          ),
                        ),
                      ),
                    )
                  : AnimatedBuilder(
                      animation: _turn,
                      builder: (context, _) {
                        final at = _turn.value.clamp(0.0, _last.toDouble());
                        final garden = gardens[at.round()];
                        final month = garden.month;
                        final label = [
                          monthName(month),
                          if (month.year != widget.today.year) '${month.year}',
                        ].join(' ');
                        return Semantics(
                          button: true,
                          label: "$label's garden",
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                AppNavigator.of(context)
                                    .open(PastGardenDestination(month)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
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
