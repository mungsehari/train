import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/board.dart';
import '../../domain/arrival_status.dart';
import '../controllers/board_clock.dart';

/// Small per-train line: a train sliding towards this station, and a plain sentence
/// saying if it is coming, on the platform, or gone.
class ApproachStrip extends StatelessWidget {
  const ApproachStrip({super.key, required this.entry, required this.clock});

  final BoardEntry entry;
  final BoardClock clock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: clock,
      builder: (context, _) {
        final s = ArrivalStatus.of(entry, clock.now);
        final pal = context.pal;
        final (text, color) = _label(context, s);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Dot(color: color, pulse: s.phase == ArrivalPhase.coming),
                const SizedBox(width: 6),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, if (current != null) current],
                    ),
                    child: Text(text,
                        key: ValueKey(text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: color)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 22,
              child: LayoutBuilder(
                builder: (_, box) {
                  const icon = 20.0;
                  final travel = box.maxWidth - icon - 10;
                  final x = 2 + travel * s.approach;
                  return Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(height: 3, color: pal.border),
                      // Distance already covered
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 950),
                        curve: Curves.linear,
                        height: 3,
                        width: x + icon / 2,
                        color: color.withValues(alpha: 0.6),
                      ),
                      // The station
                      Positioned(
                        right: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: s.phase == ArrivalPhase.atPlatform
                                ? AppColors.success
                                : pal.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 950),
                        curve: Curves.linear,
                        left: x,
                        child: Container(
                          width: icon,
                          height: icon,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle),
                          child: Icon(
                              s.phase == ArrivalPhase.atPlatform
                                  ? Icons.check
                                  : Icons.train,
                              size: 13,
                              color: Colors.white),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  (String, Color) _label(BuildContext context, ArrivalStatus s) {
    final pal = context.pal;
    final t = formatCountdown(s.time);
    switch (s.phase) {
      case ArrivalPhase.coming:
        return (
          context.tr(s.passes ? 'ph_passing' : 'ph_coming', args: {'t': t}),
          AppColors.accent
        );
      case ArrivalPhase.later:
        return (
          context.tr(s.passes ? 'ph_passing_later' : 'ph_later',
              args: {'t': _short(s.time)}),
          pal.textSecondary
        );
      case ArrivalPhase.atPlatform:
        return s.arrived
            ? (context.tr('ph_arrived'), AppColors.success)
            : (context.tr('ph_platform', args: {'t': t}), AppColors.success);
      case ArrivalPhase.startsHere:
        return (
          context.tr('ph_starts', args: {'t': _short(s.time)}),
          Theme.of(context).colorScheme.primary
        );
      case ArrivalPhase.departed:
        return (
          context.tr(s.passes ? 'ph_passed' : 'ph_departed',
              args: {'t': _short(s.time)}),
          pal.textSecondary
        );
    }
  }

  /// "1h 20m" or "12m", without seconds, for things that are not about to happen.
  String _short(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return d.inMinutes == 0 ? '${d.inSeconds}s' : '${m}m';
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.color, required this.pulse});

  final Color color;
  final bool pulse;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: widget.pulse
          ? Tween(begin: 0.25, end: 1.0).animate(_c)
          : const AlwaysStoppedAnimation(1.0),
      child: Icon(Icons.circle, size: 9, color: widget.color),
    );
  }
}
