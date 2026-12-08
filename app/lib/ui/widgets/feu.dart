import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

/// The six moods of Feu, the traffic-light mascot.
enum FeuMood { idle, happy, think, wrong, combo, party }

/// Feu, the animated traffic-light mascot. Its lit lamp is its face:
/// green when happy, yellow when thinking, red after a mistake.
class Feu extends StatefulWidget {
  final FeuMood mood;
  final double height;
  final String? semanticLabel;

  /// Forces the lamp levels [red, yellow, green] (0..1), e.g. for the intro.
  final List<double>? lamps;

  /// Hide the face (eyes, mouth and glow), e.g. while the lamps light up.
  final bool face;

  /// Rim colour; by default a light rim is used on dark themes only.
  final Color? outline;

  /// false = a still image (used to export the app icon).
  final bool animate;

  const Feu({
    super.key,
    required this.mood,
    this.height = 120,
    this.semanticLabel,
    this.lamps,
    this.face = true,
    this.outline,
    this.animate = true,
  });

  /// Width/height ratio of the drawing (view box 220 x 360).
  static const aspect = 220 / 360;

  @override
  State<Feu> createState() => _FeuState();
}

/// Static targets of a mood (what the transition animates towards).
class _Pose {
  final double faceY, armL, armR, lampR, lampY, lampG;
  final Color glow;
  const _Pose(
    this.faceY,
    this.armL,
    this.armR,
    this.lampR,
    this.lampY,
    this.lampG,
    this.glow,
  );

  static _Pose of(FeuMood m) => switch (m) {
    FeuMood.idle => const _Pose(214, 0, 0, 0, 0, 1, AppColors.lampGreen),
    FeuMood.happy => const _Pose(214, 140, -140, 0, 0, 1, AppColors.lampGreen),
    FeuMood.think => const _Pose(139, 0, 125, 0, 1, 0, AppColors.lampYellow),
    FeuMood.wrong => const _Pose(64, -20, 20, 1, 0, 0, AppColors.lampRed),
    FeuMood.combo ||
    FeuMood.party => const _Pose(214, 140, -140, 1, 1, 1, AppColors.lampGreen),
  };

  static _Pose lerp(_Pose a, _Pose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return _Pose(
      l(a.faceY, b.faceY),
      l(a.armL, b.armL),
      l(a.armR, b.armR),
      l(a.lampR, b.lampR),
      l(a.lampY, b.lampY),
      l(a.lampG, b.lampG),
      Color.lerp(a.glow, b.glow, t)!,
    );
  }
}

