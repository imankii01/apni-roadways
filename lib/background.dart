import 'dart:math';

import 'package:flutter/material.dart';

/// Backdrops, cycled one-per-track. Order runs roughly dawn → night so
/// skipping through the playlist feels like a journey.
const kBackgrounds = <String>[
  'assets/images/bg_1_morning.png',
  'assets/images/bg_0_daylight.png',
  'assets/images/bg_2_overcast.png',
  'assets/images/bg_6_highway.png',
  'assets/images/bg_3_golden.png',
  'assets/images/bg_4_sunset.png',
  'assets/images/bg_5_driver.png',
];

/// Ambient background: a bus photo that cross-fades when the track changes,
/// plus drifting dust lit by a moving shaft of light.
class AmbientBackground extends StatefulWidget {
  /// Track index — the backdrop changes when this changes.
  final int index;

  const AmbientBackground({super.key, required this.index});

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Mote> _motes;

  @override
  void initState() {
    super.initState();
    // Fixed seed: the drift should look identical on every launch.
    final rnd = Random(7);
    _motes = List.generate(38, (_) => _Mote.random(rnd));
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asset = kBackgrounds[widget.index % kBackgrounds.length];

    return Stack(
      fit: StackFit.expand,
      children: [
        // Cross-fade between backdrops as the track changes.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 900),
          child: AnimatedBuilder(
            // Keyed by asset so the switcher sees a genuinely new child.
            key: ValueKey(asset),
            animation: _c,
            builder: (context, child) {
              final t = _c.value * 2 * pi;
              return Transform.scale(
                scale: 1.08 + 0.02 * sin(t),
                child: Transform.translate(
                  offset: Offset(6 * sin(t * 0.5), 8 * cos(t * 0.4)),
                  child: child,
                ),
              );
            },
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              // A decorative backdrop, not content — keep it out of the a11y tree.
              excludeFromSemantics: true,
            ),
          ),
        ),

        // Warm tint so the photo reads as one piece with the UI.
        Container(color: const Color(0x1AB8712A)),

        // Top + bottom scrims: everything on top must stay readable.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xCC000000),
                Color(0x33000000),
                Color(0x1A000000),
                Color(0xE6000000),
              ],
              stops: [0.0, 0.28, 0.62, 1.0],
            ),
          ),
          child: SizedBox.expand(),
        ),

        // Dust + light rays.
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _DustPainter(_motes, _c.value),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Mote {
  final double x, y, r, speed, phase, opacity;

  const _Mote(this.x, this.y, this.r, this.speed, this.phase, this.opacity);

  factory _Mote.random(Random rnd) => _Mote(
        rnd.nextDouble(),
        rnd.nextDouble(),
        0.6 + rnd.nextDouble() * 1.9,
        0.25 + rnd.nextDouble() * 0.75,
        rnd.nextDouble() * 2 * pi,
        0.10 + rnd.nextDouble() * 0.32,
      );
}

class _DustPainter extends CustomPainter {
  final List<_Mote> motes;
  final double t;

  _DustPainter(this.motes, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Two soft shafts of sunlight sweeping across the cabin.
    final rayPaint = Paint()
      ..blendMode = BlendMode.plus
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 44);

    for (var i = 0; i < 2; i++) {
      final phase = t * 2 * pi + i * pi;
      final cx = size.width * (0.32 + 0.20 * i) + 34 * sin(phase);
      final strength = 0.05 + 0.035 * (0.5 + 0.5 * sin(phase));
      rayPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(255, 214, 150, strength),
          const Color(0x00FFD696),
        ],
      ).createShader(Rect.fromLTWH(cx - 70, 0, 140, size.height * 0.82));

      canvas.drawPath(
        Path()
          ..moveTo(cx - 42, 0)
          ..lineTo(cx + 42, 0)
          ..lineTo(cx + 108, size.height * 0.82)
          ..lineTo(cx - 12, size.height * 0.82)
          ..close(),
        rayPaint,
      );
    }

    // Dust motes drifting upward, wobbling as they rise.
    final dot = Paint()..blendMode = BlendMode.plus;
    for (final m in motes) {
      final progress = (m.y - t * m.speed) % 1.0;
      final x = size.width * m.x + 22 * sin(t * 2 * pi * m.speed + m.phase);
      final y = size.height * progress;
      // Fade in and out at the travel extremes so motes don't pop.
      final fade = sin(progress * pi).clamp(0.0, 1.0);
      dot.color = Color.fromRGBO(255, 233, 199, m.opacity * fade);
      canvas.drawCircle(Offset(x, y), m.r, dot);
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) => old.t != t;
}
