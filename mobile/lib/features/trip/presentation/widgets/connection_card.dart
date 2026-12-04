import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/connection.dart';

/// Two trains with a change in between.
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    super.key,
    required this.connection,
    required this.onOpenTrain,
  });

  final Connection connection;
  final ValueChanged<String> onOpenTrain;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = connection;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.alt_route, size: 18, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(durationLabel(c.totalMinutes),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              if (c.arrivalDayDiff > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(context.tr('next_day'),
                      style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              const Spacer(),
              Text(context.tr('total_time'),
                  style: TextStyle(fontSize: 11, color: pal.textSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          _Leg(leg: c.first, onTap: () => onOpenTrain(c.first.trainNumber)),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz,
                    size: 18, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      context.tr('change_at', args: {
                        's': c.changeStation,
                        'm': durationLabel(c.layoverMinutes),
                      }),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          _Leg(leg: c.second, onTap: () => onOpenTrain(c.second.trainNumber)),
        ],
      ),
    );
  }
}

class _Leg extends StatelessWidget {
  const _Leg({required this.leg, required this.onTap});

  final TripLeg leg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${leg.trainNumber}  ${leg.trainName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(leg.departure,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('${leg.fromStation}  >  ${leg.toStation}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: pal.textSecondary)),
                ),
                const SizedBox(width: 8),
                Text(leg.arrival,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
