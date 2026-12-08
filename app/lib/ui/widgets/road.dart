import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Shapes of the mode icons, each borrowed from a real road sign.
enum SignKind {
  guide, // green guide sign (Learn)
  octagon, // red stop octagon with "G1" (Mock exam)
  yieldHeart, // inverted yield triangle with a heart (Survival)
  clock, // yellow round sign with a clock (Time attack)
  warning, // yellow diamond with "!" (Mistakes)
  service, // blue service sign with a book (Rules)
  construction, // orange diamond with a sign post (Signs)
}

class SignIcon extends StatelessWidget {
  final SignKind kind;
  final double size;
  const SignIcon(this.kind, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _SignPainter(kind)),
  );
}

class _SignPainter extends CustomPainter {
  final SignKind kind;
  _SignPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44);
    final white = Paint()..color = Colors.white;
    final ink = Paint()..color = AppColors.asphalt;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case SignKind.guide:
        _rr(
          canvas,
          const Rect.fromLTWH(2, 6, 40, 32),
          6,
          Paint()..color = AppColors.green,
        );
        _rr(
          canvas,
          const Rect.fromLTWH(5, 9, 34, 26),
          4,
          stroke(Colors.white, 2),
        );
        canvas.drawPath(
          Path()
            ..moveTo(15, 16)
            ..lineTo(25, 16)
            ..lineTo(29, 20)
            ..lineTo(29, 28)
            ..lineTo(15, 28)
            ..close(),
          stroke(Colors.white, 2),
        );
      case SignKind.octagon:
        canvas.drawPath(_octagon(22, 22, 20), Paint()..color = AppColors.red);
        canvas.drawPath(_octagon(22, 22, 17.5), stroke(Colors.white, 2));
        _text(canvas, 'G1', 13, Colors.white, const Offset(22, 22));
      case SignKind.yieldHeart:
        canvas.drawPath(
          Path()
            ..moveTo(3, 6)
            ..lineTo(41, 6)
            ..lineTo(22, 40)
            ..close(),
          Paint()..color = AppColors.red,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 11)
            ..lineTo(32, 11)
            ..lineTo(22, 29)
            ..close(),
          white,
        );
        canvas.drawPath(_heart(22, 18.5, 4.2), Paint()..color = AppColors.red);
      case SignKind.clock:
        canvas.drawCircle(
          const Offset(22, 22),
          20,
          Paint()..color = AppColors.yellow,
        );
        canvas.drawCircle(
          const Offset(22, 22),
          17,
          stroke(AppColors.asphalt, 2),
        );
        canvas.drawPath(
          Path()
            ..moveTo(22, 12)
            ..lineTo(22, 22)
            ..lineTo(29, 26),
          stroke(AppColors.asphalt, 3),
        );
      case SignKind.warning:
        canvas.drawPath(
          _diamond(22, 22, 21),
          Paint()..color = AppColors.yellow,
        );
        canvas.drawPath(_diamond(22, 22, 17), stroke(AppColors.asphalt, 2));
        canvas.drawLine(
          const Offset(22, 13),
          const Offset(22, 25),
          stroke(AppColors.asphalt, 3.5),
        );
        canvas.drawCircle(const Offset(22, 31), 2.2, ink);
      case SignKind.service:
        _rr(
          canvas,
          const Rect.fromLTWH(2, 6, 40, 32),
          6,
          Paint()..color = AppColors.blue,
        );
        canvas.drawPath(
          Path()
            ..addRect(const Rect.fromLTWH(12, 14, 9, 16))
            ..addRect(const Rect.fromLTWH(23, 14, 9, 16)),
          stroke(Colors.white, 2),
        );
      case SignKind.construction:
        canvas.drawPath(
          _diamond(22, 22, 21),
          Paint()..color = AppColors.orange,
        );
        canvas.drawPath(_diamond(22, 22, 17), stroke(AppColors.asphalt, 2));
        canvas.drawLine(
          const Offset(22, 15),
          const Offset(22, 31),
          stroke(AppColors.asphalt, 2.6),
        );
        _rr(canvas, const Rect.fromLTWH(15, 14, 14, 7), 1.5, ink);
    }
  }

  Path _octagon(double cx, double cy, double r) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final a = pi / 8 + i * pi / 4;
      final o = Offset(cx + r * cos(a), cy + r * sin(a));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  Path _diamond(double cx, double cy, double r) => Path()
    ..moveTo(cx, cy - r)
    ..lineTo(cx + r, cy)
    ..lineTo(cx, cy + r)
    ..lineTo(cx - r, cy)
    ..close();

  Path _heart(double cx, double cy, double r) => Path()
    ..moveTo(cx, cy + r * 1.1)
    ..cubicTo(
      cx - r * 2.2,
      cy - r * 0.2,
      cx - r * 0.9,
      cy - r * 1.9,
      cx,
      cy - r * 0.6,
    )
    ..cubicTo(
      cx + r * 0.9,
      cy - r * 1.9,
      cx + r * 2.2,
      cy - r * 0.2,
      cx,
      cy + r * 1.1,
    )
    ..close();

  void _rr(Canvas c, Rect r, double rad, Paint p) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(rad)), p);

  void _text(Canvas c, String t, double size, Color color, Offset center) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: size,
          height: 1,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2 - 1));
  }

  @override
  bool shouldRepaint(_SignPainter old) => old.kind != kind;
}

