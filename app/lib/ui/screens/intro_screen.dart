import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../theme.dart';
import '../widgets/feu.dart';

/// Shows a short intro over [child] at launch: Feu's lamps light up
/// red → yellow → green, then "Green Light" appears and the app fades in.
/// It continues the native splash (same asphalt background, lamps off).
class IntroGate extends StatefulWidget {
  final Widget child;
  final Duration duration;
  const IntroGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1900),
  });

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration)
        ..addListener(() => setState(() {}))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) setState(() => _done = true);
        });
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).fx.gameStart(); // "tic-tac"
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _skip() {
    if (!_done) _c.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final t = _c.value;
    final lit = t >= 0.5;
    final lamps = t < 0.12
        ? const [0.0, 0.0, 0.0]
        : t < 0.29
        ? const [1.0, 0.0, 0.0]
        : t < 0.5
        ? const [0.0, 1.0, 0.0]
        : null; // green with its face, from the mood
    final title = Curves.easeOut.transform(((t - 0.5) / 0.2).clamp(0.0, 1.0));
    final fadeOut = Curves.easeIn.transform(
      ((t - 0.85) / 0.15).clamp(0.0, 1.0),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: fadeOut > 0.5,
            child: Opacity(
              opacity: 1 - fadeOut,
              child: GestureDetector(
                onTap: _skip,
                child: ColoredBox(
                  color: AppColors.asphalt,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // same space below as the title takes: Feu stays centred,
                        // exactly where the native splash showed it
                        const SizedBox(height: 94),
                        Feu(
                          mood: lit ? FeuMood.happy : FeuMood.idle,
                          height: 230,
                          lamps: lamps,
                          face: lit,
                          outline: const Color(0xFF6A6C8E),
                          semanticLabel: 'Green Light',
                        ),
                        const SizedBox(height: 18),
                        Opacity(
                          opacity: title,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - title)),
                            child: Column(
                              children: [
                                const Text(
                                  'Green Light',
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  S(AppScope.of(context).lang).slogan,
                                  style: const TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.yellow,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
