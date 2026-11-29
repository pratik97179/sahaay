// The gardens of earlier months, drawn as a scrapbook: doodled flowers in
// ink with soft fills, gathered into small bouquets taped to cream pages
// (docs/design-system.md, The garden). Everything comes from fixed seeds,
// so a month's page looks the same every time it opens.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:sahaay_design/sahaay_design.dart';

typedef _C = GardenColours;

/// The size every scrapbook page is drawn at, scaled to fit: portrait 3:4.
const scrapbookPage = Size(300, 400);
const _w = 300.0, _h = 400.0;

double _deg(double d) => d * math.pi / 180;

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..color = c
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// A seeded run of numbers in [0, 1) (mulberry32). Each page draws from
/// its own, always in the same order.
class _Rng {
  _Rng(int seed) : _a = seed & _mask;

  static const _mask = 0xFFFFFFFF;
  int _a;

  double call() {
    _a = (_a + 0x6D2B79F5) & _mask;
    var t = _mul(_a ^ (_a >>> 15), 1 | _a);
    t = ((t + _mul(t ^ (t >>> 7), 61 | t)) & _mask) ^ t;
    return ((t ^ (t >>> 14)) & _mask) / 4294967296;
  }

  T pick<T>(List<T> list) => list[(call() * list.length).floor()];

  static int _mul(int a, int b) => (a * b) & _mask;
}

/// Paper: a fine warm grain, its tone a little uneven, lit from the top
/// left with its edges a touch darker, and at the spine (on the left when
/// [spineLeft]) a gutter shadow with a soft bulge of light beside it.
void _paper(Canvas canvas, int seed, {required bool spineLeft}) {
  final r = _Rng(seed * 31 + 7);
  final page = Offset.zero & scrapbookPage;
  // Uneven tone: a few wide, faint clouds.
  for (var i = 0; i < 8; i++) {
    canvas.drawCircle(
      Offset(r() * _w, r() * _h),
      40 + r() * 50,
      Paint()
        ..color = _C.woodShade.withValues(alpha: .035)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
  }
  // The grain: dark flecks and a few light ones.
  for (final (count, colour) in const [
    (5200, Color(0x1F8A6440)),
    (2400, Color(0x59FFFFFF)),
  ]) {
    canvas.drawRawPoints(
      ui.PointMode.points,
      Float32List.fromList([
        for (var i = 0; i < count; i++) ...[r() * _w, r() * _h],
      ]),
      Paint()
        ..color = colour
        ..strokeWidth = .6
        ..strokeCap = StrokeCap.round,
    );
  }
  final spine = spineLeft ? 0.0 : _w, inward = spineLeft ? 1.0 : -1.0;
  canvas
    ..drawRect(
      page,
      Paint()
        ..shader = const RadialGradient(
          radius: .75,
          colors: [Color(0x00B98F62), Color(0x24B98F62)],
          stops: [.6, 1],
        ).createShader(page),
    )
    ..drawRect(
      page,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1CFFFFFF), Color(0x127A5236)],
        ).createShader(page),
    )
    ..drawRect(
      page,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(spine + inward * 30, 0),
          Offset(spine + inward * 90, 0),
          const [Color(0x00FFFFFF), Color(0x29FFFFFF), Color(0x00FFFFFF)],
          const [0, .45, 1],
        ),
    )
    ..drawRect(
      page,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(spine, 0),
          Offset(spine + inward * 46, 0),
          const [Color(0x385A3C1E), Color(0x0D5A3C1E), Color(0x005A3C1E)],
          const [0, .55, 1],
        ),
    );
}

/// How a flower is drawn: ink outlines over soft fills, or, for the
/// doodles, thin outlines in one [outline] colour with no fill at all.
class _Brush {
  const _Brush() : outline = null, weight = 1;
  const _Brush.outline(Color this.outline) : weight = 1;
  const _Brush._(this.outline, this.weight);

  final Color? outline;

  /// How heavy its lines are: a head drawn scaled up keeps fine lines.
  final double weight;

  /// The same brush for a head drawn at scale [k]: its lines stay fine.
  _Brush forHead(double k) => _Brush._(outline, weight * .75 / math.max(k, 1));

  Paint line(double width) => _stroke(outline ?? _C.ink, width * weight);

  Paint stem(double width) =>
      _stroke(outline == null ? _C.sprig : _C.doodleStem, width * weight);

  void shape(Canvas canvas, Path path, Color fill, double width) {
    if (outline == null) canvas.drawPath(path, _fill(fill));
    canvas.drawPath(path, line(width));
  }

  void oval(
    Canvas canvas,
    Offset centre,
    double rx,
    double ry,
    Color fill,
    double width,
  ) => shape(
    canvas,
    Path()
      ..addOval(Rect.fromCenter(center: centre, width: rx * 2, height: ry * 2)),
    fill,
    width,
  );

  /// A dot with no outline; a doodle, outline only, leaves it out.
  void dot(Canvas canvas, Offset at, double r, Color fill) {
    if (outline == null) canvas.drawCircle(at, r, _fill(fill));
  }
}

/// The flowers a bouquet is made of: blooms, and the fillers tucked
/// between them.
enum _Kind {
  daisy,
  blossom,
  tulip,
  rose,
  poppy,
  sunflower,
  hydrangea,
  bellflower,
  lavender(filler: true),
  babysBreath(filler: true),
  eucalyptus(filler: true),
  allium(filler: true);

  const _Kind({this.filler = false});

  final bool filler;

  static final blooms = values.where((k) => !k.filler).toList();
  static final fillers = values.where((k) => k.filler).toList();
}

// The flower heads, each about 26 across, centred on (0, 0).

final _daisyPetal = Path()
  ..moveTo(0, -3)
  ..cubicTo(-3, -7, -2.6, -12.5, 0, -13)
  ..cubicTo(2.6, -12.5, 3, -7, 0, -3)
  ..close();

final _blossomPetal = Path()
  ..moveTo(0, -2)
  ..cubicTo(-7, -5, -8, -12, -3.5, -13)
  ..cubicTo(-1.5, -13.4, -.6, -12, 0, -11)
  ..cubicTo(.6, -12, 1.5, -13.4, 3.5, -13)
  ..cubicTo(8, -12, 7, -5, 0, -2)
  ..close();

