import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/transit_sim.dart';

/// The whole line as one strip, from one end to the other. Trains going one way ride above the
/// rail, trains coming back ride below it, and they glide along as time passes.
class LineMiniMap extends StatelessWidget {
  const LineMiniMap({
    super.key,
    required this.sim,
    required this.now,
    required this.firstName,
    required this.lastName,
  });

  final TransitSim sim;
  final ValueNotifier<DateTime> now;
  final String firstName;
  final String lastName;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Column(
      children: [
        SizedBox(
          height: 56,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _MapPainter(
                sim: sim,
                now: now,
                color: sim.line.color,
                rail: pal.border,
                dot: pal.textSecondary,
                surface: pal.surface,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pal.textPrimary)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(lastName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pal.textPrimary)),
            ),
          ],
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.sim,
    required this.now,
    required this.color,
    required this.rail,
    required this.dot,
    required this.surface,
  }) : super(repaint: now);

  final TransitSim sim;
  final ValueNotifier<DateTime> now;
  final Color color;
  final Color rail;
  final Color dot;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 10.0;
    const left = pad;
    final right = size.width - pad;
    final y = size.height / 2;
    final n = sim.stationCount;
    final span = right - left;

    // Rail
    canvas.drawLine(
      Offset(left, y),
      Offset(right, y),
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    // Stations
    for (var i = 0; i < n; i++) {
      final x = left + span * i / (n - 1);
      final end = i == 0 || i == n - 1;
      canvas.drawCircle(
          Offset(x, y), end ? 6 : 2.4, Paint()..color = end ? color : surface);
      canvas.drawCircle(
        Offset(x, y),
        end ? 6 : 2.4,
        Paint()
          ..color = end ? Colors.white : color.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = end ? 2 : 1,
      );
    }

    // Trains
    for (final t in sim.trainsOnLine(now.value)) {
      final x = left + span * (t.position / (n - 1));
      final up = t.direction == LineDirection.up;
      final cy = up ? y - 15 : y + 15;
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, cy), width: 17, height: 10),
        const Radius.circular(4),
      );
      canvas.drawRRect(body.inflate(1.5), Paint()..color = Colors.white);
      canvas.drawRRect(body, Paint()..color = color);
      // Arrow showing the way it goes
      final dir = up ? 1.0 : -1.0;
      final arrow = Path()
        ..moveTo(x - 2.5 * dir, cy - 3)
        ..lineTo(x + 2.5 * dir, cy)
        ..lineTo(x - 2.5 * dir, cy + 3);
      canvas.drawPath(
        arrow,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.sim != sim || old.color != color || old.rail != rail;
}
