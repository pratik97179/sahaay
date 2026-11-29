// Pieces of the day screens (docs/design-system.md §3): Today, the
// reminder page and History.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahaay_design/sahaay_design.dart';

import '../../../core/launch/launch_handoff.dart';
import 'day_data.dart';

/// The medicine photo. A quick tap opens it; holding it prints it. A print
/// stays: holding a printed photo does nothing. Letting go early rolls back.
class HoldPhoto extends StatefulWidget {
  const HoldPhoto({
    required this.image,
    required this.takenAt,
    required this.canMark,
    required this.onPrint,
    required this.light,
    this.onTap,
    this.radius = 36,
    super.key,
  });
  final ImageProvider image;

  /// When it was printed, or `null` when it isn't.
  final String? takenAt;
  final bool canMark;
  final VoidCallback onPrint;
  final DayLight light;
  final VoidCallback? onTap;
  final double radius;
  @override
  State<HoldPhoto> createState() => _HoldPhotoState();
}

class _HoldPhotoState extends State<HoldPhoto> with TickerProviderStateMixin {
  // Hold progress, 0 to 1.
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    reverseDuration: const Duration(milliseconds: 220),
  )..addStatusListener(_onStatus);
  // The settled "taken" state, 0 (not taken) to 1 (taken), animated.
  late final AnimationController _state = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: _isTaken ? 1 : 0,
  );
  Timer? _press;

  bool get _isTaken => widget.takenAt != null;

  @override
  void didUpdateWidget(HoldPhoto old) {
    super.didUpdateWidget(old);
    final want = _isTaken ? 1.0 : 0.0;
    if (_state.value != want) {
      _state.animateTo(
        want,
        curve: want == 1 ? const Cubic(0.23, 1, 0.32, 1) : Curves.easeInOut,
      );
    }
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    HapticFeedback.mediumImpact();
    widget.onPrint();
    _hold.value = 0;
  }

  void _down(PointerDownEvent e) {
    _press = Timer(const Duration(milliseconds: 160), () {
      _press = null;
      if (widget.canMark && !_isTaken) _hold.forward();
    });
  }

  void _up(PointerUpEvent e) {
    if (_press != null) {
      _press!.cancel();
      _press = null;
      widget.onTap?.call();
    } else if (_hold.value > 0 && _hold.value < 1) {
      _hold.reverse();
    }
  }

  void _cancel(PointerCancelEvent e) {
    _press?.cancel();
    _press = null;
    if (_hold.value < 1) _hold.reverse();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    onPointerCancel: _cancel,
    child: AnimatedBuilder(
      animation: Listenable.merge([_hold, _state]),
      builder: (context, _) {
        // While holding, preview the print developing.
        final t = (_state.value + _hold.value * 0.6).clamp(0.0, 1.0);
        return _print(t, widget.takenAt ?? '');
      },
    ),
  );

  /// Print: taken turns the photo into an instant print — a paper frame
  /// develops around it, it tilts slightly as if set down, and the time is
  /// written on the strip.
  Widget _print(double t, String at) {
    const paper = Paper.sheet;
    return Transform.rotate(
      angle: -0.045 * t,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(Colors.transparent, paper, t),
          borderRadius: BorderRadius.circular(widget.radius * (1 - t * 0.75)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18 * t),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12 * t, 12 * t, 12 * t, 48 * t),
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              MedPhoto(
                image: widget.image,
                radius: widget.radius * (1 - t * 0.85),
                // The halo fades as the paper print develops.
                glow: 1 - t,
              ),
              Positioned(
                left: 4,
                right: 4,
                bottom: -40 * t,
                child: Opacity(
                  opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
                  child: Text(
                    'taken  ·  $at',
                    textAlign: TextAlign.center,
                    style: figtree(18, FontWeight.w700, Paper.ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _press?.cancel();
    _hold.dispose();
    _state.dispose();
    super.dispose();
  }
}

/// One quiet line about the mark: what to do, or when it was marked.
class TakenNote extends StatelessWidget {
  const TakenNote({
    required this.takenAt,
    required this.canMark,
    required this.light,
    super.key,
  });
  final String? takenAt;
  final bool canMark;
  final DayLight light;
  @override
  Widget build(BuildContext context) {
    final at = takenAt;
    if (!canMark && at == null) return const SizedBox(height: 22);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Text(
        at == null ? 'hold the photo to mark it taken' : 'taken at $at',
        key: ValueKey(at),
        style: figtree(
          16,
          FontWeight.w600,
          at == null ? light.soft : light.ink,
        ),
      ),
    );
  }
}

/// The day's ruler.
class RulerPainter extends CustomPainter {
  RulerPainter(
    this.hour,
    this.px,
    this.ink,
    this.soft,
    this.index,
    this.hours,
    this.marked,
    this.now,
    this.scaler,
    this.use24,
  );
  final double hour, px;
  final Color ink, soft;
  final int index;

  /// Each reminder's hour, in ruler order.
  final List<double> hours;

  /// The indexes of the printed reminders.
  final Set<int> marked;
  final double? now;
  final TextScaler scaler;
  final bool use24;

  /// Where the launch needle lands on a ruler laid out in [box] (global
  /// coordinates) at [hour]: its needle and the five nearest ticks on each
  /// side, drawn exactly as [paint] draws them.
  static LaunchLanding landing(Rect box, double hour, double px) {
    final cx = box.center.dx;
    final base = box.top + box.height * 0.55;
    LaunchLine tick(int q) {
      final major = q % 4 == 0;
      final len = major ? 26.0 : (q.isEven ? 15.0 : 9.0);
      return LaunchLine(
        x: cx + (q / 4 - hour) * px,
        top: base - len,
        bottom: base,
        width: major ? 2.2 : 1.4,
        alpha: major ? 0.75 : 0.3,
      );
    }

    final right = (hour * 4).floor() + 1;
    final left = (hour * 4).ceil() - 1;
    return LaunchLanding.ruler(
      needle: LaunchLine(x: cx, top: box.top, bottom: base + 2, width: 3.5),
      right: [for (var q = right; q < right + 5 && q <= 96; q++) tick(q)],
      left: [for (var q = left; q > left - 5 && q >= 0; q--) tick(q)],
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final base = size.height * 0.55;
    double x(double h) => cx + (h - hour) * px;
    final first = (hour - cx / px).floor() - 1;
    final last = (hour + cx / px).ceil() + 1;
    for (var q = first * 4; q <= last * 4; q++) {
      final h = q / 4;
      if (h < 0 || h > 24) continue;
      final major = q % 4 == 0;
      final half = q % 2 == 0;
      final len = major ? 26.0 : (half ? 15.0 : 9.0);
      canvas.drawLine(
        Offset(x(h), base - len),
        Offset(x(h), base),
        Paint()
          ..strokeWidth = major ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round
          ..color = ink.withValues(alpha: major ? 0.75 : 0.3),
      );
      if (major) {
        final hh = h.round() % 24;
        final label = use24
            ? hh.toString().padLeft(2, '0')
            : hh == 0
            ? 'midnight'
            : hh == 12
            ? 'noon'
            : '${hh % 12 == 0 ? 12 : hh % 12}${hh < 12 ? 'am' : 'pm'}';
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: figtree(13, FontWeight.w700, soft),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        tp.paint(canvas, Offset(x(h) - tp.width / 2, base + 8));
      }
    }
    // Each reminder on the ruler. Not yet due: a small dot. Due and not
    // printed: a ring. Printed: a tiny print.
    final inkPaint = Paint()..color = ink;
    for (var i = 0; i < hours.length; i++) {
      final c = Offset(x(hours[i]), base - 42);
      if (i == index) continue;
      if (marked.contains(i)) {
        final r = Rect.fromCenter(center: c, width: 14, height: 17);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2)),
          Paint()..color = Paper.sheet,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = ink,
        );
        canvas.drawRect(
          Rect.fromLTWH(r.left + 3, r.top + 3, r.width - 6, r.height - 8),
          inkPaint,
        );
      } else if (hours[i] <= (now ?? 24)) {
        canvas.drawCircle(
          c,
          7,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = ink,
        );
      } else {
        canvas.drawCircle(c, 4, Paint()..color = ink.withValues(alpha: 0.55));
      }
    }
    final n = now;
    if (n != null) {
      final nx = x(n);
      canvas.drawLine(
        Offset(nx, base - 30),
        Offset(nx, base + 4),
        Paint()
          ..strokeWidth = 2
          ..color = ink.withValues(alpha: 0.5),
      );
      final tp = TextPainter(
        text: TextSpan(text: 'now', style: figtree(12, FontWeight.w800, ink)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      tp.paint(canvas, Offset(nx - tp.width / 2, base - 70));
    }
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, base + 2),
      Paint()
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(RulerPainter old) =>
      old.hour != hour ||
      old.ink != ink ||
      old.index != index ||
      old.marked != marked ||
      old.hours != hours ||
      old.now != now ||
      old.scaler != scaler ||
      old.use24 != use24;
}

/// A small stack of prints: the way into History.
class HistoryButton extends StatelessWidget {
  const HistoryButton({required this.light, required this.onTap, super.key});
  final DayLight light;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'History',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 0, 12),
        child: Column(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CustomPaint(painter: PrintStack(light.ink)),
            ),
            const SizedBox(height: 4),
            Text('history', style: figtree(13, FontWeight.w700, light.ink)),
          ],
        ),
      ),
    ),
  );
}

