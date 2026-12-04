import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/live_status.dart';
import 'journey_strip.dart';

/// Real running status from a live data source: how late the train is and where it is.
class LiveStatusCard extends StatelessWidget {
  const LiveStatusCard({super.key, required this.status});

  final LiveStatus status;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final delay = s.delayMinutes;
    final (delayText, delayColor) = delay == null
        ? ('', Colors.white70)
        : delay > 5
            ? (
                context.tr('live_late', args: {'m': '$delay'}),
                const Color(0xFFFF8A65)
              )
            : delay < -1
                ? (
                    context.tr('live_early', args: {'m': '${-delay}'}),
                    const Color(0xFF80D8FF)
                  )
                : (context.tr('live_on_time'), const Color(0xFF69F0AE));

    final from = s.currentStation ?? '';
    final to = s.nextHalt ?? '';
    final String headline;
    if (s.notStarted) {
      headline = context.tr('live_not_started');
    } else if (s.completed) {
      headline = context.tr('reached_name', args: {'a': from});
    } else if (s.atStation) {
      headline = context.tr('at_station_name', args: {'a': from});
    } else if (to.isNotEmpty) {
      headline = context.tr('running_between', args: {'a': from, 'b': to});
    } else {
      headline = from;
    }

    var progress = s.segmentProgress ?? 0.0;
    if (progress > 1) progress = progress / 100;
    final moving =
        !s.atStation && !s.notStarted && !s.completed && (s.speedKmh ?? 1) > 0;
    final time = s.lastUpdated;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B3D2E), Color(0xFF1B7F5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B7F5C).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sensors, size: 16, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(context.tr('live_status'),
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              if (delayText.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(delayText,
                      style: TextStyle(
                          color: delayColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(headline,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          if (from.isNotEmpty && to.isNotEmpty && !s.completed) ...[
            const SizedBox(height: 6),
            JourneyStrip(
              fromName: from,
              toName: to,
              progress: progress.clamp(0.0, 1.0),
              moving: moving,
              atStation: s.atStation,
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (s.speedKmh != null && s.speedKmh! > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text('${s.speedKmh} km/h',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              if (time != null)
                Text(
                    context.tr('live_updated', args: {
                      't':
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
                    }),
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 2),
          Text(context.tr('live_source'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Coach order from the engine, so you know where to stand on the platform.
class CoachStrip extends StatelessWidget {
  const CoachStrip({super.key, required this.coaches});

  final String coaches;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final parts = coaches.split('-').where((c) => c.isNotEmpty).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(context.tr('coach_order'),
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: parts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, i) => _Coach(code: parts[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Coach extends StatelessWidget {
  const _Coach({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final engine = code == 'ENG';
    final first = code[0];
    // AC coaches (A, B, H) get colour, general and sleeper stay quiet, engine stands out.
    final color = engine
        ? AppColors.accent
        : 'ABH'.contains(first)
            ? AppColors.brand
            : code == 'LPR' || code == 'VP' || code == 'PC' || code == 'EOG'
                ? context.pal.textSecondary
                : const Color(0xFF3F8F6B);
    return Container(
      alignment: Alignment.center,
      constraints: BoxConstraints(minWidth: engine ? 52 : 38),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color, width: 1.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(code,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}
