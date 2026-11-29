// The garden's drawn pieces: flowers, the fenced bed and the landscape
// around it (docs/design-system.md, The garden). Everything is drawn from
// fixed seeds, so the garden looks the same every time it opens.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../reminders/domain/calendar.dart';
import '../domain/flower.dart';
import '../domain/garden_layout.dart';

typedef _C = GardenColours;

double _rnd(int seed, int salt) => gardenNoise(seed, salt);

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..color = c
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _shape(Canvas canvas, Path path, Color fill, double width) => canvas
  ..drawPath(path, _fill(fill))
  ..drawPath(path, _line(_C.ink, width));

/// A flower seen from the side, standing at ([x], [y]) at scale [s]. Its
/// sway, leaf side and petal colour come from [seed].
void paintFlower(
  Canvas canvas,
  double x,
  double y,
  double s,
  Flower flower,
  int seed,
) {
  final colour = _C.petals[(_rnd(seed, 7) * _C.petals.length).floor()];
  final w = 1.1 * s;
  final h = 34 * s;
  final sway = (_rnd(seed, 3) - .5) * 8 * s;
  final tx = x + sway, ty = y - h;

  canvas
    ..drawOval(
      Rect.fromCenter(
        center: Offset(x + 5 * s, y + 1.2 * s),
        width: 20 * s,
        height: 6 * s,
      ),
      _fill(const Color(0x29000000)),
    )
    ..drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + sway * .2, y - h * .55, tx, ty),
      _line(_C.stem, 2.2 * s),
    );

  final side = _rnd(seed, 4) > .5 ? 1 : -1;
  final lx = x + sway * .08, ly = y - h * .38;
  final ex = lx + side * 12 * s, ey = ly - 9 * s;
  _shape(
    canvas,
    Path()
      ..moveTo(lx, ly)
      ..quadraticBezierTo(lx + side * 9 * s, ly - 2 * s, ex, ey)
      ..quadraticBezierTo(ex - side * 9 * s, ey + s, lx, ly)
      ..close(),
    _C.leaf,
    w,
  );

  final X = tx, Y = ty;
  switch (flower) {
    case Flower.bulb:
      _shape(
        canvas,
        Path()
          ..moveTo(X, Y - 13 * s)
          ..cubicTo(X + 7 * s, Y - 7 * s, X + 7 * s, Y + 2 * s, X, Y + 2 * s)
          ..cubicTo(X - 7 * s, Y + 2 * s, X - 7 * s, Y - 7 * s, X, Y - 13 * s)
          ..close(),
        _C.bud,
        w,
      );
      canvas.drawLine(
        Offset(X, Y - 11 * s),
        Offset(X, Y),
        _line(_C.ink.withValues(alpha: .35), w),
      );
    case Flower.low:
      _shape(
        canvas,
        Path()
          ..moveTo(X, Y - 15 * s)
          ..cubicTo(X + 8 * s, Y - 8 * s, X + 7 * s, Y + 2 * s, X, Y + 2 * s)
          ..cubicTo(X - 7 * s, Y + 2 * s, X - 8 * s, Y - 8 * s, X, Y - 15 * s)
          ..close(),
        colour,
        w,
      );
      _shape(
        canvas,
        Path()
          ..moveTo(X - 7 * s, Y - 5 * s)
          ..cubicTo(X - 3 * s, Y - s, X + 3 * s, Y - s, X + 7 * s, Y - 5 * s)
          ..lineTo(X + 6 * s, Y + s)
          ..cubicTo(
            X + 3 * s,
            Y + 3 * s,
            X - 3 * s,
            Y + 3 * s,
            X - 6 * s,
            Y + s,
          )
          ..close(),
        _C.bud,
        w,
      );
    case Flower.medium:
      for (final i in const [-1, 0, 1]) {
        _shape(
          canvas,
          Path()
            ..moveTo(X, Y)
            ..cubicTo(
              X + i * 13 * s - 5 * s,
              Y - 6 * s,
              X + i * 10 * s - 4 * s,
              Y - 16 * s,
              X + i * 7 * s,
              Y - 17 * s,
            )
            ..cubicTo(
              X + i * 10 * s + 4 * s,
              Y - 16 * s,
              X + i * 13 * s + 5 * s,
              Y - 6 * s,
              X,
              Y,
            )
            ..close(),
          colour,
          w,
        );
      }
      _shape(
        canvas,
        Path()..addOval(
          Rect.fromCenter(
            center: Offset(X, Y - s),
            width: 10 * s,
            height: 4.8 * s,
          ),
        ),
        _C.bud,
        w,
      );
    case Flower.full:
      for (var i = 0; i < 7; i++) {
        final a = -math.pi + i * math.pi / 6;
        final px = X + math.cos(a) * 13 * s,
            py = Y - 7 * s + math.sin(a) * 9 * s;
        canvas
          ..save()
          ..translate(px, py)
          ..rotate(a);
        _shape(
          canvas,
          Path()..addOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: 12.8 * s,
              height: 7.6 * s,
            ),
          ),
          colour,
          w,
        );
        canvas.restore();
      }
      _shape(
        canvas,
        Path()..addOval(
          Rect.fromCircle(center: Offset(X, Y - 7 * s), radius: 5 * s),
        ),
        _C.centre,
        w,
      );
  }
}