class _FeuState extends State<Feu> with TickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  )..value = 1;
  late _Pose _from = _Pose.of(widget.mood);
  late _Pose _to = _from;
  double _moodStart = 0; // loops restart when the mood changes

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _seconds.value = elapsed.inMicroseconds / 1e6;
      // Resting Feu freezes after a while: no redraw (and no battery) while
      // nobody plays. Any mood change wakes him up.
      if (widget.mood == FeuMood.idle && _seconds.value - _moodStart > 20) {
        _ticker.stop();
      }
    });
    if (widget.animate) _ticker.start();
  }

  @override
  void didUpdateWidget(Feu old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _from = _Pose.lerp(
        _from,
        _to,
        Curves.easeOutBack.transform(_transition.value).clamp(0, 1.2),
      );
      _to = _Pose.of(widget.mood);
      if (widget.animate && !_ticker.isActive) {
        _seconds.value = 0; // a restarted ticker counts from zero again
        _ticker.start();
      }
      _moodStart = _seconds.value;
      _transition.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _transition.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: SizedBox(
        height: widget.height,
        width: widget.height * Feu.aspect,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _FeuPainter(
              repaint: Listenable.merge([_seconds, _transition]),
              mood: widget.mood,
              lamps: widget.lamps,
              face: widget.face,
              // a light rim keeps the dark body visible on dark backgrounds
              outline:
                  widget.outline ??
                  (Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF6A6C8E)
                      : null),
              seconds: () => _seconds.value - _moodStart,
              pose: () => _Pose.lerp(
                _from,
                _to,
                Curves.easeOutBack.transform(_transition.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Piecewise-linear keyframes: [(time 0..1, value)].
double _kf(double p, List<(double, double)> frames) {
  if (p <= frames.first.$1) return frames.first.$2;
  for (var i = 1; i < frames.length; i++) {
    final (t1, v1) = frames[i];
    final (t0, v0) = frames[i - 1];
    if (p <= t1) {
      final k = t1 == t0 ? 1.0 : (p - t0) / (t1 - t0);
      return v0 + (v1 - v0) * Curves.easeInOut.transform(k);
    }
  }
  return frames.last.$2;
}

double _phase(double s, double period, [double delay = 0]) {
  final x = (s - delay) / period;
  return x - x.floorToDouble();
}

class _FeuPainter extends CustomPainter {
  final FeuMood mood;
  final Color? outline;
  final List<double>? lamps;
  final bool face;
  final double Function() seconds;
  final _Pose Function() pose;

  _FeuPainter({
    required Listenable repaint,
    required this.mood,
    this.outline,
    this.lamps,
    this.face = true,
    required this.seconds,
    required this.pose,
  }) : super(repaint: repaint);

  static const _ink = AppColors.asphalt;

  @override
  void paint(Canvas canvas, Size size) {
    final s = max(0.0, seconds());
    final p = pose();
    final scale = size.height / 360;
    canvas.save();
    canvas.scale(scale);
    canvas.translate(40, 40); // view box starts at (-40, -40)

    if (mood == FeuMood.party) _confetti(canvas, s);

    // pole (does not move)
    _rrect(
      canvas,
      const Rect.fromLTWH(62, 262, 16, 38),
      4,
      Paint()..color = AppColors.pole,
    );

    // ---- body transform around the feet (70, 300)
    canvas.save();
    _bodyTransform(canvas, s);

    _arm(canvas, const Offset(22, 150), 'L', p.armL + _wave(s, left: true));
    _arm(canvas, const Offset(118, 150), 'R', p.armR + _wave(s, left: false));

    if (outline != null) {
      _rrect(
        canvas,
        const Rect.fromLTWH(17, 11, 106, 256),
        37,
        Paint()..color = outline!,
      );
    }
    _rrect(
      canvas,
      const Rect.fromLTWH(20, 14, 100, 250),
      34,
      Paint()..color = _ink,
    );
    _rrect(
      canvas,
      const Rect.fromLTWH(30, 28, 8, 64),
      4,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    // glow behind the face lamp
    final glowAlpha = switch (mood) {
      FeuMood.idle || FeuMood.think || FeuMood.wrong => 0.2,
      _ => 0.16 + 0.34 * (0.5 - 0.5 * cos(2 * pi * s / 1.1)),
    };
    if (face) {
      canvas.drawCircle(
        Offset(70, p.faceY),
        42,
        Paint()..color = p.glow.withValues(alpha: glowAlpha),
      );
    }

    // lamps: dark base + bright overlay
    const lampY = [64.0, 139.0, 214.0];
    const lampC = [
      AppColors.lampRed,
      AppColors.lampYellow,
      AppColors.lampGreen,
    ];
    final levels = _lampLevels(s, p);
    for (var i = 0; i < 3; i++) {
      final c = Offset(70, lampY[i]);
      canvas.drawCircle(c, 30, Paint()..color = AppColors.lampOff);
      if (levels[i] > 0.01) {
        canvas.drawCircle(
          c,
          30,
          Paint()..color = lampC[i].withValues(alpha: levels[i]),
        );
      }
    }

    if (face) _face(canvas, s, p.faceY);

    if (mood == FeuMood.think) _thinkDots(canvas, s);
    canvas.restore();

    if (mood == FeuMood.combo || mood == FeuMood.party) _sparkles(canvas, s);
    canvas.restore();
  }

  // ------------------------------------------------------------ body motion
  void _bodyTransform(Canvas canvas, double s) {
    double tx = 0, ty = 0, rot = 0, sx = 1, sy = 1;
    switch (mood) {
      case FeuMood.idle:
        final f = 0.5 - 0.5 * cos(2 * pi * s / 3);
        sx = 1 + 0.02 * f;
        sy = 1 - 0.02 * f;
      case FeuMood.happy:
      case FeuMood.party:
        final ph = _phase(s, mood == FeuMood.party ? 0.8 : 1.1);
        ty = _kf(ph, const [(0, 0), (.12, 0), (.32, -36), (.5, 0), (1, 0)]);
        sx = _kf(ph, const [
          (0, 1),
          (.12, 1.08),
          (.32, .95),
          (.5, 1.07),
          (.62, 1),
          (1, 1),
        ]);
        sy = _kf(ph, const [
          (0, 1),
          (.12, .9),
          (.32, 1.06),
          (.5, .93),
          (.62, 1),
          (1, 1),
        ]);
      case FeuMood.think:
        rot = 4 * sin(2 * pi * s / 2.6);
      case FeuMood.wrong:
        final ph = _phase(s, 1.8);
        tx = _kf(ph, const [
          (0, 0),
          (.06, -11),
          (.12, 10),
          (.18, -8),
          (.24, 6),
          (.3, 0),
          (1, 0),
        ]);
        rot = _kf(ph, const [
          (0, 0),
          (.06, -3),
          (.12, 3),
          (.18, -2),
          (.24, 1),
          (.3, 0),
          (1, 0),
        ]);
        ty = _kf(ph, const [(0, 0), (.3, 0), (.42, 5), (.88, 5), (1, 0)]);
        sx = _kf(ph, const [(0, 1), (.3, 1), (.42, 1.02), (.88, 1.02), (1, 1)]);
        sy = _kf(ph, const [(0, 1), (.3, 1), (.42, .96), (.88, .96), (1, 1)]);
      case FeuMood.combo:
        final ph = _phase(s, 1.0);
        ty = _kf(ph, const [
          (0, 0),
          (.2, -22),
          (.4, 0),
          (.6, -14),
          (.8, 0),
          (1, 0),
        ]);
        rot = _kf(ph, const [
          (0, 0),
          (.2, -9),
          (.4, 8),
          (.6, -5),
          (.8, 0),
          (1, 0),
        ]);
    }
    canvas.translate(70 + tx, 300 + ty);
    canvas.rotate(rot * pi / 180);
    canvas.scale(sx, sy);
    canvas.translate(-70, -300);
  }

  double _wave(double s, {required bool left}) {
    if (mood != FeuMood.happy &&
        mood != FeuMood.combo &&
        mood != FeuMood.party) {
      return 0;
    }
    final w = 10 - 10 * cos(2 * pi * s / 0.5); // 0..20
    return left ? -w : w;
  }

  void _arm(Canvas canvas, Offset shoulder, String side, double deg) {
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(deg * pi / 180);
    canvas.translate(-shoulder.dx, -shoulder.dy);
    final path = side == 'L'
        ? (Path()
            ..moveTo(22, 150)
            ..quadraticBezierTo(4, 160, 8, 180))
        : (Path()
            ..moveTo(118, 150)
            ..quadraticBezierTo(136, 160, 132, 180));
    if (outline != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = outline!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  List<double> _lampLevels(double s, _Pose p) {
    if (lamps != null) return lamps!;
    if (mood == FeuMood.combo || mood == FeuMood.party) {
      final period = mood == FeuMood.party ? 0.45 : 0.9;
      double chase(double delay) => _phase(s, period, delay) < 0.3 ? 1.0 : 0.06;
      // green first, then yellow, then red
      return [chase(period * 2 / 3), chase(period / 3), chase(0)];
    }
    return [p.lampR.clamp(0, 1), p.lampY.clamp(0, 1), p.lampG.clamp(0, 1)];
  }

  // ------------------------------------------------------------------ face
  void _face(Canvas canvas, double s, double faceY) {
    canvas.save();
    canvas.translate(0, faceY);
    final stroke = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = _ink;

    final arcEyes = mood == FeuMood.combo || mood == FeuMood.party;
    if (arcEyes) {
      canvas.drawPath(
        Path()
          ..moveTo(53, -5)
          ..quadraticBezierTo(59, -14, 65, -5)
          ..moveTo(75, -5)
          ..quadraticBezierTo(81, -14, 87, -5),
        stroke,
      );
    } else {
      var ex = 0.0, ey = 0.0, blink = 1.0;
      if (mood == FeuMood.think) {
        final ph = _phase(s, 2.6);
        ex = _kf(ph, const [(0, 0), (.25, -5), (.55, 5), (.8, 0), (1, 0)]);
        ey = _kf(ph, const [(0, 0), (.25, -3), (.55, -4), (.8, -5), (1, 0)]);
      } else if (mood != FeuMood.wrong) {
        final ph = _phase(s + 1.2, 3.6);
        blink = _kf(ph, const [(0, 1), (.9, 1), (.94, .1), (.98, 1), (1, 1)]);
      }
      for (final x in const [59.0, 81.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x + ex, -8 + ey),
            width: 9.6,
            height: 9.6 * blink,
          ),
          fill,
        );
      }
    }

    // brows
    final brows = switch (mood) {
      FeuMood.think =>
        Path()
          ..moveTo(56, -20)
          ..lineTo(66, -22),
      FeuMood.wrong =>
        Path()
          ..moveTo(53, -16)
          ..lineTo(64, -11)
          ..moveTo(87, -16)
          ..lineTo(76, -11),
      _ => null,
    };
    if (brows != null) canvas.drawPath(brows, stroke..strokeWidth = 3.5);
    stroke.strokeWidth = 4;

    // mouth
    switch (mood) {
      case FeuMood.idle:
        canvas.drawPath(
          Path()
            ..moveTo(61, 6)
            ..quadraticBezierTo(70, 13, 79, 6),
          stroke,
        );
      case FeuMood.happy:
        canvas.drawPath(
          Path()
            ..moveTo(57, 5)
            ..quadraticBezierTo(70, 20, 83, 5),
          stroke,
        );
      case FeuMood.think:
        canvas.drawLine(const Offset(62, 12), const Offset(78, 9), stroke);
      case FeuMood.wrong:
        canvas.drawPath(
          Path()
            ..moveTo(60, 16)
            ..quadraticBezierTo(70, 6, 80, 16),
          stroke,
        );
        _sweat(canvas, s);
      case FeuMood.combo:
      case FeuMood.party:
        final open = Path()
          ..moveTo(56, 4)
          ..quadraticBezierTo(70, 24, 84, 4)
          ..close();
        canvas.drawPath(open, fill);
        canvas.drawPath(open, stroke);
    }
    canvas.restore();
  }

  void _sweat(Canvas canvas, double s) {
    final ph = _phase(s, 1.8);
    final dy = _kf(ph, const [(0, -4), (.8, 16), (1, 20)]);
    final a = _kf(ph, const [(0, 0), (.2, 1), (.8, 1), (1, 0)]);
    final drop = Path()
      ..moveTo(94, -20 + dy)
      ..quadraticBezierTo(99, -11 + dy, 94, -7 + dy)
      ..quadraticBezierTo(89, -11 + dy, 94, -20 + dy)
      ..close();
    canvas.drawPath(
      drop,
      Paint()..color = const Color(0xFF6EC6FF).withValues(alpha: a),
    );
  }

  void _thinkDots(Canvas canvas, double s) {
    const dots = [(134.0, 96.0, 5.0), (148.0, 80.0, 6.5), (164.0, 60.0, 8.0)];
    for (var i = 0; i < dots.length; i++) {
      final ph = _phase(s, 1.2, i * 0.2);
      final k = 0.5 - 0.5 * cos(2 * pi * ph);
      final (x, y, r) = dots[i];
      canvas.drawCircle(
        Offset(x, y),
        r * (0.7 + 0.4 * k),
        Paint()
          ..color = AppColors.lampYellow.withValues(alpha: 0.25 + 0.75 * k),
      );
    }
  }

  void _sparkles(Canvas canvas, double s) {
    const spots = [
      (-18.0, 40.0, AppColors.lampYellow, 0.0),
      (158.0, 70.0, AppColors.lampGreen, 0.3),
      (-10.0, 200.0, AppColors.lampGreen, 0.6),
      (162.0, 190.0, AppColors.lampYellow, 0.9),
    ];
    for (final (x, y, color, delay) in spots) {
      final ph = _phase(s, 1.2, delay);
      final sc = _kf(ph, const [(0, .2), (.3, 1.15), (.65, .6), (1, .6)]);
      final a = _kf(ph, const [(0, 0), (.3, 1), (.65, 0), (1, 0)]);
      if (a <= 0.01) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(ph * pi / 4);
      canvas.scale(sc);
      final star = Path()
        ..moveTo(0, -11)
        ..lineTo(3, -3)
        ..lineTo(11, 0)
        ..lineTo(3, 3)
        ..lineTo(0, 11)
        ..lineTo(-3, 3)
        ..lineTo(-11, 0)
        ..lineTo(-3, -3)
        ..close();
      canvas.drawPath(star, Paint()..color = color.withValues(alpha: a));
      canvas.restore();
    }
  }

  void _confetti(Canvas canvas, double s) {
    const colors = [
      AppColors.lampYellow,
      AppColors.lampGreen,
      AppColors.lampRed,
      AppColors.blue,
      AppColors.orange,
    ];
    for (var i = 0; i < 14; i++) {
      final delay = (i * 0.37) % 1.8;
      final ph = _phase(s, 1.8, delay);
      final y = -30 + ph * 360;
      final a = _kf(ph, const [(0, 0), (.1, 1), (.85, 1), (1, 0)]);
      canvas.save();
      canvas.translate(-30.0 + i * 15 + 3.5, y);
      canvas.rotate(ph * 7);
      _rrect(
        canvas,
        const Rect.fromLTWH(-3.5, -5.5, 7, 11),
        2,
        Paint()..color = colors[i % colors.length].withValues(alpha: a),
      );
      canvas.restore();
    }
  }

  void _rrect(Canvas canvas, Rect r, double radius, Paint paint) => canvas
      .drawRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)), paint);

  @override
  bool shouldRepaint(_FeuPainter old) =>
      old.mood != mood ||
      old.outline != outline ||
      old.face != face ||
      !listEquals(old.lamps, lamps);
}