/// Progress drawn as a road: asphalt, yellow dashed centre line,
/// a little yellow car driving towards a chequered flag.
class RoadBar extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final Color? fill; // travelled part
  final bool flag;
  const RoadBar({
    super.key,
    required this.value,
    this.height = 28,
    this.fill,
    this.flag = true,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        height: height,
        child: CustomPaint(
          painter: _RoadPainter(
            value: v,
            road: pal.road,
            fill: fill ?? AppColors.green,
            flag: flag,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  final double value;
  final Color road, fill;
  final bool flag;
  _RoadPainter({
    required this.value,
    required this.road,
    required this.fill,
    required this.flag,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final r = Radius.circular(h / 2);
    final full = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.drawRRect(full, Paint()..color = road);

    final carW = h * 1.2;
    final travel = size.width - carW - (flag ? h * 0.9 : h * 0.3);
    final carX = h * 0.15 + travel * value;
    if (value > 0) {
      canvas.save();
      canvas.clipRRect(full);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, carX + carW * 0.5, h), r),
        Paint()..color = fill,
      );
      canvas.restore();
    }

    // dashed centre line
    final dash = Paint()
      ..color = AppColors.yellow
      ..strokeWidth = max(1.5, h * 0.07);
    final y = h / 2;
    for (
      var x = h * 0.5;
      x < size.width - h * (flag ? 1.1 : 0.5);
      x += h * 0.65
    ) {
      canvas.drawLine(Offset(x, y), Offset(x + h * 0.36, y), dash);
    }

    if (flag) _flag(canvas, Offset(size.width - h * 0.8, h * 0.22), h * 0.56);
    _car(canvas, Offset(carX, h * 0.15), carW, h * 0.7);
  }

  void _flag(Canvas canvas, Offset o, double s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(o & Size(s, s), Radius.circular(s * 0.18)),
      Paint()..color = Colors.white,
    );
    final c = s / 4;
    final ink = Paint()..color = AppColors.asphalt;
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        if ((i + j).isEven) {
          canvas.drawRect(Rect.fromLTWH(o.dx + i * c, o.dy + j * c, c, c), ink);
        }
      }
    }
  }

  void _car(Canvas canvas, Offset o, double w, double h) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(o.dx, o.dy, w * 0.9, h),
      Radius.circular(h * 0.38),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.yellow);
    canvas.drawRRect(
      body,
      Paint()
        ..color = AppColors.asphalt
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.2, h * 0.1),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx + w * 0.48, o.dy + h * 0.2, w * 0.24, h * 0.6),
        Radius.circular(h * 0.1),
      ),
      Paint()..color = AppColors.asphalt,
    );
    final light = Paint()..color = const Color(0xFFFFF6C9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx + w * 0.88, o.dy + h * 0.1, w * 0.1, h * 0.22),
        Radius.circular(1),
      ),
      light,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx + w * 0.88, o.dy + h * 0.68, w * 0.1, h * 0.22),
        Radius.circular(1),
      ),
      light,
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.value != value || old.road != road || old.fill != fill;
}

/// Speedometer gauge for "G1 readiness".
class SpeedGauge extends StatelessWidget {
  final double value; // 0..1
  final double width;
  const SpeedGauge({super.key, required this.value, this.width = 120});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutBack,
      builder: (context, v, _) => SizedBox(
        width: width,
        height: width * 0.6,
        child: CustomPaint(
          painter: _GaugePainter(
            value: v,
            track: pal.track,
            needle: pal.text,
            arc: pal.success,
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color track, needle, arc;
  _GaugePainter({
    required this.value,
    required this.track,
    required this.needle,
    required this.arc,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120);
    const c = Offset(60, 62);
    final rect = Rect.fromCircle(center: c, radius: 50);
    Paint stroke(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, pi, pi, false, stroke(track));
    final v = value.clamp(0.0, 1.0);
    if (v > 0.005) canvas.drawArc(rect, pi, pi * v, false, stroke(arc));
    final a = pi + pi * value.clamp(-0.05, 1.05);
    canvas.drawLine(
      c,
      c + Offset(cos(a), sin(a)) * 36,
      Paint()
        ..color = needle
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 6, Paint()..color = needle);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.track != track || old.needle != needle;
}

/// Turn-signal chevrons (»), used as the streak icon.
class BlinkerIcon extends StatelessWidget {
  final Color color;
  final double size;
  const BlinkerIcon({super.key, required this.color, this.size = 18});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BlinkerPainter(color)),
  );
}

class _BlinkerPainter extends CustomPainter {
  final Color color;
  _BlinkerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(5, 6)
        ..lineTo(11, 12)
        ..lineTo(5, 18)
        ..moveTo(13, 6)
        ..lineTo(19, 12)
        ..lineTo(13, 18),
      p,
    );
  }

  @override
  bool shouldRepaint(_BlinkerPainter old) => old.color != color;
}