/// A point on the bed's uneven edge around ([cx], [cy]) with radii [r] and
/// [ry], at angle [a]; [f] moves it inwards.
Offset _onBed(
  double cx,
  double cy,
  double r,
  double ry,
  double a, [
  double f = 1,
]) => Offset(
  cx + math.cos(a) * r * bedEdge(a) * f,
  cy + math.sin(a) * ry * bedEdge(a) * f,
);

Path _bedPath(double cx, double cy, double r, double ry) {
  final path = Path();
  for (var t = 0; t <= 72; t++) {
    final p = _onBed(cx, cy, r, ry, t / 72 * math.pi * 2);
    t == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// The dug earth of the bed, with a soft shadow.
void _paintSoil(
  Canvas canvas,
  double cx,
  double cy,
  double r,
  double ry, {
  required bool shaded,
}) {
  final path = _bedPath(cx, cy, r, ry);
  canvas.drawPath(
    path.shift(const Offset(4, 4)),
    _fill(const Color(0x17000000)),
  );
  final bounds = path.getBounds();
  canvas.drawPath(
    path,
    shaded
        ? (Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, -.2),
              radius: .6,
              colors: const [_C.soil, _C.soilDark],
            ).createShader(bounds))
        : _fill(_C.soil),
  );
}

/// The picket fence round the bed: uneven spacing, leaning pickets of
/// uneven height, rails sagging between posts. [front] draws the near half
/// (over the flowers), otherwise the far half; [gate] leaves a gap at the
/// front.
void _paintFence(
  Canvas canvas,
  double cx,
  double cy,
  double r,
  double ry,
  double h, {
  required bool front,
  required bool gate,
}) {
  const seed = 50;
  final lw = math.max(.8, h / 22);
  final step = h * .55 / math.max(r, ry) * 1.15;
  bool inGate(double a) => gate && (a - math.pi / 2).abs() < .17;
  bool isFront(double a) => math.sin(a) > 0;

  final posts = <({double a, Offset at, double height, double lean})>[];
  var a = 0.0;
  for (var i = 0; a < math.pi * 2 - step * .6; i++) {
    if (!inGate(a)) {
      posts.add((
        a: a,
        at: _onBed(cx, cy, r, ry, a),
        height: h * (.86 + .24 * _rnd(i, seed + 1)),
        lean: (_rnd(i, seed + 2) - .5) * 9 * math.pi / 180,
      ));
    }
    a += step * (.75 + .6 * _rnd(i, seed));
  }

  void rails() {
    for (final (fi, f) in const [.34, .74].indexed) {
      final path = Path();
      for (var j = 0; j < posts.length; j++) {
        final p = posts[j], q = posts[(j + 1) % posts.length];
        if (inGate((p.a + q.a) / 2)) continue;
        if ((q.a - p.a).abs() > .5 && j < posts.length - 1) continue;
        final mid = (p.a + (q.a < p.a ? q.a + 2 * math.pi : q.a)) / 2;
        if (isFront(mid) != front) continue;
        final py =
            p.at.dy - p.height * f + (_rnd(j, seed + 5 + fi) - .5) * h * .07;
        final qy = q.at.dy - q.height * f;
        path
          ..moveTo(p.at.dx, py)
          ..quadraticBezierTo(
            (p.at.dx + q.at.dx) / 2,
            (py + qy) / 2 + h * .06,
            q.at.dx,
            qy,
          );
      }
      canvas
        ..drawPath(path, _line(_C.ink.withValues(alpha: .55), lw * 3.4))
        ..drawPath(path, _line(_C.woodShade, lw * 1.9));
    }
  }

  void pickets() {
    final near = posts.where((p) => isFront(p.a) == front).toList()
      ..sort((p, q) => p.at.dy.compareTo(q.at.dy));
    final w = h * .26;
    for (final p in near) {
      final Offset(dx: x, dy: y) = p.at;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(p.lean)
        ..translate(-x, -y);
      final path = Path()
        ..moveTo(x - w / 2, y + 1)
        ..lineTo(x - w / 2 + .5, y - p.height + w * .7)
        ..quadraticBezierTo(
          x,
          y - p.height - w * .2,
          x + w / 2,
          y - p.height + w * .6,
        )
        ..lineTo(x + w / 2 - .4, y + 1)
        ..close();
      canvas
        ..drawPath(path, _fill(_C.wood))
        ..drawPath(path, _line(_C.ink.withValues(alpha: .7), lw))
        ..restore();
    }
  }

  if (front) {
    for (final p in posts.where((p) => isFront(p.a))) {
      canvas.drawOval(
        Rect.fromCenter(
          center: p.at + Offset(h * .15, 1.5),
          width: h * .6,
          height: h * .16,
        ),
        _fill(const Color(0x21000000)),
      );
    }
    pickets();
    rails();
  } else {
    rails();
    pickets();
  }
}