/// The way into the garden: a small rounded paper card with an outlined
/// flower that floats over Today. Tapped, it opens the garden; dragged, it moves
/// anywhere on the screen and stays where it is let go.
class FloatingGardenButton extends ConsumerStatefulWidget {
  const FloatingGardenButton({required this.onTap, super.key});
  final VoidCallback onTap;
  @override
  ConsumerState<FloatingGardenButton> createState() =>
      _FloatingGardenButtonState();
}

class _FloatingGardenButtonState extends ConsumerState<FloatingGardenButton> {
  static const _size = 56.0;
  bool _lifted = false;

  @override
  Widget build(BuildContext context) {
    final spot = ref.watch(gardenButtonSpotProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, box) {
            // The room the card can move in, so it never leaves the screen.
            final room = Size(
              math.max(0, box.maxWidth - _size),
              math.max(0, box.maxHeight - _size),
            );
            void move(Offset by) {
              if (room.width == 0 || room.height == 0) return;
              ref
                  .read(gardenButtonSpotProvider.notifier)
                  .move(
                    Offset(
                      (spot.dx + by.dx / room.width).clamp(0.0, 1.0),
                      (spot.dy + by.dy / room.height).clamp(0.0, 1.0),
                    ),
                  );
            }

            return Stack(
              children: [
                Positioned(
                  left: spot.dx * room.width,
                  top: spot.dy * room.height,
                  child: Semantics(
                    button: true,
                    label: 'Garden',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: widget.onTap,
                      onPanStart: (_) => setState(() => _lifted = true),
                      onPanUpdate: (e) => move(e.delta),
                      onPanEnd: (_) => setState(() => _lifted = false),
                      onPanCancel: () => setState(() => _lifted = false),
                      child: AnimatedScale(
                        scale: _lifted ? 1.08 : 1,
                        duration: const Duration(milliseconds: 160),
                        curve: const Cubic(0.23, 1, 0.32, 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: _size,
                          height: _size,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Paper.sheet,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              // A warm marigold halo round the card.
                              BoxShadow(
                                color: GardenColours.petals[0].withValues(
                                  alpha: _lifted ? .5 : .38,
                                ),
                                blurRadius: _lifted ? 26 : 18,
                                spreadRadius: _lifted ? 3 : 1,
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: _lifted ? .14 : .08,
                                ),
                                blurRadius: _lifted ? 14 : 6,
                                offset: Offset(0, _lifted ? 6 : 2),
                              ),
                            ],
                          ),
                          child: const CustomPaint(painter: _GardenFlower()),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The garden button's flower, drawn as a doodle in outline only: a
/// leaning stem with one leaf, five uneven, rounded petals each outlined
/// in one of the button's colours with a small crease, and a loose loop
/// for the centre.
class _GardenFlower extends CustomPainter {
  const _GardenFlower();

  // Each petal is a little different, as if drawn by hand: how far it
  // reaches, how wide it is, and how far it turns from an even spacing.
  static const _reach = [1.0, .9, .97, .86, .94];
  static const _width = [1.0, .92, 1.06, .95, .9];
  static const _turn = [.06, -.08, .04, .1, -.05];

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    Paint pen(Color c, [double width = 2.2]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = c;
    final head = Offset(w * .5, h * .4);
    final green = pen(GardenColours.stem);
    canvas
      ..drawPath(
        Path()
          ..moveTo(w * .44, h * 1.02)
          ..cubicTo(w * .5, h * .86, w * .42, h * .74, head.dx, head.dy),
        green,
      )
      ..drawPath(
        Path()
          ..moveTo(w * .47, h * .86)
          ..cubicTo(w * .58, h * .9, w * .78, h * .84, w * .86, h * .7)
          ..cubicTo(w * .72, h * .66, w * .54, h * .72, w * .47, h * .86),
        green,
      )
      ..drawPath(
        Path()
          ..moveTo(w * .52, h * .84)
          ..quadraticBezierTo(w * .66, h * .8, w * .78, h * .73),
        pen(GardenColours.stem, 1.2),
      );
    final r = w * .085;
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5 + _turn[i];
      final l = w * .4 * _reach[i];
      final b = w * .15 * _width[i];
      final colour = GardenColours.buttonPetals[i];
      canvas
        ..save()
        ..translate(head.dx, head.dy)
        ..rotate(a)
        ..drawPath(
          Path()
            ..moveTo(r * .7, -b * .25)
            ..cubicTo(l * .35, -b * 1.15, l * 1.02, -b * 1.05, l, -b * .1)
            ..cubicTo(l * .98, b * .9, l * .4, b * 1.2, r * .7, b * .3),
          pen(colour),
        )
        ..drawLine(
          Offset(l * .42, 0),
          Offset(l * .72, -b * .08),
          pen(colour.withValues(alpha: .7), 1.3),
        )
        ..restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(head.dx + r, head.dy - r * .2)
        ..cubicTo(
          head.dx + r * 1.1,
          head.dy + r * 1.3,
          head.dx - r * 1.4,
          head.dy + r * 1.2,
          head.dx - r,
          head.dy - r * .3,
        )
        ..cubicTo(
          head.dx - r * .6,
          head.dy - r * 1.4,
          head.dx + r * 1.2,
          head.dy - r * 1.1,
          head.dx + r * .7,
          head.dy + r * .2,
        ),
      pen(GardenColours.centre, 2),
    );
  }

  @override
  bool shouldRepaint(_GardenFlower old) => false;
}

/// A small drawn medicine bottle: the way to the person's medicines.
class MedicinesButton extends StatelessWidget {
  const MedicinesButton({required this.light, required this.onTap, super.key});
  final DayLight light;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Your medicines',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 0, 12),
        child: Column(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CustomPaint(painter: _Bottle(light.ink)),
            ),
            const SizedBox(height: 4),
            Text('medicines', style: figtree(13, FontWeight.w700, light.ink)),
          ],
        ),
      ),
    ),
  );
}