final _tulipCup = Path()
  ..moveTo(-8, -2)
  ..cubicTo(-10, -12, -7, -19, -4.5, -20)
  ..lineTo(0, -14)
  ..lineTo(4.5, -20)
  ..cubicTo(7, -19, 10, -12, 8, -2)
  ..cubicTo(5, 3, -5, 3, -8, -2)
  ..close();

final _tulipFolds = Path()
  ..moveTo(0, -14)
  ..cubicTo(-2.5, -9, -2, -3, 0, 1)
  ..moveTo(0, -14)
  ..cubicTo(2.5, -9, 2, -3, 0, 1);

final _roseCup = Path()
  ..moveTo(-10, -3)
  ..cubicTo(-12, -13, -4, -18, 0, -17)
  ..cubicTo(5, -18, 12, -12, 10, -3)
  ..cubicTo(7, 3, -6, 4, -10, -3)
  ..close();

final _roseSwirl = Path()
  ..moveTo(-1, -9)
  ..cubicTo(2, -10, 3, -7, 1, -6)
  ..cubicTo(-2, -5, -4, -8, -2, -11)
  ..cubicTo(1, -14, 6, -11, 5, -7)
  ..cubicTo(4, -3, -2, -2, -5, -5);

final _roseLips = Path()
  ..moveTo(-10, -3)
  ..cubicTo(-6, -1, -3, -2, -1, -4)
  ..moveTo(10, -3)
  ..cubicTo(6, -1, 3, -2, 1, -4);

final _poppyPetal = Path()
  ..moveTo(0, 0)
  ..cubicTo(-9, -3, -12, -14, -5, -17)
  ..cubicTo(-2, -18.5, 2, -18.5, 5, -17)
  ..cubicTo(12, -14, 9, -3, 0, 0)
  ..close();

final _sunPetal = Path()
  ..moveTo(0, -6)
  ..cubicTo(-2.6, -9, -2, -14, 0, -15.5)
  ..cubicTo(2, -14, 2.6, -9, 0, -6)
  ..close();

final _bell = Path()
  ..moveTo(-5, 0)
  ..cubicTo(-5, -8, 5, -8, 5, 0)
  ..lineTo(6.5, 4)
  ..lineTo(3, 2.6)
  ..lineTo(0, 5)
  ..lineTo(-3, 2.6)
  ..lineTo(-6.5, 4)
  ..close();

const _hydrangeaFlorets = [
  (0.0, 0.0),
  (-7.0, -2.0),
  (7.0, -2.0),
  (-4.0, -8.0),
  (4.0, -8.0),
  (0.0, -13.0),
  (-9.0, -9.0),
  (9.0, -9.0),
  (-3.0, 5.0),
  (4.0, 5.0),
  (-10.0, 3.0),
  (10.0, 3.0),
];

/// Draws [draw] turned by [degrees] round the origin.
void _turned(Canvas canvas, double degrees, void Function() draw) {
  canvas
    ..save()
    ..rotate(_deg(degrees));
  draw();
  canvas.restore();
}

void _head(Canvas canvas, _Kind kind, Color c, _Rng r, _Brush b) {
  switch (kind) {
    case _Kind.daisy:
      for (var i = 0; i < 13; i++) {
        _turned(
          canvas,
          i * 360 / 13 + (r() - .5) * 8,
          () => b.shape(canvas, _daisyPetal, _C.cream, 1.2),
        );
      }
      b.oval(canvas, Offset.zero, 3.8, 3.8, _C.marigold, 1.2);
    case _Kind.blossom:
      for (var i = 0; i < 5; i++) {
        _turned(
          canvas,
          i * 72 + (r() - .5) * 10,
          () => b.shape(canvas, _blossomPetal, c, 1.2),
        );
      }
      b
        ..oval(canvas, Offset.zero, 3, 3, _C.butter, 1.1)
        ..dot(canvas, const Offset(-1, -.6), .6, _C.ink)
        ..dot(canvas, const Offset(1, .6), .6, _C.ink);
    case _Kind.tulip:
      b.shape(canvas, _tulipCup, c, 1.4);
      canvas.drawPath(_tulipFolds, b.line(1));
    case _Kind.rose:
      b.shape(canvas, _roseCup, c, 1.4);
      canvas
        ..drawPath(_roseSwirl, b.line(1.1))
        ..drawPath(_roseLips, b.line(1));
    case _Kind.poppy:
      for (final a in const [0, 90, 180, 270]) {
        canvas
          ..save()
          ..rotate(_deg(a + (r() - .5) * 14))
          ..scale(1, .82);
        b.shape(canvas, _poppyPetal, c, 1.2);
        canvas.restore();
      }
      b.dot(canvas, Offset.zero, 3.4, _C.ink);
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        b.dot(canvas, Offset(math.cos(a) * 5.2, math.sin(a) * 5.2), .7, _C.ink);
      }
    case _Kind.sunflower:
      for (var i = 0; i < 16; i++) {
        _turned(
          canvas,
          i * 22.5 + (r() - .5) * 6,
          () => b.shape(canvas, _sunPetal, _C.butter, 1.1),
        );
      }
      final seeds = [
        for (var i = 0; i < 9; i++) Offset((r() - .5) * 7, (r() - .5) * 7),
      ];
      b.oval(canvas, Offset.zero, 6.4, 6.4, _C.seeds, 1.2);
      for (final s in seeds) {
        b.dot(canvas, s, .7, _C.cream);
      }
    case _Kind.hydrangea:
      for (final (x, y) in _hydrangeaFlorets) {
        final k = .9 + r() * .3;
        canvas
          ..save()
          ..translate(x, y)
          ..rotate(_deg(r() * 90))
          ..scale(k);
        for (final a in const [0.0, 90.0, 180.0, 270.0]) {
          _turned(
            canvas,
            a,
            () => b.oval(canvas, const Offset(0, -2.3), 1.9, 2.4, c, .9),
          );
        }
        b.dot(canvas, Offset.zero, .7, _C.ink);
        canvas.restore();
      }
    case _Kind.bellflower:
      b.shape(canvas, _bell, c, 1.2);
    case _Kind.lavender ||
        _Kind.babysBreath ||
        _Kind.eucalyptus ||
        _Kind.allium:
      break;
  }
}