/// One flower in a bed: its spot, its state and its seed.
typedef BedPlant = ({double x, double y, Flower flower, int seed});

/// The flowers of [month]'s garden from its [kept] days, by day of the
/// month, up to and including [through]: day n at spot n, a day with no
/// flower left as bare soil.
List<BedPlant> plantsOf(
  LocalDate month,
  Map<int, Flower?> kept, {
  required int through,
}) {
  final spots = bedSpots(LocalDate.daysInMonth(month.year, month.month));
  return [
    for (var day = 1; day <= through; day++)
      if (kept[day] case final flower?)
        (
          x: spots[day - 1].x,
          y: spots[day - 1].y,
          flower: flower,
          seed: month.year * 10000 + month.month * 100 + day,
        ),
  ];
}

/// A fenced bed of soil around ([cx], [cy]) with radii [r] and [ry], a
/// [fence] tall fence just outside it, its [plants]
/// placed by their spots (shares of the radii). Flowers further back are
/// drawn smaller, from [backScale] to [frontScale]; [ringed] is the one
/// with a thin ring on the soil round it.
void paintBed(
  Canvas canvas, {
  required double cx,
  required double cy,
  required double r,
  required double ry,
  required double fence,
  required List<BedPlant> plants,
  required double backScale,
  required double frontScale,
  bool gate = false,
  bool shaded = false,
  BedPlant? ringed,
  int soilDots = 0,
}) {
  final sr = r, sry = ry;
  _paintSoil(canvas, cx, cy, sr, sry, shaded: shaded);
  for (var i = 0; i < soilDots; i++) {
    final at = _onBed(
      cx,
      cy,
      sr,
      sry,
      _rnd(i, 31) * math.pi * 2,
      math.sqrt(_rnd(i, 32)) * .85,
    );
    canvas.drawCircle(
      at,
      .8 + _rnd(i, 33),
      _fill(_C.soilDark.withValues(alpha: .6)),
    );
  }
  final fr = r + fence * .6, fry = ry + fence * .45;
  _paintFence(canvas, cx, cy, fr, fry, fence, front: false, gate: gate);
  final placed = [
    for (final p in plants) (p, Offset(cx + p.x * sr, cy + p.y * sry)),
  ]..sort((a, b) => a.$2.dy.compareTo(b.$2.dy));
  for (final (p, at) in placed) {
    final t = (at.dy - (cy - sry)) / (2 * sry);
    final sc = backScale + (frontScale - backScale) * t;
    final isRinged = p == ringed;
    if (isRinged) {
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 32 * sc, height: 12 * sc),
        _line(const Color(0xE6FFFFFF), 1.8),
      );
    }
    paintFlower(
      canvas,
      at.dx,
      at.dy,
      sc * (isRinged ? 1.15 : 1),
      p.flower,
      p.seed,
    );
  }
  _paintFence(canvas, cx, cy, fr, fry, fence, front: true, gate: gate);
}

void _tuft(Canvas canvas, double x, double y, double s) {
  final paint = _line(_C.tuft, 1.6 * s);
  canvas
    ..drawLine(Offset(x, y), Offset(x - 3 * s, y - 8 * s), paint)
    ..drawLine(Offset(x, y), Offset(x, y - 10 * s), paint)
    ..drawLine(Offset(x, y), Offset(x + 3 * s, y - 8 * s), paint);
}

