import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/routes.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../board/presentation/widgets/date_strip.dart';
import '../../../search/presentation/search_screen.dart';
import '../../../station/data/models/station.dart';
import '../../../train/presentation/screens/train_detail_screen.dart';
import '../../data/models/trip.dart';
import '../../data/repositories/trip_repository.dart';
import '../controllers/trip_controller.dart';
import '../widgets/connection_card.dart';
import '../widgets/trip_card.dart';
import '../controllers/saved_trips_controller.dart';

class TripScreen extends StatelessWidget {
  const TripScreen({super.key, this.from, this.to});

  final Station? from;
  final Station? to;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          TripController(TripRepository(ApiClient()), from: from, to: to),
      child: const _TripView(),
    );
  }
}

class _TripView extends StatelessWidget {
  const _TripView();

  Future<Station?> _pick(BuildContext context) => Navigator.of(context)
      .push<Object>(appRoute(const SearchScreen(stationsOnly: true)))
      .then((r) => r is Station ? r : null);

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TripController>();
    final pal = context.pal;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('plan_trip')),
        actions: [
          if (c.ready)
            Builder(builder: (context) {
              final saved = context.watch<SavedTripsController>();
              final on = saved.isSaved(c.from!, c.to!);
              return IconButton(
                tooltip: context.tr(on ? 'unsave_trip' : 'save_trip'),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(on ? Icons.bookmark : Icons.bookmark_border,
                      key: ValueKey(on)),
                ),
                onPressed: () => saved.toggle(c.from!, c.to!),
              );
            }),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(offline: ApiClient.offline),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).appBarTheme.backgroundColor,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Stack(
              alignment: Alignment.centerRight,
              children: [
                Column(
                  children: [
                    _StationField(
                      label: context.tr('from'),
                      icon: Icons.trip_origin,
                      station: c.from,
                      onTap: () async {
                        final s = await _pick(context);
                        if (s != null) c.setFrom(s);
                      },
                    ),
                    const SizedBox(height: 8),
                    _StationField(
                      label: context.tr('to'),
                      icon: Icons.location_on,
                      station: c.to,
                      onTap: () async {
                        final s = await _pick(context);
                        if (s != null) c.setTo(s);
                      },
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Material(
                    color: AppColors.accent,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: c.swap,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: AnimatedRotation(
                          turns: c.swapTurns,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutBack,
                          child: const Icon(Icons.swap_vert,
                              color: Colors.white, size: 22),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: pal.background,
            child: DateStrip(
                days: c.days, selected: c.date, onSelected: c.selectDate),
          ),
          Expanded(child: _Results(controller: c)),
        ],
      ),
    );
  }
}

class _StationField extends StatelessWidget {
  const _StationField({
    required this.label,
    required this.icon,
    required this.station,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Station? station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Material(
      color: pal.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 60, 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style:
                            TextStyle(fontSize: 11, color: pal.textSecondary)),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        station?.name ?? context.tr('choose_station'),
                        key: ValueKey(station?.code),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: station == null
                                ? pal.textSecondary
                                : pal.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.controller});

  final TripController controller;

  void _openTrain(BuildContext context, String number) {
    Navigator.of(context).push(appRoute(TrainDetailScreen(
      number: number,
      highlightStationCode: controller.from!.code,
    )));
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (!c.ready) {
      return EmptyView(message: context.tr('pick_both'), icon: Icons.alt_route);
    }
    if (c.loading) return const LoadingView();
    if (c.error != null) return ErrorView(message: c.error!, onRetry: c.search);

    final all = c.trips ?? const <Trip>[];
    final shown = c.visible;
    final fastest = c.fastestNumber;
    final earliest = c.earliestNumber;

    return ListView(
      key: ValueKey('${c.from?.code}-${c.to?.code}-${c.date}'),
      padding: const EdgeInsets.only(top: 4, bottom: 32),
      children: [
        if (all.isNotEmpty) _Filters(controller: c),
        if (all.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 8),
            child:
                EmptyView(message: context.tr('no_trips'), icon: Icons.train),
          )
        else if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(context.tr('no_trains'))),
          )
        else
          for (var i = 0; i < shown.length; i++)
            FadeSlideIn(
              index: i,
              child: TripCard(
                trip: shown[i],
                badges: [
                  if (shown[i].trainNumber == fastest)
                    context.tr('badge_fastest'),
                  if (shown[i].trainNumber == earliest)
                    context.tr('badge_earliest'),
                ],
                onTap: () => _openTrain(context, shown[i].trainNumber),
              ),
            ),
        SectionHeader(context.tr('one_change')),
        if (c.loadingConnections)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (c.connections == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: c.loadConnections,
              icon: const Icon(Icons.alt_route),
              label: Text(context.tr('show_one_change')),
            ),
          )
        else if (c.connections!.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(context.tr('no_connections'),
                style: TextStyle(color: context.pal.textSecondary)),
          )
        else
          for (var i = 0; i < c.connections!.length; i++)
            FadeSlideIn(
              index: i,
              child: ConnectionCard(
                connection: c.connections![i],
                onOpenTrain: (n) => _openTrain(context, n),
              ),
            ),
      ],
    );
  }
}

/// Sort and time-of-day chips.
class _Filters extends StatelessWidget {
  const _Filters({required this.controller});

  final TripController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          for (final s in TripSort.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(context.tr('sort_${s.name}')),
                selected: c.sort == s,
                showCheckmark: false,
                labelStyle: TextStyle(
                    color: c.sort == s ? Colors.white : null,
                    fontWeight: FontWeight.w600),
                onSelected: (_) => c.setSort(s),
              ),
            ),
          for (final b in TimeBand.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(context.tr('band_${b.name}')),
                selected: c.band == b,
                showCheckmark: false,
                selectedColor: AppColors.accent,
                labelStyle: TextStyle(
                    color: c.band == b ? Colors.white : null,
                    fontWeight: FontWeight.w600),
                onSelected: (on) => c.setBand(on ? b : null),
              ),
            ),
        ],
      ),
    );
  }
}
