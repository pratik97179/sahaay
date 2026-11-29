// The garden's guide: four cards over the garden that say how it grows
// (docs/design-system.md, The garden).
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/navigation/navigation.dart';
import '../domain/flower.dart';
import '../domain/garden_layout.dart';
import 'garden_drawing.dart';

typedef _C = GardenColours;

const _ease = Cubic(0.23, 1, 0.32, 1);

const _cards = [
  (
    'a flower for every day.',
    'each day a new flower is planted in your garden. it always grows in '
        'the same spot.',
  ),
  (
    'it opens as you print.',
    "print today's reminders and today's flower opens a little more. "
        'paused reminders are left out.',
  ),
  (
    'a print stays.',
    "you can print today's reminders until the day ends. once printed, it "
        'stays printed.',
  ),
  (
    'every day is kept.',
    'earlier days stay just as they were. a bulb is only resting; nothing '
        'wilts here. come back whenever you like.',
  ),
];

/// Opens the guide over the garden. A tap outside the card closes it;
/// swiping moves between the cards.
Future<void> showGardenGuide(BuildContext context) =>
    AppNavigator.of(context).overlay<void>(
      (context, animation, close) =>
          _GardenGuide(animation: animation, close: close),
      duration: const Duration(milliseconds: 420),
      reverseDuration: const Duration(milliseconds: 260),
    );

class _GardenGuide extends StatelessWidget {
  const _GardenGuide({required this.animation, required this.close});

  final Animation<double> animation;
  final void Function([void]) close;