void _cloud(Canvas canvas, double x, double y, double s) {
  final paint = _fill(_C.cloud.withValues(alpha: .9));
  canvas
    ..drawCircle(Offset(x, y), 14 * s, paint)
    ..drawCircle(Offset(x + 16 * s, y - 8 * s), 17 * s, paint)
    ..drawCircle(Offset(x + 34 * s, y), 13 * s, paint)
    ..drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, 34 * s, 13 * s),
        Radius.circular(6 * s),
      ),
      paint,
    );
}

void _bush(Canvas canvas, double x, double y, double s) {
  final paint = _fill(_C.tree);
  canvas
    ..drawOval(
      Rect.fromCenter(
        center: Offset(x + 6, y + 4),
        width: 60 * s,
        height: 14 * s,
      ),
      _fill(const Color(0x1F000000)),
    )
    ..drawCircle(Offset(x - 14 * s, y - 10 * s), 16 * s, paint)
    ..drawCircle(Offset(x + 10 * s, y - 16 * s), 20 * s, paint)
    ..drawCircle(Offset(x + 28 * s, y - 6 * s), 13 * s, paint)
    ..drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 24 * s, y - 10 * s, 62 * s, 12 * s),
        Radius.circular(6 * s),
      ),
      paint,
    );
}

void _butterfly(Canvas canvas, Offset at) {
  final wing = _C.petals[1];
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(-12 * math.pi / 180);
  for (final (x, y, w, h) in const [
    (-5.0, -3.0, 12.0, 9.0),
    (5.0, -3.0, 12.0, 9.0),
    (-3.5, 3.0, 7.0, 6.0),
    (3.5, 3.0, 7.0, 6.0),
  ]) {
    _shape(
      canvas,
      Path()
        ..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
      wing,
      .9,
    );
  }
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-.8, -6, 1.6, 12),
        const Radius.circular(.8),
      ),
      _fill(_C.ink),
    )
    ..restore();
}

/// The whole garden: sky, sun, hills, the lawn and the fenced bed with
/// this month's flowers. Drawn on a 360 × 740 stage, scaled to fit and
/// standing on the bottom edge; sky and lawn stretch to fill the rest.
class GardenScenePainter extends CustomPainter {
  GardenScenePainter({required this.plants, required this.today});

  final List<BedPlant> plants;

  /// Today's flower, ringed on the soil; `null` when today has none.
  final BedPlant? today;

