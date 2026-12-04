import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/transit_line.dart';
import '../../domain/transit_sim.dart';
import 'line_mini_map.dart';

/// One line: its colour, where it goes from and to, when it runs, and trains moving on it.
class LineCard extends StatelessWidget {
  const LineCard({
    super.key,
    required this.line,
    required this.sim,
    required this.now,
    required this.onTap,
  });

  final TransitLine line;
  final TransitSim sim;
  final ValueNotifier<DateTime> now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final state = sim.state(DateTime.now());
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.border),
        boxShadow: [
          BoxShadow(
            color: line.color.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                // Colour stripe down the left side
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 6, color: line.color),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: line.color,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              line.mode == TransitMode.metro
                                  ? Icons.subway
                                  : Icons.directions_railway,
                              color: line.onColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.name,
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800)),
                                Text(line.operator,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: pal.textSecondary)),
                              ],
                            ),
                          ),
                          _StatusChip(state: state, first: line.firstTrain),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LineMiniMap(
                        sim: sim,
                        now: now,
                        firstName: line.firstStop,
                        lastName: line.lastStop,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Fact(
                              icon: Icons.place_outlined,
                              text: context.tr('stations_count',
                                  args: {'n': '${line.stops.length}'})),
                          _Fact(
                              icon: Icons.schedule,
                              text: '${line.firstTrain} - ${line.lastTrain}'),
                          _Fact(
                              icon: Icons.timelapse,
                              text: context.tr('every_min', args: {
                                'm': '${sim.headwayNow(DateTime.now())}'
                              })),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.state, required this.first});

  final ServiceState state;
  final String first;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      ServiceState.running => (context.tr('svc_running'), AppColors.success),
      ServiceState.notStarted => (
          context.tr('svc_starts', args: {'t': first}),
          AppColors.warning
        ),
      ServiceState.ended => (
          context.tr('svc_ended'),
          context.pal.textSecondary
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: pal.muted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: pal.textSecondary),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pal.textPrimary)),
        ],
      ),
    );
  }
}
