import 'package:flutter/material.dart';

/// A train that runs along a track, looping left to right.
/// The sleepers slide backwards so it feels like the train is moving.
class AnimatedTrain extends StatefulWidget {
  const AnimatedTrain({
    super.key,
    this.height = 48,
    this.bodyColor = Colors.white,
    this.accentColor = const Color(0xFFFF6B35),
    this.trackColor = Colors.white54,
    this.duration = const Duration(seconds: 6),
    this.coaches = 3,
  });

  final double height;
  final Color bodyColor;
  final Color accentColor;
  final Color trackColor;
  final Duration duration;
  final int coaches;

  @override
  State<AnimatedTrain> createState() => _AnimatedTrainState();
}

class _AnimatedTrainState extends State<AnimatedTrain>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration)..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) => CustomPaint(
            painter: _TrainPainter(
              t: _controller.value,
              bodyColor: widget.bodyColor,
              accentColor: widget.accentColor,
              trackColor: widget.trackColor,
              coaches: widget.coaches,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainPainter extends CustomPainter {
  _TrainPainter({
    required this.t,
    required this.bodyColor,
    required this.accentColor,
    required this.trackColor,
    required this.coaches,
  });

  final double t;
  final Color bodyColor;
  final Color accentColor;
  final Color trackColor;
  final int coaches;

  @override
  void paint(Canvas canvas, Size size) {
    final trackY = size.height - 4;
    final carH = size.height - 12;
    final carW = carH * 2.4;
    const gap = 4.0;
    final engineW = carW * 1.1;
    final trainLen = engineW + coaches * (carW + gap);

    _drawTrack(canvas, size, trackY);

    // Left edge of the train: starts fully off screen, exits fully off screen.
    final x = -trainLen + (size.width + trainLen) * t;
    final bob = (t * 120 % 2 < 1 ? 0.0 : 0.6); // tiny shake

    final body = Paint()..color = bodyColor;
    final accent = Paint()..color = accentColor;
    final window = Paint()
      ..color = const Color(0xFF1F3A93).withValues(alpha: 0.75);
    final wheel = Paint()..color = const Color(0xFF14266B);

    var cx = x;
    // Coaches first (behind), engine at the front (right side).
    for (var i = 0; i < coaches; i++) {
      _drawCar(canvas, cx, trackY - carH - 3 + bob, carW, carH, body, accent,
          window, wheel,
          windows: 4);
      cx += carW + gap;
    }
    // Engine
    final engine = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx, trackY - carH - 3 + bob, engineW, carH),
      topLeft: const Radius.circular(6),
      topRight: Radius.circular(carH * 0.55),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(engine, body);
    canvas.drawRect(Rect.fromLTWH(cx, trackY - 9 + bob, engineW, 3), accent);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + engineW * 0.55, trackY - carH + 1 + bob,
            engineW * 0.32, carH * 0.38),
        const Radius.circular(4),
      ),
      window,
    );
    _wheels(canvas, cx + 6, engineW - 12, trackY, wheel, 3);

    // Headlight glow
    canvas.drawCircle(
      Offset(cx + engineW - 1, trackY - carH * 0.35 + bob),
      3,
      Paint()..color = const Color(0xFFFFE08A),
    );
  }

  void _drawCar(Canvas canvas, double x, double y, double w, double h,
      Paint body, Paint accent, Paint window, Paint wheel,
      {required int windows}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h), const Radius.circular(5)),
      body,
    );
    canvas.drawRect(Rect.fromLTWH(x, y + h - 6, w, 3), accent);
    final ww = (w - 10) / windows - 3;
    for (var i = 0; i < windows; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 5 + i * (ww + 3), y + 5, ww, h * 0.38),
          const Radius.circular(2),
        ),
        window,
      );
    }
    _wheels(canvas, x + 8, w - 16, y + h + 3 - 0, wheel, 2);
  }

  void _wheels(Canvas canvas, double x, double w, double yBottom, Paint paint,
      int count) {
    for (var i = 0; i < count; i++) {
      final cx = count == 1 ? x + w / 2 : x + w * i / (count - 1);
      canvas.drawCircle(Offset(cx, yBottom), 3, paint);
    }
  }

  void _drawTrack(Canvas canvas, Size size, double y) {
    final rail = Paint()
      ..color = trackColor
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), rail);

    // Sleepers move opposite to the train for a sense of speed.
    const spacing = 14.0;
    final shift = -(t * spacing * 12) % spacing;
    final sleeper = Paint()
      ..color = trackColor.withValues(alpha: 0.5)
      ..strokeWidth = 2;
    for (var sx = shift; sx < size.width; sx += spacing) {
      canvas.drawLine(Offset(sx, y + 1), Offset(sx - 4, y + 4), sleeper);
    }
  }

  @override
  bool shouldRepaint(_TrainPainter old) => old.t != t;
}
