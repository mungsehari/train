import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../station/data/models/station.dart';
import '../controllers/home_controller.dart';

class NearbySection extends StatelessWidget {
  const NearbySection({
    super.key,
    required this.status,
    required this.stations,
    required this.onTap,
    required this.onRetry,
  });

  final NearbyStatus status;
  final List<Station> stations;
  final ValueChanged<Station> onTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case NearbyStatus.loading:
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      case NearbyStatus.needsPermission:
        return _Prompt(
          text: context.tr('allow_location'),
          button: context.tr('use_location'),
          onPressed: onRetry,
        );
      case NearbyStatus.failed:
        return _Prompt(
          text: context.tr('nearby_failed'),
          button: context.tr('try_again'),
          onPressed: onRetry,
        );
      case NearbyStatus.ready:
        return SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: stations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => FadeSlideIn(
              index: i,
              child: _NearbyCard(
                station: stations[i],
                onTap: () => onTap(stations[i]),
              ),
            ),
          ),
        );
    }
  }
}

class _NearbyCard extends StatelessWidget {
  const _NearbyCard({required this.station, required this.onTap});

  final Station station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final km = station.distanceKm;
    return Material(
      color: pal.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 170,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pal.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.near_me, size: 16, color: AppColors.accent),
                  const SizedBox(width: 4),
                  Text(km == null ? '' : '$km km',
                      style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12)),
                ],
              ),
              Text(station.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              Text(station.code,
                  style: TextStyle(color: pal.textSecondary, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt(
      {required this.text, required this.button, required this.onPressed});

  final String text;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
          TextButton(onPressed: onPressed, child: Text(button)),
        ],
      ),
    );
  }
}