/// A leaf at ([x], [y]), turned by [angle] degrees, [s] long, with its vein.
void _leaf(
  Canvas canvas,
  _Brush b,
  double x,
  double y,
  double angle,
  double s,
) {
  canvas
    ..save()
    ..translate(x, y)
    ..rotate(_deg(angle));
  b.shape(
    canvas,
    Path()
      ..moveTo(0, 0)
      ..cubicTo(s * .3, -s * .36, s * .75, -s * .34, s, 0)
      ..cubicTo(s * .75, s * .3, s * .3, s * .3, 0, 0)
      ..close(),
    _C.sage,
    1.1,
  );
  canvas
    ..drawLine(const Offset(1, 0), Offset(s * .78, 0), b.line(.8))
    ..restore();
}

/// The four points of a stem from (0, 0) up to (0, -[length]): a soft S,
/// swaying sideways by [bend], more on a longer stem.
List<Offset> _stemPoints(double length, double bend) {
  final sway = bend * length / 60;
  return [
    Offset.zero,
    Offset(sway * 1.4, -length * .3),
    Offset(-sway * .5, -length * .68),
    Offset(0, -length),
  ];
}

Offset _cubic(List<Offset> p, double t) {
  final u = 1 - t;
  return p[0] * (u * u * u) +
      p[1] * (3 * u * u * t) +
      p[2] * (3 * u * t * t) +
      p[3] * (t * t * t);
}

/// A living stem along the cubic [p]: thicker at the bottom, thinning to
/// the head. A doodle's is a single thin line.
void _curvedStem(Canvas canvas, _Brush b, List<Offset> p) {
  if (b.outline != null) {
    canvas.drawPath(
      Path()
        ..moveTo(p[0].dx, p[0].dy)
        ..cubicTo(p[1].dx, p[1].dy, p[2].dx, p[2].dy, p[3].dx, p[3].dy),
      b.stem(1.1),
    );
    return;
  }
  const steps = 18;
  final left = <Offset>[], right = <Offset>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final at = _cubic(p, t);
    final ahead =
        _cubic(p, math.min(1, t + .02)) - _cubic(p, math.max(0, t - .02));
    final n = Offset(-ahead.dy, ahead.dx) / math.max(ahead.distance, 1e-6);
    final half = (1.35 - .75 * t) * b.weight;
    left.add(at + n * half);
    right.add(at - n * half);
  }
  final shape = Path()..addPolygon([...left, ...right.reversed], true);
  canvas
    ..drawPath(shape, _fill(_C.sprig))
    // A darker edge on one side, as a stem catches the light on the other.
    ..drawPath(
      Path()..addPolygon(right, false),
      _stroke(_C.ink.withValues(alpha: .25), .5),
    );
}

/// A stem from (0, 0) up to (0, -[length]), swaying by [bend].
void _stem(Canvas canvas, _Brush b, double length, double bend) =>
    _curvedStem(canvas, b, _stemPoints(length, bend));

/// The point [t] of the way up a stem drawn by [_stem].
Offset _onStem(double length, double bend, double t) =>
    _cubic(_stemPoints(length, bend), t);

/// A whole flower of [kind] on a stem from (0, 0) up [length], its petals
/// in [c], its head at scale [k], its sway and leaves from [r].
void _flower(
  Canvas canvas,
  _Kind kind,
  double length,
  Color c,
  _Rng r,
  double k,
  _Brush b,
) {
  switch (kind) {
    case _Kind.bellflower:
      final bend = 14 + r() * 8;
      final arch = [
        Offset.zero,
        Offset(-bend * .2, -length * .35),
        Offset(bend * .2, -length * .8),
        Offset(bend, -length),
      ];
      _curvedStem(canvas, b, arch);
      _leaf(canvas, b, 1, -length * .3, -150, 15);
      for (var i = 0; i < 3; i++) {
        final t = .55 + i * .2;
        final on = _cubic(arch, t);
        final x = on.dx + (i - 1) * 3, y = on.dy;
        canvas
          ..drawPath(
            Path()
              ..moveTo(x, y)
              ..quadraticBezierTo(x + 5, y, x + 7, y + 6),
            b.stem(1.3),
          )
          ..save()
          ..translate(x + 7, y + 8)
          ..rotate(_deg(-10 + r() * 20))
          ..scale(k * .9);
        _head(canvas, _Kind.bellflower, c, r, b.forHead(k * .9));
        canvas.restore();
      }
    case _Kind.lavender:
      final bend = (r() - .5) * 8;
      _stem(canvas, b, length, bend);
      for (var i = 0; i < 9; i++) {
        final at = _onStem(length, bend, .55 + i * .05);
        for (final side in const [-1.0, 1.0]) {
          final centre = at + Offset(side * 2.6 * k, 0);
          canvas
            ..save()
            ..translate(centre.dx, centre.dy)
            ..rotate(_deg(side * 28));
          b.oval(canvas, Offset.zero, 2.2 * k, 3.2 * k, _C.lavender, 1);
          canvas.restore();
        }
      }
      b.oval(canvas, Offset(0, -length - 2), 2 * k, 3 * k, _C.lavender, 1);
      _leaf(canvas, b, _onStem(length, bend, .25).dx, -length * .25, -40, 13);
    case _Kind.babysBreath:
      final bend = (r() - .5) * 8;
      _stem(canvas, b, length, bend);
      for (var i = 0; i < 6; i++) {
        final at = _onStem(length, bend, .6 + i * .07);
        final side = i.isOdd ? 1 : -1;
        final end = Offset(
          at.dx + side * (10 + r() * 10),
          at.dy - 10 - r() * 10,
        );
        canvas.drawPath(
          Path()
            ..moveTo(at.dx, at.dy)
            ..quadraticBezierTo(
              (at.dx + end.dx) / 2,
              end.dy + 4,
              end.dx,
              end.dy,
            ),
          b.stem(1.1),
        );
        for (var j = 0; j < 3; j++) {
          final x = end.dx + (r() - .5) * 8;
          final y = end.dy - r() * 6;
          b.oval(canvas, Offset(x, y), 2 * k, 2 * k, _C.cream, .9);
        }
      }
      b.oval(canvas, Offset(0, -length), 2.2 * k, 2.2 * k, _C.cream, .9);
    case _Kind.eucalyptus:
      final bend = (r() - .5) * 14;
      _stem(canvas, b, length, bend);
      for (var i = 0; i < 6; i++) {
        final at = _onStem(length, bend, .18 + i * .14);
        final rr = (5.5 - i * .5) * k * .8;
        for (final side in const [-1.0, 1.0]) {
          b.oval(canvas, at + Offset(side * (rr + 1), 0), rr, rr, _C.mint, 1);
        }
      }
    case _Kind.allium:
      final bend = (r() - .5) * 8;
      _stem(canvas, b, length, bend);
      _leaf(canvas, b, 0, -length * .2, -150, 18);
      canvas
        ..save()
        ..translate(0, -length)
        ..scale(k);
      for (var i = 0; i < 14; i++) {
        final a = i * math.pi * 2 / 14 + r() * .2;
        final reach = 9 + r() * 3;
        final tip = Offset(math.cos(a) * reach, math.sin(a) * reach);
        final h = b.forHead(k);
        canvas.drawLine(Offset.zero, tip, h.line(.9));
        h.oval(canvas, tip, 1.8, 1.8, c, .8);
      }
      canvas.restore();
    case _Kind.daisy ||
        _Kind.blossom ||
        _Kind.tulip ||
        _Kind.rose ||
        _Kind.poppy ||
        _Kind.sunflower ||
        _Kind.hydrangea:
      final broad = kind == _Kind.tulip || kind == _Kind.hydrangea;
      final bend = (r() - .5) * 10;
      _stem(canvas, b, length, bend);
      final leaves = 1 + (r() * 2).floor();
      for (var i = 0; i < leaves; i++) {
        final at = _onStem(length, bend, .25 + i * .22 + r() * .1);
        final side = (i + (r() < .5 ? 0 : 1)).isOdd ? 1 : -1;
        final size = (broad ? 20 : 15) * (.8 + r() * .35);
        final angle = side > 0 ? -35 - r() * 20 : -145 + r() * 20;
        _leaf(canvas, b, at.dx, at.dy, angle, size);
      }
      canvas
        ..save()
        ..translate(0, -length)
        ..rotate(_deg((r() - .5) * 24))
        ..scale(k);
      _head(canvas, kind, c, r, b.forHead(k));
      canvas.restore();
  }
}

