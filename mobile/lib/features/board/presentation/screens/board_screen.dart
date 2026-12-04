import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/routes.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../station/data/models/station.dart';
import '../../../train/presentation/screens/train_detail_screen.dart';
import '../../data/models/board.dart';
import '../../data/repositories/board_repository.dart';
import '../controllers/board_clock.dart';
import '../controllers/board_controller.dart';
import '../widgets/date_strip.dart';
import '../widgets/next_train_card.dart';
import '../widgets/station_radar.dart';
import '../widgets/train_card.dart';

class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key, required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) =>
                BoardController(BoardRepository(ApiClient()), station)),
        // One clock for every moving train on this screen.
        ChangeNotifierProvider(create: (_) => BoardClock()),
      ],
      child: const _BoardView(),
    );
  }
}

class _BoardView extends StatelessWidget {
  const _BoardView();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BoardController>();
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.station.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              Text(
                  c.station.state == null
                      ? c.station.code
                      : '${c.station.code}  |  ${c.station.state}',
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
          bottom: TabBar(
            indicatorColor: AppColors.accent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: context.tr('all')),
              Tab(text: context.tr('arriving')),
              Tab(text: context.tr('departing')),
              Tab(text: context.tr('platforms')),
            ],
          ),
        ),
        body: Column(
          children: [
            OfflineBanner(offline: ApiClient.offline),
            Container(
              color: context.pal.background,
              child: DateStrip(
                days: c.days,
                selected: c.date,
                onSelected: c.selectDate,
              ),
            ),
            _Filters(controller: c),
            Expanded(child: _Content(controller: c)),
          ],
        ),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.controller});

  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          if (c.isToday)
            for (final h in BoardController.hourOptions)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(context.tr('next_hours', args: {'n': '$h'})),
                  selected: c.hours == h,
                  labelStyle: TextStyle(
                      color: c.hours == h ? Colors.white : null,
                      fontWeight: FontWeight.w600),
                  showCheckmark: false,
                  onSelected: (_) => c.setHours(h),
                ),
              )
          else
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Text(context.tr('full_day'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.pal.textSecondary)),
              ),
            ),
          for (final t in c.types)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(t),
                selected: c.typeFilter == t,
                selectedColor: AppColors.accent,
                labelStyle: TextStyle(
                    color: c.typeFilter == t ? Colors.white : null,
                    fontWeight: FontWeight.w600),
                showCheckmark: false,
                onSelected: (on) => c.setType(on ? t : null),
              ),
            ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.controller});

  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.loading) return const LoadingView();
    if (c.error != null) return ErrorView(message: c.error!, onRetry: c.load);

    final trains = c.visible;
    return TabBarView(
      children: [
        _TrainList(trains: trains, controller: c, showNext: true),
        _TrainList(
          trains: trains.where((t) => t.arrival != null && !t.passes).toList(),
          controller: c,
        ),
        _TrainList(
          trains:
              trains.where((t) => t.departure != null && !t.passes).toList(),
          controller: c,
        ),
        _PlatformList(trains: trains, controller: c),
      ],
    );
  }
}

void _openTrain(BuildContext context, BoardController c, BoardEntry t) {
  Navigator.of(context).push(appRoute(TrainDetailScreen(
    number: t.trainNumber,
    highlightStationCode: c.station.code,
  )));
}

class _TrainList extends StatelessWidget {
  const _TrainList({
    required this.trains,
    required this.controller,
    this.showNext = false,
  });

  final List<BoardEntry> trains;
  final BoardController controller;

  /// Show the ticking "next train" card on top.
  final bool showNext;

  @override
  Widget build(BuildContext context) {
    final next = showNext ? controller.nextTrain : null;
    final showRadar = showNext && controller.isToday;
    final offset = (showRadar ? 1 : 0) + (next == null ? 0 : 1);
    return RefreshIndicator(
      onRefresh: controller.load,
      child: trains.isEmpty
          ? ListView(children: [
              const SizedBox(height: 80),
              EmptyView(message: context.tr('no_trains')),
            ])
          : ListView.builder(
              padding: const EdgeInsets.only(top: 4, bottom: 24),
              itemCount: trains.length + offset,
              itemBuilder: (_, i) {
                var k = i;
                if (showRadar) {
                  if (k == 0) {
                    return FadeSlideIn(
                      child: StationRadar(
                        clock: context.read<BoardClock>(),
                        stationName: controller.station.name,
                        trains: controller.board?.trains ?? const [],
                        onTap: (e) => _openTrain(context, controller, e),
                      ),
                    );
                  }
                  k--;
                }
                if (next != null) {
                  if (k == 0) {
                    return FadeSlideIn(
                      child: NextTrainCard(
                        entry: next,
                        onTap: () => _openTrain(context, controller, next),
                      ),
                    );
                  }
                  k--;
                }
                final t = trains[k];
                return FadeSlideIn(
                  index: i,
                  child: TrainCard(
                    entry: t,
                    showCountdown: controller.isToday,
                    onTap: () => _openTrain(context, controller, t),
                  ),
                );
              },
            ),
    );
  }
}

/// Trains grouped by platform, so you know where to stand.
class _PlatformList extends StatelessWidget {
  const _PlatformList({required this.trains, required this.controller});

  final List<BoardEntry> trains;
  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    if (trains.isEmpty) {
      return EmptyView(message: context.tr('no_trains'));
    }
    final groups = <String, List<BoardEntry>>{};
    for (final t in trains) {
      final platform = t.platform;
      if (platform != null && !t.passes) {
        groups.putIfAbsent(platform, () => []).add(t);
      }
    }
    if (groups.isEmpty) {
      return EmptyView(
          message: context.tr('no_platform_info'), icon: Icons.signpost);
    }
    final platforms = groups.keys.toList()
      ..sort(
          (a, b) => (int.tryParse(a) ?? 999).compareTo(int.tryParse(b) ?? 999));
    final pal = context.pal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (var i = 0; i < platforms.length; i++)
          FadeSlideIn(
            index: i,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: pal.border),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppColors.brand,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.signpost,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text('${context.tr('platform')} ${platforms[i]}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                        const Spacer(),
                        Text('${groups[platforms[i]]!.length}',
                            style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),
                  for (final t in groups[platforms[i]]!)
                    ListTile(
                      onTap: () => _openTrain(context, controller, t),
                      title: Text('${t.trainNumber}  ${t.trainName}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${t.origin}  >  ${t.destination}',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Text(t.arrival ?? t.departure ?? '--',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
