import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';

/// Question image on a white rounded "plate" so signs stay readable in dark mode.
/// Large images open full screen with pinch-to-zoom; list thumbnails keep their row's tap.
class QuestionImage extends StatelessWidget {
  final String path;
  final double maxHeight;
  const QuestionImage(this.path, {super.key, this.maxHeight = 200});

  bool get _zoomable => maxHeight >= 100;

  @override
  Widget build(BuildContext context) {
    final plate = Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7E4D8), width: 2),
      ),
      child: Image.asset(path, fit: BoxFit.contain),
    );
    if (!_zoomable) return plate;
    return GestureDetector(
      onTap: () => _openFull(context),
      child: Stack(
        children: [
          plate,
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: Color(0x99000000),
                shape: BoxShape.circle,
              ),
              child: const CustomPaint(painter: _ExpandIcon()),
            ),
          ),
        ],
      ),
    );
  }

  void _openFull(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (c) => GestureDetector(
        onTap: () => Navigator.of(c).pop(),
        onVerticalDragEnd: (_) => Navigator.of(c).pop(),
        child: InteractiveViewer(
          maxScale: 5,
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Image.asset(path, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

// Drawn instead of Icons.open_in_full: a new icon glyph would change the
// release's font asset, which a Shorebird patch cannot ship.
class _ExpandIcon extends CustomPainter {
  const _ExpandIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final w = size.width, a = w * 0.28, b = w * 0.72, h = w * 0.18;
    canvas.drawLine(Offset(a, b), Offset(b, a), p); // diagonal
    canvas.drawLine(Offset(b, a), Offset(b - h, a), p); // top-right head
    canvas.drawLine(Offset(b, a), Offset(b, a + h), p);
    canvas.drawLine(Offset(a, b), Offset(a + h, b), p); // bottom-left head
    canvas.drawLine(Offset(a, b), Offset(a, b - h), p);
  }

  @override
  bool shouldRepaint(_ExpandIcon old) => false;
}

/// Question text, with the localized fallback for sign-only questions.
String questionText(Question q, Lang lang) {
  final t = q.inLang(lang).text;
  return t.isEmpty ? S(lang).signQuestion : t;
}

/// Small rounded label.
class Pill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final Color? foreground; // text/icon colour when [color] is too light
  const Pill({
    super.key,
    this.icon,
    required this.label,
    required this.color,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: foreground ?? color),
            const SizedBox(width: 4),
          ],
          // long labels (Feu's teasing lines) wrap instead of overflowing
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: foreground ?? color,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded linear progress bar.
class Bar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const Bar({
    super.key,
    required this.value,
    required this.color,
    this.height = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: height,
          color: color,
          backgroundColor: color.withValues(alpha: 0.15),
        ),
      ),
    );
  }
}

/// Horizontal shake, replayed every time [trigger] changes.
class Shake extends StatelessWidget {
  final Object trigger;
  final bool active;
  final Widget child;
  const Shake({
    super.key,
    required this.trigger,
    required this.active,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!active) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(trigger),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      builder: (context, t, c) => Transform.translate(
        offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
        child: c,
      ),
      child: child,
    );
  }
}

/// Simple confetti burst, used when an exam is passed.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..forward();
  final _rnd = Random();
  late final List<_Piece> _pieces = List.generate(
    90,
    (_) => _Piece(
      x: _rnd.nextDouble(),
      speed: 0.6 + _rnd.nextDouble() * 0.8,
      drift: (_rnd.nextDouble() - 0.5) * 0.3,
      spin: _rnd.nextDouble() * 10,
      size: 6 + _rnd.nextDouble() * 8,
      color: Colors.primaries[_rnd.nextInt(Colors.primaries.length)],
    ),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _c.value),
        ),
      ),
    );
  }
}

class _Piece {
  final double x, speed, drift, spin, size;
  final Color color;
  _Piece({
    required this.x,
    required this.speed,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;
  _ConfettiPainter(this.pieces, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final fade = t > 0.75 ? (1 - t) / 0.25 : 1.0;
    for (final p in pieces) {
      final y = -0.1 + t * p.speed * 1.3;
      final x = p.x + p.drift * t + sin(t * 8 + p.spin) * 0.02;
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(t * p.spin);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 0.6,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// FR/EN switch shown on questions and flashcards.
class LangToggle extends StatelessWidget {
  final Lang lang;
  final VoidCallback onTap;
  const LangToggle({super.key, required this.lang, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: S(lang).switchLang,
      child: ActionChip(
        avatar: const Icon(Icons.translate_rounded, size: 18),
        label: Text(
          lang == Lang.fr ? 'FR' : 'EN',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        onPressed: onTap,
        shape: const StadiumBorder(),
      ),
    );
  }
}