/// Scales [canvas] so [scrapbookPage] fits [size], centred.
void _fitPage(Canvas canvas, Size size) {
  final k = math.min(size.width / _w, size.height / _h);
  canvas
    ..translate((size.width - _w * k) / 2, (size.height - _h * k) / 2)
    ..scale(k);
}

/// How a month's bouquet is gathered.
enum _Shape { fan, tall, lopsided, posy }

/// One month's page on the right of the open scrapbook: plain cream paper,
/// on some pages with a faint coffee ring, a small tear, a crumpled corner
/// or a bent corner. On it, a small bouquet of its own, three or four
/// doodled flowers with their stems tied in thin thread, held down with one
/// to three strips of tape, and a kraft tag on the thread with the month's
/// [label] written on it. With no [label], a blank page.
class ScrapbookPagePainter extends CustomPainter {
  const ScrapbookPagePainter({
    required this.seed,
    required this.label,
    required this.textScaler,
  });

  final int seed;

  /// The month's name, and the year under it when it isn't this year.
  final List<String> label;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _fitPage(canvas, size);
    final r = _Rng(seed);
    final coffee = r() < .25,
        torn = r() < .2,
        crumpled = r() < .2,
        bent = r() < .2;
    final shade = r() * .05;
    final page = _outline(r, torn: torn, bent: bent);
    canvas
      ..drawPath(page, _fill(_C.page))
      ..save()
      ..clipPath(page)
      // Paper is never quite the same shade from page to page.
      ..drawRect(
        Offset.zero & scrapbookPage,
        _fill(_C.woodShade.withValues(alpha: shade)),
      );
    _paper(canvas, seed, spineLeft: true);
    if (coffee) _coffeeRing(canvas, r);
    if (crumpled) _crumple(canvas, r);
    canvas.restore();
    if (bent) {
      // The bent corner, its back showing.
      final fold = Path()
        ..moveTo(300, 376)
        ..lineTo(276, 400)
        ..lineTo(281, 380)
        ..close();
      canvas
        ..drawPath(fold, _fill(_C.pageBack))
        ..drawPath(fold, _stroke(_C.ink.withValues(alpha: .18), .8));
    }
    canvas.drawPath(page, _stroke(_C.ink.withValues(alpha: .14), .9));
    if (label.isNotEmpty) _bouquet(canvas, r);
    canvas.restore();
  }

  /// The sheet: on some pages with a small piece torn from its right edge,
  /// on others with its bottom right corner bent over.
  static Path _outline(_Rng r, {required bool torn, required bool bent}) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(_w - 4, 0)
      ..quadraticBezierTo(_w, 0, _w, 4);
    if (torn) {
      final from = 60 + r() * 220;
      final to = from + 30 + r() * 30;
      final deepest = 8 + r() * 6;
      p.lineTo(_w, from);
      for (var y = from; y < to;) {
        y = math.min(to, y + 1.5 + r() * 3);
        final along = (y - from) / (to - from);
        // Lopsided, as paper tears: steep where it started, ragged all along.
        final depth = math.pow(math.sin(along * math.pi), .7) * deepest;
        p.lineTo(_w - depth * (.75 + r() * .5) - r() * 2.4, y);
      }
    }
    if (bent) {
      p
        ..lineTo(_w, _h - 24)
        ..lineTo(_w - 24, _h);
    } else {
      p
        ..lineTo(_w, _h - 4)
        ..quadraticBezierTo(_w, _h, _w - 4, _h);
    }
    return p
      ..lineTo(0, _h)
      ..close();
  }

  /// A mug's ring: darker where it pooled, broken where it barely touched.
  static void _coffeeRing(Canvas canvas, _Rng r) {
    final at = Offset(
      40 + r() * 220,
      r() < .5 ? 40 + r() * 60 : 320 + r() * 50,
    );
    final rad = 26 + r() * 10;
    canvas.drawCircle(at, rad, _fill(_C.trunk.withValues(alpha: .03)));
    for (var i = 0; i < 2; i++) {
      final from = r() * math.pi * 2;
      final sweep = math.pi * (1 + r() * .9);
      canvas.drawArc(
        Rect.fromCircle(center: at, radius: rad - i * 1.4),
        from,
        sweep,
        false,
        _stroke(_C.trunk.withValues(alpha: .16 - i * .05), 2.2 - i * .7),
      );
    }
  }

  /// Faint creases running in from one corner, as where a page was crushed.
  static void _crumple(Canvas canvas, _Rng r) {
    final corner = (r() * 4).floor();
    final at = Offset(corner.isOdd ? _w : 0, corner < 2 ? 0 : _h);
    final inward = Offset(corner.isOdd ? -1 : 1, corner < 2 ? 1 : -1);
    final crease = _stroke(_C.ink.withValues(alpha: .08), .8);
    final light = _stroke(const Color(0xCCFFFFFF), .8);
    for (var i = 0; i < 6; i++) {
      final a = (i + r()) / 6 * math.pi / 2;
      final reach = 26 + r() * 34;
      final path = Path()..moveTo(at.dx, at.dy);
      for (var k = 1; k <= 3; k++) {
        final d = reach * k / 3;
        final wobble = (r() - .5) * 6;
        path.lineTo(
          at.dx + inward.dx * (math.cos(a) * d + wobble),
          at.dy + inward.dy * (math.sin(a) * d - wobble),
        );
      }
      canvas
        ..drawPath(path, crease)
        ..drawPath(path.shift(const Offset(.7, .7)), light);
    }
  }

  void _bouquet(Canvas canvas, _Rng r) {
    // One or two kinds of bloom, often with one filler in the middle.
    final count = r() < .5 ? 3 : 4;
    final main = r.pick(_Kind.blooms);
    final second = r() < .65 ? r.pick(_Kind.blooms) : main;
    final useFiller = r() < .75;
    final fillerAt = 1 + (r() * (count - 2)).floor();
    final kinds = [
      for (var i = 0; i < count; i++)
        useFiller && i == fillerAt
            ? r.pick(_Kind.fillers)
            : i.isOdd
            ? second
            : main,
    ];
    final colourA = r.pick(_C.blooms), colourB = r.pick(_C.blooms);
    final shape = r.pick(_Shape.values);
    final (spread, shortest, longest, head) = switch (shape) {
      _Shape.fan => (26.0, 118.0, 160.0, 2.3),
      _Shape.tall => (13.0, 160.0, 205.0, 2.1),
      _Shape.lopsided => (22.0, 108.0, 182.0, 2.3),
      _Shape.posy => (19.0, 80.0, 108.0, 2.6),
    };
    final tilt = (r() - .5) * 18;
    var knot = Offset(
      150 + (r() - .5) * 56,
      (shape == _Shape.tall ? 300 : 280) + r() * 20,
    );
    final k = head * (.92 + r() * .16);

    // The stems fan out from the knot, the outer ones leaning further.
    final lopsided = shape == _Shape.lopsided;
    final stems = [
      for (var i = 0; i < count; i++)
        () {
          final u = i / (count - 1) * 2 - 1;
          final lop = lopsided ? (u + 1) * .5 : 1.0;
          final a =
              tilt +
              u * spread * (lopsided ? .55 + lop * .7 : 1) +
              (r() - .5) * 8;
          final centre = 1 - u.abs() * .25;
          final reach = lopsided ? lop : centre * (.7 + r() * .3);
          final kind = kinds[i];
          return (
            kind: kind,
            a: a,
            length:
                (shortest + (longest - shortest) * reach) *
                (kind.filler ? 1.06 : 1),
            colour: i.isOdd ? colourB : colourA,
            seed: (r() * 1e6).floor(),
          );
        }(),
    ];
    // The longest at the back, the rest in front.
    final drawOrder = [...stems]..sort((a, b) => b.length.compareTo(a.length));

    // Scaled down and moved only if it would leave the page.
    var reachOut = Rect.fromLTRB(-10, -10, 10, 84);
    for (final s in stems) {
      final tip = Offset(s.kind == _Kind.bellflower ? 24 : 0, -s.length);
      final a = _deg(s.a);
      final at = Offset(
        tip.dx * math.cos(a) - tip.dy * math.sin(a),
        tip.dx * math.sin(a) + tip.dy * math.cos(a),
      );
      reachOut = reachOut.expandToInclude(
        Rect.fromCircle(center: at, radius: 14 * k),
      );
    }
    const room = Rect.fromLTRB(14, 14, 286, 392);
    final fit = math.min(
      1.0,
      math.min(room.width / reachOut.width, room.height / reachOut.height),
    );
    final fitted = Rect.fromLTRB(
      knot.dx + reachOut.left * fit,
      knot.dy + reachOut.top * fit,
      knot.dx + reachOut.right * fit,
      knot.dy + reachOut.bottom * fit,
    );
    knot += Offset(
      math.max(0, room.left - fitted.left) +
          math.min(0, room.right - fitted.right),
      math.max(0, room.top - fitted.top) +
          math.min(0, room.bottom - fitted.bottom),
    );

    canvas
      ..save()
      ..translate(knot.dx, knot.dy)
      ..scale(fit);
    // The real flowers lie on the paper, so together they cast one soft,
    // faded blob of shadow on it, a little down and to the right.
    void bunch() {
      // The stems cut at uneven lengths below the knot.
      final down = _deg(tilt + 180);
      for (var i = 0; i < stems.length; i++) {
        final off = (i - (count - 1) / 2) * 3.2;
        final length = 56 + _Rng(stems[i].seed)() * 26;
        canvas.drawPath(
          Path()
            ..moveTo(off * .2, 0)
            ..quadraticBezierTo(
              off * .8,
              length * .5,
              math.sin(down) * length + off * 1.8,
              -math.cos(down) * length,
            ),
          _stroke(_C.sprig, 1.6),
        );
      }
      for (final s in drawOrder) {
        canvas
          ..save()
          ..rotate(_deg(s.a));
        _flower(
          canvas,
          s.kind,
          s.length,
          s.colour,
          _Rng(s.seed),
          k,
          const _Brush(),
        );
        canvas.restore();
      }
    }

    // Room for the blur all round, so it fades out instead of ending in a
    // straight edge.
    canvas
      ..saveLayer(
        reachOut.inflate(60),
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0x4D3D2618),
            BlendMode.srcIn,
          )
          ..imageFilter = ImageFilter.compose(
            outer: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
            inner: ImageFilter.dilate(radiusX: 7, radiusY: 7),
          ),
      )
      ..translate(5 / fit, 9 / fit);
    bunch();
    canvas.restore();
    bunch();

    // Thread wound round the stems, tied in a bow or a plain knot.
    final threadColour = r() < .55 ? _C.thread : _C.woodShade;
    final thread = _stroke(threadColour, 1.2);
    final bow = r() < .65;
    canvas
      ..save()
      ..rotate(_deg(tilt))
      ..drawLine(const Offset(-7, -3), const Offset(7, -1), thread)
      ..drawLine(const Offset(-7, 1), const Offset(7, 3), thread);
    if (bow) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(-12, -12, -24, 0, 0, 0)
            ..cubicTo(24, -2, 12, -14, 0, 0),
          thread,
        )
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(-4, 8, -8, 14, -12, 20)
            ..moveTo(0, 0)
            ..cubicTo(4, 9, 6, 14, 10, 22),
          thread,
        );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..cubicTo(-3, 6, -6, 10, -9, 15)
          ..moveTo(0, 0)
          ..cubicTo(3, 5, 5, 9, 8, 13),
        thread,
      );
    }
    canvas
      ..drawCircle(Offset.zero, 1.8, _fill(threadColour))
      ..restore();

    // One to three strips of tape, never placed the same twice.
    final tapes = 1 + (r() * 3).floor();
    final back = _deg(drawOrder.first.a);
    final spots = [
      (0.0, 34.0, 48.0, 0.0),
      ((r() - .5) * 10, 64.0, 34.0, 18.0),
      (
        math.sin(back) * drawOrder.first.length * .5,
        -math.cos(back) * drawOrder.first.length * .5,
        28.0,
        -40.0,
      ),
    ];
    final start = r() < .7 ? 0 : 1;
    final tapeColours = [
      _C.marigold.withValues(alpha: .5),
      _C.sage.withValues(alpha: .5),
      _C.rose.withValues(alpha: .38),
      _C.sky.withValues(alpha: .55),
    ];
    for (var i = 0; i < tapes; i++) {
      final (x, y, length, lean) = spots[(start + i) % spots.length];
      final hw = length / 2, hh = 6.5 + r() * 2;
      final tape = Path()..moveTo(-hw, -hh);
      for (var j = 1; j <= 4; j++) {
        tape.lineTo(-hw + (j.isOdd ? 1.8 : 0), -hh + j * hh / 2);
      }
      for (var j = 1; j <= 4; j++) {
        tape.lineTo(hw + (j.isOdd ? -1.8 : 0), hh - j * hh / 2);
      }
      tape.close();
      final turn = lean + (r() - .5) * 30;
      canvas
        ..save()
        ..rotate(_deg(tilt))
        ..translate(x, y)
        ..rotate(_deg(turn))
        // Tape stands a hair off the page over the stems beneath it.
        ..drawPath(
          tape.shift(const Offset(.6, 1.4)),
          Paint()
            ..color = const Color(0x1A3D2618)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
        )
        ..drawPath(tape, _fill(r.pick(tapeColours)))
        ..drawLine(
          Offset(-hw + 2, -hh + 1),
          Offset(hw - 2, -hh + 1),
          _stroke(const Color(0x8CFFFFFF), .8),
        )
        ..restore();
    }
    canvas.restore();

    _tag(canvas, r, knot, threadColour, side: tilt > 0 ? -1 : 1);
  }

  /// A kraft tag on the thread's tail, on the [side] the bouquet leans away
  /// from, with the month written on it.
  void _tag(
    Canvas canvas,
    _Rng r,
    Offset knot,
    Color thread, {
    required int side,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: label.first,
        style: figtree(18, FontWeight.w800, _C.text, letterSpacing: -.4),
        children: [
          if (label.length > 1)
            TextSpan(
              text: '\n${label[1]}',
              style: figtree(11, FontWeight.w700, _C.soft),
            ),
        ],
      ),
      textDirection: TextDirection.ltr,
      // The tag is drawn, and the page says its month to a screen reader,
      // so its writing grows only so far before it would leave the page.
      textScaler: textScaler.clamp(maxScaleFactor: 1.6),
    )..layout(maxWidth: 200);
    final w = math.max(text.width, 44.0) + 26, h = text.height + 12;
    final at = Offset(
      (knot.dx + side * 26 - (side < 0 ? w : 0)).clamp(14.0, 286 - w),
      (knot.dy + 30).clamp(14.0, 386 - h),
    );
    final hole = Offset(side < 0 ? w - 8 : 8, h / 2);
    final holeAt = at + hole;
    canvas.drawPath(
      Path()
        ..moveTo(knot.dx, knot.dy)
        ..quadraticBezierTo(
          (knot.dx + holeAt.dx) / 2,
          math.max(knot.dy, holeAt.dy) + 10,
          holeAt.dx,
          holeAt.dy,
        ),
      _stroke(thread, 1.1),
    );
    final notch = h * .28;
    final tag = side > 0
        ? (Path()
            ..moveTo(0, notch)
            ..lineTo(notch, 0)
            ..lineTo(w - 3, 0)
            ..quadraticBezierTo(w, 0, w, 3)
            ..lineTo(w, h - 3)
            ..quadraticBezierTo(w, h, w - 3, h)
            ..lineTo(notch, h)
            ..lineTo(0, h - notch)
            ..close())
        : (Path()
            ..moveTo(w, notch)
            ..lineTo(w - notch, 0)
            ..lineTo(3, 0)
            ..quadraticBezierTo(0, 0, 0, 3)
            ..lineTo(0, h - 3)
            ..quadraticBezierTo(0, h, 3, h)
            ..lineTo(w - notch, h)
            ..lineTo(w, h - notch)
            ..close());
    canvas
      ..save()
      ..translate(at.dx + w / 2, at.dy + h / 2)
      ..rotate(_deg(side * (5 + r() * 6)))
      ..translate(-w / 2, -h / 2)
      ..drawPath(
        tag.shift(const Offset(1, 1.6)),
        _fill(const Color(0x1A000000)),
      )
      ..drawPath(tag, _fill(_C.wood))
      ..drawPath(tag, _stroke(_C.ink.withValues(alpha: .3), 1))
      ..drawCircle(hole, 2.6, _fill(_C.page))
      ..drawCircle(hole, 2.6, _stroke(_C.ink.withValues(alpha: .35), 1));
    text.paint(canvas, Offset(side > 0 ? 18 : 10, 6));
    canvas.restore();
    text.dispose();
  }

  @override
  bool shouldRepaint(ScrapbookPagePainter old) =>
      old.seed != seed ||
      old.textScaler != textScaler ||
      old.label.join() != label.join();
}

