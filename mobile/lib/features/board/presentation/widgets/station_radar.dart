import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/board.dart';
import '../../domain/arrival_status.dart';
import '../controllers/board_clock.dart';

/// Every train near this station, moving on its own track towards the platform.
/// A train 30 minutes away sits at the far left. It slides right as the minutes pass,
/// turns green when it is at the platform, and drives off the right edge when it leaves.
class StationRadar extends StatefulWidget {
  const StationRadar({
    super.key,
    required this.clock,
    required this.stationName,
    required this.trains,
    required this.onTap,
  });

  final BoardClock clock;
  final String stationName;
  final List<BoardEntry> trains;
  final ValueChanged<BoardEntry> onTap;

  @override
  State<StationRadar> createState() => _StationRadarState();
}

class _Item {
  const _Item(this.entry, this.status);
  final BoardEntry entry;
  final ArrivalStatus status;
}

class _StationRadarState extends State<StationRadar>
    with SingleTickerProviderStateMixin {
  static const int _lanes = 3;
  static const double _laneHeight = 54;
  static const double _stationWidth = 64;
  static const double _iconSize = 30;

  /// A train that just left stays visible this long, fading out.
  static const Duration _lingerAfterDeparture = Duration(minutes: 2);

  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  List<_Item> _items(DateTime now) {
    final all = <_Item>[];
    for (final e in widget.trains) {
      final s = ArrivalStatus.of(e, now);
      final visible = switch (s.phase) {
        ArrivalPhase.coming || ArrivalPhase.atPlatform => true,
        ArrivalPhase.departed => s.time <= _lingerAfterDeparture,
        _ => false,
      };
      if (visible) all.add(_Item(e, s));
    }
    // Nearest first, so neighbours land on different tracks.
    all.sort((a, b) {
      int rank(_Item i) => i.status.phase == ArrivalPhase.departed
          ? 0
          : i.status.phase == ArrivalPhase.atPlatform
              ? 1
              : 2;
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.status.time.compareTo(b.status.time);
    });
    return all;
  }

  /// Soonest upcoming train that is still outside the window, for the empty message.
  _Item? _nextLater(DateTime now) {
    _Item? best;
    for (final e in widget.trains) {
      final s = ArrivalStatus.of(e, now);
      if (s.phase == ArrivalPhase.later &&
          (best == null || s.time < best.status.time)) {
        best = _Item(e, s);
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.clock,
      builder: (context, _) {
        final now = widget.clock.now;
        final items = _items(now);
        final later = items.isEmpty ? _nextLater(now) : null;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF0B1030), AppColors.brand],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.brand.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _LiveDot(controller: _loop),
                  const SizedBox(width: 8),
                  Text(context.tr('radar_title'),
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(
                      context.tr('radar_sub',
                          args: {'m': '${ArrivalStatus.defaultWindowMinutes}'}),
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, box) =>
                    _track(context, box.maxWidth, items, later),
              ),
              const SizedBox(height: 6),
              Text(context.tr('radar_note'),
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        );
      },
    );
  }

  Widget _track(
      BuildContext context, double width, List<_Item> items, _Item? later) {
    const height = _lanes * _laneHeight;
    const trackLeft = 6.0;
    final trackRight = width - _stationWidth;
    final span = trackRight - trackLeft - _iconSize / 2;

    return SizedBox(
      height: height + 18,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _loop,
              builder: (_, __) => CustomPaint(
                painter: _LanesPainter(
                  t: _loop.value,
                  lanes: _lanes,
                  laneHeight: _laneHeight,
                  left: trackLeft,
                  right: trackRight,
                  stationWidth: _stationWidth,
                  stationName: widget.stationName,
                ),
              ),
            ),
          ),
          for (var i = 0; i < items.length; i++)
            _trainWidget(items[i], i % _lanes, trackLeft, span, trackRight),
          if (items.isEmpty)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(right: _stationWidth + 8),
                child: Center(
                  child: Text(
                    later == null
                        ? context.tr('radar_empty')
                        : context.tr('radar_next', args: {
                            't': later.entry.trainNumber,
                            'm': formatCountdown(later.status.time),
                          }),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _trainWidget(
      _Item item, int lane, double trackLeft, double span, double trackRight) {
    final s = item.status;
    final double x;
    double opacity = 1;
    switch (s.phase) {
      case ArrivalPhase.coming:
        x = trackLeft + span * s.approach;
      case ArrivalPhase.atPlatform:
        x = trackRight - _iconSize / 2 + 6;
      default:
        // Leaving: drives off to the right and fades.
        final out = (s.time.inSeconds / _lingerAfterDeparture.inSeconds)
            .clamp(0.0, 1.0);
        x = trackRight - _iconSize / 2 + 6 + out * (_stationWidth + 10);
        opacity = 1 - out;
    }
    final atPlatform = s.phase == ArrivalPhase.atPlatform;
    final color = atPlatform
        ? AppColors.success
        : s.passes
            ? Colors.white54
            : AppColors.accent;
    final top = lane * _laneHeight + 4;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 950),
      curve: Curves.linear,
      left: x,
      top: top,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 400),
        opacity: opacity,
        child: GestureDetector(
          onTap: () => widget.onTap(item.entry),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(item.entry.trainNumber,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 2),
              Container(
                width: _iconSize,
                height: _iconSize,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: color.withValues(alpha: 0.6), blurRadius: 10),
                  ],
                ),
                child: Icon(
                  atPlatform ? Icons.check : Icons.train,
                  size: 17,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.3, end: 1.0).animate(
            CurvedAnimation(parent: controller, curve: Curves.easeInOut)),
        child: const Icon(Icons.circle, size: 10, color: AppColors.accent),
      );
}

/// Rails for each lane, and the platform building on the right.
class _LanesPainter extends CustomPainter {
  _LanesPainter({
    required this.t,
    required this.lanes,
    required this.laneHeight,
    required this.left,
    required this.right,
    required this.stationWidth,
    required this.stationName,
  });

  final double t;
  final int lanes;
  final double laneHeight;
  final double left;
  final double right;
  final double stationWidth;
  final String stationName;

  @override
  void paint(Canvas canvas, Size size) {
    final rail = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final tie = Paint()
      ..color = Colors.white12
      ..strokeWidth = 2;
    const gap = 12.0;
    final shift = t * gap;

    for (var i = 0; i < lanes; i++) {
      final y = i * laneHeight + 4 + 18 + 30 + 2; // below the label and icon
      canvas.drawLine(Offset(left, y), Offset(right + 6, y), rail);
      for (var x = left + gap - shift; x < right; x += gap) {
        if (x < left) continue;
        canvas.drawLine(Offset(x, y + 3), Offset(x - 3, y + 8), tie);
      }
    }

    // Platform building
    final h = lanes * laneHeight;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(right + 8, 0, stationWidth - 8, h),
      const Radius.circular(12),
    );
    canvas.drawRRect(
        rect, Paint()..color = Colors.white.withValues(alpha: 0.12));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: stationName,
        style: const TextStyle(
            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
      ),
      maxLines: 3,
      ellipsis: '…',
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: stationWidth - 18);
    tp.paint(
        canvas,
        Offset(right + 8 + (stationWidth - 8 - tp.width) / 2,
            h / 2 - tp.height / 2));
  }

  @override
  bool shouldRepaint(_LanesPainter old) =>
      old.t != t || old.stationName != stationName;
}
