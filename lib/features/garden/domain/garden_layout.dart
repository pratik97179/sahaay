import 'dart:math' as math;

/// The garden bed's edge, as a share of its radii at angle [a]: an uneven,
/// amoeba-like round.
double bedEdge(double a) {
  const k = 2.2;
  return 1 +
      .09 * math.sin(3 * a + k) +
      .06 * math.sin(5 * a + 2 * k) +
      .035 * math.sin(8 * a + 3 * k);
}

/// Where the flowers of the first [count] days of a month grow, in the
/// bed's own units: `x` and `y` are shares of its two radii from its
/// centre. Day n always gets the nth point of the R2 sequence that falls
/// well inside the bed, so a spot never moves, and the flowers spread
/// evenly without ever lining up in a grid or a ring.
List<({double x, double y})> bedSpots(int count) {
  const a1 = 0.7548776662, a2 = 0.5698402910;
  final spots = <({double x, double y})>[];
  for (var m = 0; spots.length < count; m++) {
    final x = ((0.5 + a1 * m) % 1) * 2.4 - 1.2;
    final y = ((0.5 + a2 * m) % 1) * 2.4 - 1.2;
    final r = math.sqrt(x * x + y * y);
    if (r < bedEdge(math.atan2(y, x)) * .84) spots.add((x: x, y: y));
  }
  return spots;
}

/// A steady number in [0, 1) for [seed] and [salt]: the same every time,
/// so a day's flower always looks the same.
double gardenNoise(int seed, [int salt = 0]) {
  var t = (seed * 2654435761 + salt * 40503 + 0x6D2B79F5) & 0xFFFFFFFF;
  t = _imul(t ^ (t >>> 15), t | 1);
  t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
  return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
}

int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;