/// The left page of the open scrapbook: the back of the page last turned,
/// with that month's [name] written large and underlined in thread. With
/// no [name], the inside of the cover side: a plain page back.
class ScrapbookLeftPainter extends CustomPainter {
  const ScrapbookLeftPainter({required this.name, required this.textScaler});

  final String? name;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _fitPage(canvas, size);
    final name = this.name;
    final sheet = Path()
      ..moveTo(4, 0)
      ..lineTo(_w, 0)
      ..lineTo(_w, _h)
      ..lineTo(4, _h)
      ..quadraticBezierTo(0, _h, 0, _h - 4)
      ..lineTo(0, 4)
      ..quadraticBezierTo(0, 0, 4, 0)
      ..close();
    canvas
      ..drawPath(sheet, _fill(name == null ? _C.pageBack : _C.page))
      ..save()
      ..clipPath(sheet);
    _paper(canvas, 11, spineLeft: false);
    canvas
      ..restore()
      ..drawPath(sheet, _stroke(_C.ink.withValues(alpha: .12), 1));
    if (name != null) {
      final text = TextPainter(
        text: TextSpan(
          text: name,
          style: figtree(34, FontWeight.w800, _C.text, letterSpacing: -1),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        textScaler: textScaler.clamp(maxScaleFactor: 1.4),
      )..layout(maxWidth: 230);
      const baseline = 330.0;
      text.paint(
        canvas,
        Offset(
          40,
          baseline -
              text.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      );
      final end = 40.0 + math.min(text.width, 110.0);
      canvas.drawPath(
        Path()
          ..moveTo(40, baseline + 12)
          ..quadraticBezierTo((40 + end) / 2, baseline + 6, end, baseline + 14),
        _stroke(_C.thread, 1.4),
      );
      text.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ScrapbookLeftPainter old) =>
      old.name != name || old.textScaler != textScaler;
}

/// Doodled grass along the bottom edge of the gardens with flowers in thin
/// outline rising out of it, some cut off by the edge, leaving a gap between
/// [gap]'s two shares of the width for the butterfly; all of it fading into
/// the bottom edge.
class ScrapbookDoodlesPainter extends CustomPainter {
  const ScrapbookDoodlesPainter({this.gap = (.6, .76)});

  final (double, double) gap;

  static const _kinds = [
    _Kind.daisy,
    _Kind.blossom,
    _Kind.tulip,
    _Kind.allium,
    _Kind.lavender,
    _Kind.babysBreath,
    _Kind.bellflower,
    _Kind.eucalyptus,
  ];

  static const _colours = [
    _C.rose,
    _C.lavender,
    _C.sky,
    _C.marigold,
    _C.coral,
    _C.periwinkle,
    _C.mint,
  ];

  static const _seed = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final r = _Rng(_seed);
    final bounds = Offset.zero & size;
    canvas.saveLayer(bounds, _fill(const Color(0xD9000000)));

    // Grass along the whole edge: tufts of two to four curving blades.
    final grass = _stroke(_C.doodleStem, 1);
    for (var x = r() * 8; x < size.width; x += 7 + r() * 9) {
      final blades = 2 + (r() * 3).floor();
      for (var j = 0; j < blades; j++) {
        final foot = Offset(x + (r() - .5) * 6, size.height + 2);
        final height = size.height * (.12 + r() * .22);
        final lean = (r() - .5) * height * .9;
        canvas.drawPath(
          Path()
            ..moveTo(foot.dx, foot.dy)
            ..quadraticBezierTo(
              foot.dx + lean * .1,
              foot.dy - height * .6,
              foot.dx + lean,
              foot.dy - height,
            ),
          grass,
        );
      }
    }

    // Flowers rising out of the grass, with a gap where the butterfly is.
    final n = (size.width / 38).floor().clamp(6, 12);
    for (var i = 0; i < n; i++) {
      final c = (i + .5) / n;
      if (c > gap.$1 && c < gap.$2) continue;
      final x = (i + .2 + r() * .6) / n * size.width;
      // Some grow alone, some in a clump of two or three.
      final clump = r() < .55 ? 1 + (r() * 2).floor() : 0;
      for (var j = 0; j <= clump; j++) {
        final length = size.height * (j == 0 ? .45 + r() * .5 : .3 + r() * .3);
        final kind = _kinds[(i + j * 3) % _kinds.length];
        final colour = _colours[(i * 3 + j) % _colours.length];
        canvas
          ..save()
          ..translate(
            x + (j == 0 ? 0 : (j.isOdd ? 1 : -1) * (8 + r() * 8)),
            size.height + 6,
          )
          ..rotate(_deg((r() - .5) * 16 + (j == 0 ? 0 : (j.isOdd ? 9 : -9))));
        _flower(
          canvas,
          kind,
          length,
          colour,
          _Rng(_seed * 7 + i * 3 + j),
          j == 0 ? .9 : .75,
          _Brush.outline(colour),
        );
        canvas.restore();
      }
    }

    // Everything fades into the bottom edge.
    canvas
      ..drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF000000), Color(0xCC000000), Color(0x00000000)],
            stops: [0, .45, 1],
          ).createShader(bounds),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(ScrapbookDoodlesPainter old) => old.gap != gap;
}

