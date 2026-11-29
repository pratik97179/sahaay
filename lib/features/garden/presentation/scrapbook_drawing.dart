// The gardens of earlier months, drawn as a scrapbook: doodled flowers in
// ink with soft fills, gathered into small bouquets taped to cream pages
// (docs/design-system.md, The garden). Everything comes from fixed seeds,
// so a month's page looks the same every time it opens.
import 'dart:math' as math;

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

/// How a flower is drawn: ink outlines over soft fills, or, for the
/// doodles, thin outlines in one [outline] colour with no fill at all.
class _Brush {
  const _Brush() : outline = null;
  const _Brush.outline(Color this.outline);

  final Color? outline;

  Paint line(double width) => _stroke(outline ?? _C.ink, width);

  Paint stem(double width) =>
      _stroke(outline == null ? _C.sprig : _C.doodleStem, width);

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

/// A stem from (0, 0) up to (0, -[length]), bowed sideways by [bend].
void _stem(Canvas canvas, _Brush b, double length, double bend) =>
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(bend, -length / 2, 0, -length),
      b.stem(1.6),
    );

/// The point [t] of the way up a stem drawn by [_stem].
Offset _onStem(double length, double bend, double t) =>
    Offset(2 * (1 - t) * t * bend, -length * t);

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
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(bend * .3, -length * .6, bend, -length),
        b.stem(1.6),
      );
      _leaf(canvas, b, 1, -length * .3, -150, 15);
      for (var i = 0; i < 3; i++) {
        final t = .55 + i * .2;
        final x = bend * t * t * .9 + (i - 1) * 3, y = -length * t;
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
        _head(canvas, _Kind.bellflower, c, r, b);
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
        canvas.drawLine(Offset.zero, tip, b.line(.9));
        b.oval(canvas, tip, 1.8, 1.8, c, .8);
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
      _head(canvas, kind, c, r, b);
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
      final to = from + 34 + r() * 26;
      p.lineTo(_w, from);
      for (var y = from; y < to;) {
        y = math.min(to, y + 3 + r() * 5);
        final depth = math.sin((y - from) / (to - from) * math.pi) * 6;
        p.lineTo(_w - depth - r() * 1.6, y);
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
      ..drawPath(sheet, _stroke(_C.ink.withValues(alpha: .14), 1));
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

/// A few flowers doodled in faint outline growing up from the bottom edge
/// of the gardens, far apart, some cut off by the edge, leaving a gap
/// between [gap]'s two shares of the width for the butterfly.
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
    final n = (size.width / 58).floor().clamp(4, 8);
    canvas.saveLayer(Offset.zero & size, _fill(const Color(0x73000000)));
    for (var i = 0; i < n; i++) {
      final c = (i + .5) / n;
      if (c > gap.$1 && c < gap.$2) continue;
      final x = (i + .2 + r() * .6) / n * size.width;
      final length = size.height * (.45 + r() * .55);
      final colour = _colours[(i * 3) % _colours.length];
      canvas
        ..save()
        ..translate(x, size.height + 6)
        ..rotate(_deg((r() - .5) * 16));
      _flower(
        canvas,
        _kinds[i % _kinds.length],
        length,
        colour,
        _Rng(_seed * 7 + i),
        .9,
        _Brush.outline(colour),
      );
      canvas.restore();
    }
    canvas.restore();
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
