import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/routes.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../trip/data/models/saved_trip.dart';
import '../../../trip/presentation/controllers/saved_trips_controller.dart';
import '../../../trip/presentation/screens/trip_screen.dart';

/// Routes the user saved. The swap button opens the same route the other way round.
class SavedTripsSection extends StatelessWidget {
  const SavedTripsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<SavedTripsController>().trips;
    if (trips.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(context.tr('saved_trips')),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: trips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) =>
                FadeSlideIn(index: i, child: _SavedCard(trip: trips[i])),
          ),
        ),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({required this.trip});

  final SavedTrip trip;

  void _open(BuildContext context, SavedTrip t) =>
      Navigator.of(context).push(appRoute(TripScreen(from: t.from, to: t.to)));

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Material(
      color: pal.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _open(context, trip),
        onLongPress: () => context.read<SavedTripsController>().remove(trip),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 230,
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.from.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Icon(Icons.south, size: 14, color: AppColors.accent),
                    Text(trip.to.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('return_trip'),
                icon: const Icon(Icons.swap_vert, color: AppColors.accent),
                onPressed: () => _open(context, trip.reversed),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