/// The gardens' butterfly, lilac and blush, its wings opening and closing
/// with [open].
class ScrapbookButterflyPainter extends CustomPainter {
  ScrapbookButterflyPainter(this.open) : super(repaint: open);

  final Animation<double> open;

  @override
  void paint(Canvas canvas, Size size) {
    const b = _Brush();
    final k = math.min(size.width / 28, size.height / 24);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(k)
      ..rotate(_deg(-12))
      ..save()
      ..scale(.45 + .55 * open.value, 1);
    for (final side in const [-1.0, 1.0]) {
      b
        ..oval(canvas, Offset(side * 5.5, -3), 6, 4.8, _C.lilac, 1)
        ..oval(canvas, Offset(side * 3.8, 3.5), 3.8, 3.2, _C.blush, 1);
    }
    canvas
      ..restore()
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-.9, -6.5, 1.8, 13),
          const Radius.circular(.9),
        ),
        _fill(_C.ink),
      )
      ..drawPath(
        Path()
          ..moveTo(0, -6)
          ..cubicTo(-1, -9, -3, -10, -4, -10)
          ..moveTo(0, -6)
          ..cubicTo(1, -9, 3, -10, 4, -10),
        _stroke(_C.ink, .8),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(ScrapbookButterflyPainter old) => old.open != open;
}

