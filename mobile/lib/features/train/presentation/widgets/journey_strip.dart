import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// One stretch of track between two stops, with the train on it.
/// Smoke puffs trail behind a moving train, and a ring pulses when it stands at a station.
class JourneyStrip extends StatefulWidget {
  const JourneyStrip({
    super.key,
    required this.fromName,
    required this.toName,
    required this.progress,
    required this.moving,
    required this.atStation,
  });

  final String fromName;
  final String toName;

  /// 0 to 1 along this stretch.
  final double progress;
  final bool moving;
  final bool atStation;

  @override
  State<JourneyStrip> createState() => _JourneyStripState();
}

class _JourneyStripState extends State<JourneyStrip>
    with SingleTickerProviderStateMixin {
  static const double _pad = 26;

  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 74,
          child: LayoutBuilder(
            builder: (_, box) {
              final trackWidth = box.maxWidth - _pad * 2;
              final trainX =
                  _pad + trackWidth * widget.progress.clamp(0.0, 1.0);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _loop,
                      builder: (_, __) => CustomPaint(
                        painter: _TrackPainter(
                          t: _loop.value,
                          pad: _pad,
                          trainX: trainX,
                          moving: widget.moving,
                          atStation: widget.atStation,
                        ),
                      ),
                    ),
                  ),
                  // Glides to the new spot each second instead of jumping.
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 950),
                    curve: Curves.linear,
                    left: trainX - 18,
                    top: 8,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.55),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.train,
                          size: 20, color: Colors.white),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Row(
          children: [
            Expanded(child: _Name(widget.fromName, TextAlign.left)),
            const SizedBox(width: 12),
            Expanded(child: _Name(widget.toName, TextAlign.right)),
          ],
        ),
      ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.text, this.align);

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: const TextStyle(
            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600));
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.t,
    required this.pad,
    required this.trainX,
    required this.moving,
    required this.atStation,
  });

  final double t;
  final double pad;
  final double trainX;
  final bool moving;
  final bool atStation;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 44.0;
    final left = pad;
    final right = size.width - pad;

    // Rails
    final rail = Paint()
      ..color = Colors.white30
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, y), Offset(right, y), rail);

    // Distance already covered
    final done = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, y), Offset(trainX, y), done);

    // Sleepers slide backwards while the train moves
    final tie = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2;
    const gap = 12.0;
    final shift = moving ? (t * gap) : 0.0;
    for (var x = left - shift + gap; x < right; x += gap) {
      if (x < left) continue;
      canvas.drawLine(Offset(x, y + 4), Offset(x - 3, y + 9), tie);
    }

    // Station dots
    final reachedFrom = trainX > left + 1 || atStation;
    _dot(canvas, Offset(left, y), reachedFrom);
    _dot(canvas, Offset(right, y), trainX >= right - 1);

    // Pulse ring while standing at the station
    if (atStation) {
      final r = 8 + t * 18;
      canvas.drawCircle(
        Offset(trainX, y),
        r,
        Paint()
          ..color = AppColors.accent.withValues(alpha: (1 - t) * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Smoke puffs drifting up and back
    if (moving) {
      for (var i = 0; i < 4; i++) {
        final phase = (t + i / 4) % 1.0;
        final puffX = trainX - 14 - phase * 38;
        final puffY = 16 - phase * 12 + math.sin(phase * math.pi * 2) * 2;
        canvas.drawCircle(
          Offset(puffX, puffY),
          3 + phase * 6,
          Paint()..color = Colors.white.withValues(alpha: (1 - phase) * 0.45),
        );
      }
    }
  }

  void _dot(Canvas canvas, Offset c, bool filled) {
    canvas.drawCircle(c, 8, Paint()..color = Colors.white);
    canvas.drawCircle(
      c,
      5,
      Paint()..color = filled ? AppColors.accent : AppColors.brand,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.t != t ||
      old.trainX != trainX ||
      old.moving != moving ||
      old.atStation != atStation;
}