  static const _stage = Size(360, 740);

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / _stage.width, size.height / _stage.height);
    final dx = (size.width - _stage.width * k) / 2;
    final dy = size.height - _stage.height * k;
    // What the screen shows, in stage units.
    final left = -dx / k, right = (size.width - dx) / k, top = -dy / k;
    const bottom = 760.0;
    canvas
      ..save()
      ..translate(dx, dy)
      ..scale(k);

    const hz = 340.0, cx = 180.0, cy = 500.0, r = 150.0, ry = 64.0;

    final sky = Rect.fromLTRB(left, top, right, bottom);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_C.skyTop, _C.skyBottom],
        ).createShader(Rect.fromLTRB(left, math.min(top, 0), right, hz)),
    );

    const sun = Offset(276, 190);
    canvas
      ..drawCircle(
        sun,
        52,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _C.halo.withValues(alpha: .9),
              _C.halo.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: sun, radius: 52)),
      )
      ..drawCircle(sun, 17, _fill(_C.sun));
    _cloud(canvas, 40, 205, 1);
    _cloud(canvas, 200, 250, .7);

    double ridge(double x, double base, double amp, double f, double ph) =>
        base +
        math.sin(x * f + ph) * amp +
        math.sin(x * f * 2.3 + ph * 2) * amp * .35;
    void hill(Color c, double base, double amp, double f, double ph) {
      final path = Path()..moveTo(left - 10, bottom);
      for (var x = left - 10; x <= right + 10; x += 6) {
        path.lineTo(x, ridge(x, base, amp, f, ph));
      }
      path
        ..lineTo(right + 10, bottom)
        ..close();
      canvas.drawPath(path, _fill(c));
    }

    hill(_C.hillFar, hz - 28, 12, .014, 1.1);
    for (var i = 0; i < 7; i++) {
      final x = 20 + i * 52 + _rnd(i, 11) * 20;
      final y = ridge(x, hz - 28, 12, .014, 1.1) + 4;
      final s = .7 + _rnd(i, 12) * .4;
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 1.5 * s, y - 12 * s, 3 * s, 12 * s),
            Radius.circular(1.5 * s),
          ),
          _fill(_C.trunk),
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(x, y - 18 * s),
            width: 18 * s,
            height: 22 * s,
          ),
          _fill(_C.tree),
        );
    }
    hill(_C.hillNear, hz - 4, 9, .018, 2.6);

    final lawn = Path()
      ..moveTo(left - 10, hz + 12)
      ..quadraticBezierTo(180, hz - 6, right + 10, hz + 12)
      ..lineTo(right + 10, bottom)
      ..lineTo(left - 10, bottom)
      ..close();
    canvas.drawPath(
      lawn,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_C.lawnTop, _C.lawnBottom],
        ).createShader(Rect.fromLTRB(left, hz, right, _stage.height)),
    );
    for (var i = 0; i < 46; i++) {
      final y = hz + 20 + math.pow(_rnd(i, 21), 1.3) * 380;
      final x = _rnd(i, 22) * 360;
      final a = math.atan2((y - cy) / ry, (x - cx) / r);
      final d = math.sqrt(
        math.pow((x - cx) / r, 2) + math.pow((y - cy) / ry, 2),
      );
      if (d < bedEdge(a) * 1.25) continue;
      _tuft(canvas, x, y, .5 + (y - hz) / 380);
    }

    for (final (x, y, rad) in const [
      (180.0, 712.0, 30.0),
      (166.0, 664.0, 25.0),
      (184.0, 622.0, 21.0),
      (178.0, 592.0, 16.0),
    ]) {
      final stone = Rect.fromCenter(
        center: Offset(x, y),
        width: rad * 2,
        height: rad * .76,
      );
      canvas
        ..drawOval(
          stone.shift(const Offset(0, 3)),
          _fill(const Color(0x1F000000)),
        )
        ..drawOval(stone, _fill(_C.stone))
        ..drawOval(stone, _line(_C.ink.withValues(alpha: .25), 1));
    }

    paintBed(
      canvas,
      cx: cx,
      cy: cy,
      r: r - 8,
      ry: ry - 5,
      fence: 20,
      plants: plants,
      backScale: .6,
      frontScale: .9,
      gate: true,
      shaded: true,
      ringed: today,
      soilDots: 70,
    );

    for (var i = 0; i < 12; i++) {
      final a = .2 + i * (math.pi - .4) / 11;
      if ((a - math.pi / 2).abs() < .3) continue;
      final at = _onBed(cx, cy, r + 16, ry + 12, a);
      _tuft(canvas, at.dx, at.dy + 3, .9);
    }
    _bush(canvas, 20, 700, 1.1);
    _bush(canvas, 318, 640, .8);
    _butterfly(canvas, const Offset(262, 404));
    canvas.restore();
  }

  @override
  bool shouldRepaint(GardenScenePainter old) =>
      old.today != today || !_samePlants(old.plants, plants);

  static bool _samePlants(List<BedPlant> a, List<BedPlant> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// One month's bed on its own, fenced, on a patch of lawn: a past garden
/// in the list of gardens.
class MonthBedPainter extends CustomPainter {
  MonthBedPainter(this.plants);

  final List<BedPlant> plants;

  static const _stage = Size(340, 210);

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / _stage.width, size.height / _stage.height);
    canvas
      ..save()
      ..translate(
        (size.width - _stage.width * k) / 2,
        (size.height - _stage.height * k) / 2,
      )
      ..scale(k);
    paintBed(
      canvas,
      cx: 170,
      cy: 122,
      r: 138,
      ry: 56,
      fence: 18,
      plants: plants,
      backScale: .6,
      frontScale: .9,
      shaded: true,
      soilDots: 50,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(MonthBedPainter old) => old.plants != plants;
}

/// The mark on the button to the gardens of earlier months: two little
/// beds on cards, one leaning behind the other.
class GardensMark extends CustomPainter {
  const GardensMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 40);
    void card(double turn, Offset at, Color lawn) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(turn);
      final face = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -10, 24, 20),
        const Radius.circular(5),
      );
      final soil = Rect.fromCenter(
        center: const Offset(0, 3),
        width: 16,
        height: 7,
      );
      canvas
        ..drawRRect(face, _fill(lawn))
        ..drawRRect(face, _line(_C.ink, 1.6))
        ..drawOval(soil, _fill(_C.soil))
        ..drawOval(soil, _line(_C.ink, 1.1))
        ..drawLine(const Offset(0, 2), const Offset(0, -4), _line(_C.stem, 1.6))
        ..drawCircle(const Offset(0, -5), 2.6, _fill(_C.petals[1]))
        ..drawCircle(const Offset(0, -5), 2.6, _line(_C.ink, 1))
        ..restore();
    }

    card(-.22, const Offset(16, 17), _C.lawnBottom);
    card(.12, const Offset(23, 23), _C.lawnTop);
  }

  @override
  bool shouldRepaint(GardensMark old) => false;
}