/// [painter] drawn once into an image [size] across, at [ratio] pixels to
/// the point, so a page can bend without being drawn again.
ui.Image rasterize(CustomPainter painter, Size size, double ratio) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(ratio);
  painter.paint(canvas, size);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    (size.width * ratio).ceil(),
    (size.height * ratio).ceil(),
  );
  picture.dispose();
  return image;
}

/// The open scrapbook, two pages side by side with the spine between them:
/// the [left] page, the edges of the pages beneath the right one, and the
/// right page, [front], turned [turn] of the way over. Turning, the sheet
/// bends like paper as it rises, its outer edge leading, lit and shaded
/// along its curve, while [under] comes out of its shadow; past upright it
/// shows its [back] and settles on the left.
class ScrapbookSpreadPainter extends CustomPainter {
  const ScrapbookSpreadPainter({
    required this.left,
    required this.front,
    required this.back,
    required this.under,
    required this.turn,
  });

  final ui.Image left, front, back, under;
  final double turn;

  static const _strips = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final page = size.width / 2, h = size.height;
    final image = Paint()..filterQuality = FilterQuality.medium;
    void draw(ui.Image img, Rect src, Rect dst) => canvas.drawImageRect(
      img,
      Rect.fromLTRB(
        src.left * img.width / page,
        src.top * img.height / h,
        src.right * img.width / page,
        src.bottom * img.height / h,
      ),
      dst,
      image,
    );
    final whole = Rect.fromLTWH(0, 0, page, h);