class _Bottle extends CustomPainter {
  _Bottle(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    // The cap, then the body with a label band.
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.32, h * 0.1, w * 0.36, h * 0.16),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(cap, Paint()..color = ink);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.3, w * 0.52, h * 0.6),
      const Radius.circular(6),
    );
    canvas.drawRRect(body, Paint()..color = Paper.sheet);
    canvas.drawRRect(body, stroke);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.48, w * 0.52, h * 0.22),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_Bottle old) => old.ink != ink;
}

class PrintStack extends CustomPainter {
  PrintStack(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size s) {
    void print(double dx, double angle, double alpha) {
      canvas.save();
      canvas.translate(s.width / 2 + dx, s.height / 2);
      canvas.rotate(angle);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: s.width * 0.62,
        height: s.height * 0.76,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3)),
        Paint()..color = Paper.sheet,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ink.withValues(alpha: alpha),
      );
      canvas.drawRect(
        Rect.fromLTWH(r.left + 3, r.top + 3, r.width - 6, r.height * 0.62),
        Paint()..color = ink.withValues(alpha: alpha),
      );
      canvas.restore();
    }

    print(-5, -0.18, 0.45);
    print(4, 0.08, 1);
  }

  @override
  bool shouldRepaint(PrintStack old) => old.ink != ink;
}
