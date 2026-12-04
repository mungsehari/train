import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/trip.dart';

class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.trip,
    required this.onTap,
    this.badges = const [],
  });

  final Trip trip;
  final VoidCallback onTap;

  /// Small highlight labels, like "Fastest".
  final List<String> badges;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badges.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (final b in badges)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(b,
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.success)),
                          ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text('${trip.trainNumber}  ${trip.trainName}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.brand.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(trip.trainType,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Time(trip.departure, trip.fromStation),
                    Expanded(child: _Journey(trip: trip)),
                    _Time(trip.arrival, trip.toStation,
                        end: true,
                        extra: trip.arrivalDayDiff > 0
                            ? context.tr('next_day')
                            : null),
                  ],
                ),
                if (trip.platform != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.signpost, size: 16, color: pal.textSecondary),
                      const SizedBox(width: 6),
                      Text('${context.tr('platform')} ${trip.platform}',
                          style: TextStyle(
                              color: pal.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.time, this.station, {this.end = false, this.extra});

  final String time;
  final String station;
  final bool end;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(time,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (extra != null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(extra!,
                    style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        SizedBox(
          width: 90,
          child: Text(station,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: end ? TextAlign.end : TextAlign.start,
              style: TextStyle(fontSize: 12, color: context.pal.textSecondary)),
        ),
      ],
    );
  }
}

/// Line between two stops with a small train sliding along it.
class _Journey extends StatefulWidget {
  const _Journey({required this.trip});

  final Trip trip;

  @override
  State<_Journey> createState() => _JourneyState();
}

class _JourneyState extends State<_Journey>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Text(durationLabel(widget.trip.durationMinutes),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary)),
          const SizedBox(height: 2),
          SizedBox(
            height: 20,
            child: LayoutBuilder(
              builder: (_, box) => AnimatedBuilder(
                animation: _c,
                builder: (_, __) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(height: 2, color: pal.border),
                    Positioned(
                      left: (box.maxWidth - 18) * _c.value,
                      child: const Icon(Icons.train,
                          size: 18, color: AppColors.accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