    // The pages beneath the right one, their edges peeking out.
    for (var k = 3; k >= 1; k--) {
      final sheet = RRect.fromRectAndCorners(
        Rect.fromLTWH(page + k * 1.4, k * 1.5, page, h),
        topRight: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      );
      canvas
        ..drawRRect(sheet, _fill(_C.pageBack))
        ..drawRRect(sheet, _stroke(_C.ink.withValues(alpha: .1), .8));
    }
    draw(left, whole, whole);
    final t = turn.clamp(0.0, 1.0);
    final right = whole.shift(Offset(page, 0));
    if (t <= 0) {
      draw(front, whole, right);
    } else {
      draw(under, whole, right);
      final lift = math.sin(math.pi * t);
      // The rising page's shadow on the page beneath, and on the left one
      // as it comes down.
      canvas
        ..drawRect(
          right,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(page, 0),
              Offset(page + page * (.2 + .7 * (1 - t)), 0),
              [
                const Color(0xFF3C2614).withValues(alpha: .22 * lift),
                const Color(0x003C2614),
              ],
            ),
        )
        ..drawRect(
          whole,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(page, 0),
              Offset(page - page * (.2 + .6 * t), 0),
              [
                const Color(0xFF3C2614).withValues(alpha: .2 * lift * t),
                const Color(0x003C2614),
              ],
            ),
        );
      _bend(canvas, page, h, t, draw);
    }
    // The fold of the spine.
    canvas.drawRect(
      Rect.fromLTWH(page - 10, 0, 20, h),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(page - 10, 0),
          Offset(page + 10, 0),
          const [Color(0x00462D14), Color(0x29462D14), Color(0x00462D14)],
          const [0, .5, 1],
        ),
    );
  }

  /// The turning sheet in narrow strips, each turned a little further
  /// than the one before it, chained edge to edge in depth.
  void _bend(
    Canvas canvas,
    double page,
    double h,
    double t,
    void Function(ui.Image, Rect, Rect) draw,
  ) {
    final s = page / _strips;
    final depth = Matrix4.identity()..setEntry(3, 2, 1 / (page * 7));
    final view = Matrix4.identity()
      ..translateByDouble(page, h / 2, 0, 1)
      ..multiply(depth)
      ..translateByDouble(-page, -h / 2, 0, 1);
    var x = 0.0, z = 0.0;
    double? before;
    for (var i = 0; i < _strips; i++) {
      final u = (i + .5) / _strips;
      final k = (t + math.sin(math.pi * t) * .42 * (u - .25)).clamp(0.0, 1.0);
      final phi = math.pi * k;
      final facing = math.cos(phi);
      final crease = before == null ? 0.0 : (phi - before).abs();
      before = phi;
      final strip = Rect.fromLTWH(0, 0, s + .6, h);
      canvas
        ..save()
        ..transform(
          (view.clone()
                ..translateByDouble(page + x, 0, z, 1)
                ..rotateY(phi))
              .storage,
        );
      if (facing >= 0) {
        draw(
          front,
          Rect.fromLTWH(i * s, 0, math.min(s + .6, page - i * s), h),
          strip,
        );
      } else {
        // Seen from behind: the back, the right way round on the left page.
        final from = page - (i + 1) * s;
        canvas
          ..save()
          ..scale(-1, 1);
        draw(
          back,
          Rect.fromLTRB(math.max(0, from - .6), 0, page - i * s, h),
          Rect.fromLTRB(-(page - i * s - math.max(0, from - .6)), 0, 0, h),
        );
        canvas.restore();
      }
      // Light from the front: darker as it turns away, darkest at a crease.
      final shade =
          (facing >= 0 ? (1 - facing) * .16 : (1 + facing) * .12) + crease * .6;
      canvas
        ..drawRect(
          strip,
          _fill(const Color(0xFF3C2614).withValues(alpha: shade.clamp(0, .5))),
        )
        ..restore();
      x += facing * s;
      z -= math.sin(phi) * s;
    }
  }

  @override
  bool shouldRepaint(ScrapbookSpreadPainter old) =>
      old.turn != turn ||
      old.left != left ||
      old.front != front ||
      old.back != back ||
      old.under != under;
}
