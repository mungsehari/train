import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/utils/routes.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../board/presentation/screens/board_screen.dart';
import '../../../search/presentation/search_screen.dart';
import '../../../station/data/local/recent_stations_store.dart';
import '../../../station/data/models/station.dart';
import '../../../station/data/repositories/station_repository.dart';
import '../../../train/data/models/train_summary.dart';
import '../../../train/presentation/screens/train_detail_screen.dart';
import '../../../trip/presentation/screens/trip_screen.dart';
import '../controllers/home_controller.dart';
import '../widgets/favorites_section.dart';
import '../widgets/hero_header.dart';
import '../widgets/nearby_section.dart';
import '../widgets/plan_trip_card.dart';
import '../widgets/quick_actions.dart';
import '../widgets/saved_trips_section.dart';
import '../../../journeys/presentation/journeys_screen.dart';
import '../widgets/station_chips.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HomeController(
        StationRepository(ApiClient()),
        LocationService(),
        RecentStationsStore(),
      ),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  Future<void> _openBoard(BuildContext context, Station station) async {
    final controller = context.read<HomeController>();
    await Navigator.of(context).push(appRoute(BoardScreen(station: station)));
    await controller.remember(station);
  }

  Future<void> _openSearch(BuildContext context) async {
    final picked = await Navigator.of(context)
        .push<Object>(appRoute(const SearchScreen()));
    if (picked == null || !context.mounted) return;
    if (picked is Station) {
      _openBoard(context, picked);
    } else if (picked is TrainSummary) {
      Navigator.of(context)
          .push(appRoute(TrainDetailScreen(number: picked.number)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HomeController>();
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: c.refresh,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  HeroHeader(onSearchTap: () => _openSearch(context)),
                  OfflineBanner(offline: ApiClient.offline),
                  FadeSlideIn(
                    child: PlanTripCard(
                      onTap: () => Navigator.of(context)
                          .push(appRoute(const TripScreen())),
                    ),
                  ),
                  QuickActions(
                    onTrack: () => _openSearch(context),
                    onJourneys: () => Navigator.of(context)
                        .push(appRoute(const JourneysScreen())),
                  ),
                  const SavedTripsSection(),
                  SectionHeader(context.tr('near_you')),
                  NearbySection(
                    status: c.nearbyStatus,
                    stations: c.nearby,
                    onTap: (s) => _openBoard(context, s),
                    onRetry: c.loadNearby,
                  ),
                  const FavoritesSection(),
                  if (c.recent.isNotEmpty) ...[
                    SectionHeader(context.tr('recent')),
                    StationChips(
                        stations: c.recent,
                        onTap: (s) => _openBoard(context, s)),
                  ],
                  SectionHeader(context.tr('popular')),
                  if (c.popularLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  else if (c.popularError != null)
                    SizedBox(
                      height: 160,
                      child: ErrorView(
                          message: c.popularError!, onRetry: c.refresh),
                    )
                  else
                    StationChips(
                        stations: c.popular,
                        onTap: (s) => _openBoard(context, s)),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