  @override
  Widget build(BuildContext context) {
    final grow = CurvedAnimation(parent: animation, curve: _ease);
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: animation,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
            child: ColoredBox(color: _C.skyBottom.withValues(alpha: .45)),
          ),
        ),
        FadeTransition(
          opacity: grow,
          child: ScaleTransition(
            scale: Tween(begin: .92, end: 1.0).animate(grow),
            child: PageView.builder(
              itemCount: _cards.length,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, page) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: close,
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 20,
                      ),
                      child: _GuideCard(page: page),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One card. Pressed, it tilts where the finger is, and settles back when
/// let go; a sideways drag hands over to the swipe.
class _GuideCard extends StatefulWidget {
  const _GuideCard({required this.page});

  final int page;

  @override
  State<_GuideCard> createState() => _GuideCardState();
}

class _GuideCardState extends State<_GuideCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    reverseDuration: const Duration(milliseconds: 480),
  );

  /// The pressed spot, from -1 to 1 across and down the card.
  Offset _at = Offset.zero;
  Offset? _down;

  static const _maxTilt = 3 * math.pi / 180;

  void _onDown(PointerDownEvent e) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _down = e.position;
    _follow(e.localPosition);
    _press.animateTo(1, curve: _ease);
  }

  void _onMove(PointerMoveEvent e) {
    final down = _down;
    if (down == null) return;
    if ((e.position.dx - down.dx).abs() > 8) return _release();
    _follow(e.localPosition);
  }

  void _release([PointerEvent? _]) {
    _down = null;
    _press.animateBack(0, curve: _ease);
  }

  void _follow(Offset local) {
    final size = context.size;
    if (size == null || size.isEmpty) return;
    setState(() {
      _at = Offset(
        (local.dx / size.width * 2 - 1).clamp(-1.0, 1.0),
        (local.dy / size.height * 2 - 1).clamp(-1.0, 1.0),
      );
    });
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    // The same small alternating tilt the prints have.
    final rest = (page.isOdd ? -1 : 1) * 0.022;
    return Listener(
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _release,
      onPointerCancel: _release,
      // Taps on the card stay on the card.
      child: GestureDetector(
        onTap: () {},
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) {
            final p = _press.value;
            final tilt = Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..rotateZ(rest)
              ..rotateX(_at.dy * _maxTilt * p)
              ..rotateY(-_at.dx * _maxTilt * p)
              ..scaleByDouble(1 - .01 * p, 1 - .01 * p, 1, 1);
            return Transform(
              transform: tilt,
              alignment: Alignment.center,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: _C.ink.withValues(alpha: .16),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                    // Tighter under the pressed side, wider under the
                    // raised one.
                    BoxShadow(
                      color: _C.ink.withValues(alpha: .22 + .06 * p),
                      blurRadius: 28 - 10 * p,
                      offset: Offset(-_at.dx * 6 * p, 18 - _at.dy * 6 * p),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: ColoredBox(
                    color: _C.sheet,
                    child: Stack(
                      children: [
                        child!,
                        // The raised side catches a faint sheen.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment(-_at.dx, -_at.dy),
                                  end: Alignment(_at.dx, _at.dy),
                                  colors: [
                                    Colors.white.withValues(alpha: .22 * p),
                                    Colors.white.withValues(alpha: 0),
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
              ),
            );
          },
          child: _CardFace(page: page),
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.page});

  final int page;

  @override
  Widget build(BuildContext context) {
    final (title, body) = _cards[page];
    return Semantics(
      label: '$title $body',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 300 / 200,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_C.skyTop, _C.lawnTop],
                      stops: [0, .78],
                    ),
                  ),
                  child: CustomPaint(painter: _Illustration(page)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            // Every card holds every card's words, only its own showing,
            // so all four are the same height and nothing jumps.
            child: Stack(
              children: [
                for (final (i, (t, b)) in _cards.indexed)
                  Visibility(
                    visible: i == page,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t,
                          style: figtree(
                            24,
                            FontWeight.w800,
                            _C.text,
                            letterSpacing: -.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          b,
                          style: figtree(
                            16,
                            FontWeight.w500,
                            _C.soft,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
              child: CustomPaint(
                size: const Size(112, 36),
                painter: _Dots(page),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The page dots: the card's own flower state drawn, the others small dots.
class _Dots extends CustomPainter {
  _Dots(this.page);

  final int page;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 112, size.height / 36);
    for (var i = 0; i < 4; i++) {
      final x = 16.0 + i * 28;
      if (i == page) {
        paintFlower(canvas, x, 30, .62, Flower.values[i], 5);
      } else {
        canvas.drawCircle(
          Offset(x, 24),
          3,
          Paint()..color = _C.ink.withValues(alpha: .25),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.page != page;
}

/// Each card's picture, drawn on a 300 × 170 stage fitted in the box.
class _Illustration extends CustomPainter {
  _Illustration(this.page);

  final int page;

  // Demo states for the guide's beds: mostly open, some resting.
  static const _demo = [3, 3, 2, 3, 1, 3, 2, 3, 0, 3];

  static List<BedPlant> _plants(int n, {required bool lastResting}) {
    final spots = bedSpots(n);
    return [
      for (var d = 0; d < n; d++)
        (
          x: spots[d].x,
          y: spots[d].y,
          flower: lastResting && d == n - 1
              ? Flower.bulb
              : Flower.values[_demo[(gardenNoise(d, 9) * 10).floor()]],
          seed: d,
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    const stage = Size(300, 170);
    final k = math.min(size.width / stage.width, size.height / stage.height);
    canvas
      ..translate(
        (size.width - stage.width * k) / 2,
        (size.height - stage.height * k) / 2,
      )
      ..scale(k);
    final soil = Paint()..color = _C.soil;
    final ink = _C.ink;
    switch (page) {
      case 0:
        final plants = _plants(18, lastResting: true);
        paintBed(
          canvas,
          cx: 150,
          cy: 98,
          r: 112,
          ry: 40,
          fence: 11,
          plants: plants,
          backScale: .56,
          frontScale: .71,
          ringed: plants.last,
        );
      case 1:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14, 96, 272, 16),
            const Radius.circular(8),
          ),
          soil,
        );
        for (var i = 0; i < 4; i++) {
          final x = 48.0 + i * 68;
          paintFlower(canvas, x, 104, 1.15, Flower.values[i], 5);
          for (var j = 0; j < 3; j++) {
            final at = Offset(x - 16 + j * 16, 138);
            if (j < i) {
              // A small print.
              canvas
                ..save()
                ..translate(at.dx, at.dy)
                ..rotate((j.isOdd ? -6 : 6) * math.pi / 180);
              final frame = RRect.fromRectAndRadius(
                const Rect.fromLTWH(-5, -6, 10, 12),
                const Radius.circular(2),
              );
              canvas
                ..drawRRect(frame, Paint()..color = _C.sheet)
                ..drawRRect(
                  frame,
                  Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 1.2
                    ..color = ink,
                )
                ..drawRRect(
                  RRect.fromRectAndRadius(
                    const Rect.fromLTWH(-3, -4, 6, 6),
                    const Radius.circular(1),
                  ),
                  Paint()..color = _C.petals[1],
                )
                ..restore();
            } else {
              // Not printed yet.
              canvas.drawCircle(
                at,
                4.5,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.4
                  ..color = ink.withValues(alpha: .7),
              );
            }
          }
        }
      case 2:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(40, 112, 220, 14),
            const Radius.circular(7),
          ),
          soil,
        );
        canvas
          ..save()
          ..translate(110, 70)
          ..rotate(-5 * math.pi / 180)
          ..translate(-110, -70)
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(62, 18, 96, 112),
              const Radius.circular(10),
            ),
            Paint()..color = _C.sheet,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(70, 26, 80, 72),
              const Radius.circular(7),
            ),
            Paint()..color = _C.petals[3],
          );
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..color = ink;
        canvas
          ..drawCircle(const Offset(110, 62), 16, Paint()..color = _C.petals[2])
          ..drawCircle(const Offset(110, 62), 16, line..strokeWidth = 1.2)
          ..drawCircle(const Offset(110, 62), 5, Paint()..color = _C.sheet)
          ..drawCircle(const Offset(110, 62), 5, line..strokeWidth = 1);
        final label = TextPainter(
          text: TextSpan(
            text: 'taken · 8:10 am',
            style: figtree(10, FontWeight.w700, ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(110 - label.width / 2, 108));
        canvas.restore();
        paintFlower(canvas, 206, 118, 1.5, Flower.full, 5);
        // A dotted arc from the print to its flower.
        final dot = Paint()..color = ink.withValues(alpha: .5);
        for (var t = 0.0; t <= 1; t += 1 / 6) {
          final u = 1 - t;
          final p =
              const Offset(164, 70) * (u * u) +
              const Offset(178, 58) * (2 * u * t) +
              const Offset(192, 68) * (t * t);
          canvas.drawCircle(p, .9, dot);
        }
      default:
        final plants = _plants(30, lastResting: false);
        paintBed(
          canvas,
          cx: 150,
          cy: 94,
          r: 122,
          ry: 44,
          fence: 11,
          plants: plants,
          backScale: .45,
          frontScale: .58,
        );
        canvas
          ..drawCircle(
            const Offset(252, 24),
            20,
            Paint()..color = _C.halo.withValues(alpha: .35),
          )
          ..drawCircle(const Offset(252, 24), 10, Paint()..color = _C.sun);
    }
  }

  @override
  bool shouldRepaint(_Illustration old) => old.page != page;
}

/// The guide's mark: a drawn seed packet with a sprout.
class GuideMark extends CustomPainter {
  const GuideMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 40, size.height / 40)
      ..translate(20, 20)
      ..rotate(-8 * math.pi / 180)
      ..translate(-20, -20);
    Paint line(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void shape(Path p, Color fill, double w) => canvas
      ..drawPath(p, Paint()..color = fill)
      ..drawPath(p, line(_C.ink, w));

    final packet = Path()..moveTo(9, 9);
    for (var i = 0; i < 8; i++) {
      packet.relativeLineTo(2.75, i.isEven ? -2.5 : 2.5);
    }
    packet
      ..lineTo(31, 33)
      ..quadraticBezierTo(31, 35, 29, 35)
      ..lineTo(11, 35)
      ..quadraticBezierTo(9, 35, 9, 33)
      ..close();
    shape(packet, _C.sheet, 1.8);
    canvas
      ..drawLine(
        const Offset(9, 13),
        const Offset(31, 13),
        line(_C.ink.withValues(alpha: .5), 1.4),
      )
      ..drawLine(const Offset(20, 31), const Offset(20, 21), line(_C.stem, 2));
    shape(
      Path()
        ..moveTo(20, 24)
        ..quadraticBezierTo(14, 23, 13, 18)
        ..quadraticBezierTo(18, 18, 20, 24)
        ..close(),
      _C.leaf,
      1.2,
    );
    shape(
      Path()
        ..moveTo(20, 22)
        ..quadraticBezierTo(25, 21, 26, 16.5)
        ..quadraticBezierTo(21, 16.5, 20, 22)
        ..close(),
      _C.leaf,
      1.2,
    );
    shape(
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(20, 19), radius: 2.6)),
      _C.petals[0],
      1.1,
    );
  }

  @override
  bool shouldRepaint(GuideMark old) => false;
}
