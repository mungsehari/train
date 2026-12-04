import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../favorites/data/favorite_train.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../data/models/board.dart';
import '../controllers/board_clock.dart';
import 'approach_strip.dart';

class TrainCard extends StatelessWidget {
  const TrainCard({
    super.key,
    required this.entry,
    required this.showCountdown,
    required this.onTap,
  });

  final BoardEntry entry;

  /// Only meaningful for today, where "in 18 min" makes sense.
  final bool showCountdown;
  final VoidCallback onTap;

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
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _TypeTag(entry.trainType),
                    const SizedBox(width: 8),
                    Text(entry.trainNumber,
                        style: TextStyle(
                            color: pal.textSecondary,
                            fontWeight: FontWeight.w600)),
                    const Spacer(),
                    FavoriteButton(
                      size: 22,
                      offColor: pal.textSecondary,
                      train: FavoriteTrain(
                        number: entry.trainNumber,
                        name: entry.trainName,
                        type: entry.trainType,
                        origin: entry.origin,
                        destination: entry.destination,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.trainName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('${entry.origin}  >  ${entry.destination}',
                          style: TextStyle(
                              color: pal.textSecondary, fontSize: 13)),
                      if (showCountdown) ...[
                        const SizedBox(height: 12),
                        ApproachStrip(
                            entry: entry, clock: context.read<BoardClock>()),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (entry.passes)
                            _Time(
                                label: context.tr('passes_here'),
                                value: entry.arrival)
                          else ...[
                            _Time(
                                label: context.tr('arrives'),
                                value: entry.arrival),
                            const SizedBox(width: 28),
                            _Time(
                                label: context.tr('departs'),
                                value: entry.departure),
                          ],
                          const Spacer(),
                          if (entry.platform != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: pal.muted,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                children: [
                                  Text(context.tr('platform'),
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: pal.textSecondary)),
                                  Text(entry.platform!,
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary)),
                                ],
                              ),
                            ),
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

class _Time extends StatelessWidget {
  const _Time({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: pal.textSecondary)),
        Text(value ?? '--',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: value == null ? pal.border : pal.textPrimary)),
      ],
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag(this.type);

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(type,
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.primary)),
    );
  }
}
