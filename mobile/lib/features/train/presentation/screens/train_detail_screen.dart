import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../favorites/data/favorite_train.dart';
import '../../../favorites/presentation/favorites_controller.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../../community/presentation/community_card.dart';
import '../../../journeys/data/journey_log.dart';
import '../../../journeys/presentation/journeys_controller.dart';
import '../../data/models/train_detail.dart';
import '../../domain/live_train_controller.dart';
import '../../domain/train_position.dart';
import '../widgets/live_position_card.dart';
import '../widgets/live_status_card.dart';
import '../../data/models/live_status.dart';
import '../../data/repositories/live_status_repository.dart';
import '../../data/repositories/train_repository.dart';

class TrainDetailScreen extends StatefulWidget {
  const TrainDetailScreen({
    super.key,
    required this.number,
    this.highlightStationCode,
  });

  final String number;

  /// The station the user came from. Shown as "You are here".
  final String? highlightStationCode;

  @override
  State<TrainDetailScreen> createState() => _TrainDetailScreenState();
}

class _TrainDetailScreenState extends State<TrainDetailScreen> {
  final _repo = TrainRepository(ApiClient());
  late Future<TrainDetail> _detail = _repo.detail(widget.number);

  void _share(TrainDetail train) {
    final here = train.route
        .where((s) => s.stationCode == widget.highlightStationCode)
        .firstOrNull;
    final buffer = StringBuffer()
      ..writeln('${train.name} (${train.number})')
      ..writeln(
          '${train.route.first.stationName} > ${train.route.last.stationName}');
    if (here != null) {
      buffer.writeln(
          '${here.stationName}: ${here.arrival ?? '--'} / ${here.departure ?? '--'}, PF ${here.platform}');
    }
    Share.share(buffer.toString().trim());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TrainDetail>(
      future: _detail,
      builder: (context, snap) {
        final train = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text('Train ${widget.number}'),
            actions: [
              if (train != null) ...[
                FavoriteButton(
                  size: 24,
                  offColor: Colors.white,
                  train: FavoriteTrain(
                    number: train.number,
                    name: train.name,
                    type: train.type,
                    origin: train.route.first.stationName,
                    destination: train.route.last.stationName,
                  ),
                ),
                IconButton(
                  tooltip: context.tr('share'),
                  icon: const Icon(Icons.share),
                  onPressed: () => _share(train),
                ),
              ],
            ],
          ),
          body: snap.connectionState != ConnectionState.done
              ? const LoadingView()
              : snap.hasError
                  ? _LoadError(
                      number: widget.number,
                      error: '${snap.error}',
                      onRetry: () =>
                          setState(() => _detail = _repo.detail(widget.number)),
                    )
                  : _Body(
                      train: train!,
                      highlight: widget.highlightStationCode,
                    ),
        );
      },
    );
  }
}

/// A stop where arrival and departure are the same minute: the train goes through without halting.
bool _isPass(RouteStop s) => s.isPass;

double _tileHeight(RouteStop s) => _isPass(s) ? 46 : 72;

/// Shown when the train cannot be loaded. If it is a saved favourite that no longer exists
/// in the timetable, the user can remove it.
class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.number,
    required this.error,
    required this.onRetry,
  });

  final String number;
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesController>();
    if (error != 'Not found') {
      return ErrorView(message: error, onRetry: onRetry);
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: context.pal.textSecondary),
            const SizedBox(height: 12),
            Text(context.tr('train_missing'), textAlign: TextAlign.center),
            if (favorites.isFavorite(number)) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.favorite_border),
                label: Text(context.tr('remove_favorite')),
                onPressed: () {
                  final fav =
                      favorites.trains.firstWhere((t) => t.number == number);
                  favorites.toggle(fav);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.train, required this.highlight});

  final TrainDetail train;
  final String? highlight;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _hereKey = GlobalKey();
  late final LiveTrainController _live = LiveTrainController(widget.train)
    ..addListener(_onTick);

  bool _firstRun = true;
  bool _alertDialogOpen = false;
  LiveStatus? _liveStatus;

  @override
  void initState() {
    super.initState();
    // On a long route, bring "You are here" into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _hereKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeInOutCubic,
            alignment: 0.35);
      }
    });
    // Real status from the live source, if it is on. Failing is fine, the estimate card stays.
    LiveStatusRepository(ApiClient()).live(widget.train.number).then((v) {
      if (mounted) setState(() => _liveStatus = v);
    }).catchError((_) {});
    // The first move of the little train is slow and smooth, then it follows the clock.
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => _firstRun = false);
    });
  }

  @override
  void dispose() {
    _live
      ..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  void _onTick() {
    if (_live.alertFired && !_alertDialogOpen && mounted) {
      _alertDialogOpen = true;
      final stop = _live.train.route[_live.alertStopIndex ?? 0].stationName;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.notifications_active, color: AppColors.accent),
          title: Text(ctx.tr('wake_fired', args: {'s': stop})),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.tr('ok')),
            ),
          ],
        ),
      ).then((_) {
        _alertDialogOpen = false;
        _live.dismissAlert();
      });
    }
  }

  void _share() {
    Share.share(
        shareText(widget.train, _live.position, (k) => context.trRead(k)));
  }

  Future<void> _logJourney() async {
    final train = widget.train;
    final from = train.route
            .where((s) => s.stationCode == widget.highlight)
            .map((s) => s.stationName)
            .firstOrNull ??
        train.route.first.stationName;
    final added = await context.read<JourneysController>().add(JourneyLog(
          trainNumber: train.number,
          trainName: train.name,
          from: from,
          to: train.route.last.stationName,
          date: isoDate(DateTime.now()),
        ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.trRead(added ? 'journey_logged' : 'journey_exists'))));
  }

  Future<void> _pickAlert() async {
    final route = widget.train.route;
    final from = _live.position.status == TrainStatus.notStarted
        ? 1
        : _live.position.nextIndex.clamp(1, route.length - 1);
    final picked = await showModalBottomSheet<(int, int)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WakeSheet(route: route, firstIndex: from),
    );
    if (picked != null) _live.setAlert(picked.$1, picked.$2);
  }

  /// Pixel centre of every stop tile, to place the little train between them.
  List<double> _centers() {
    final route = widget.train.route;
    final centers = <double>[];
    var top = 0.0;
    for (final s in route) {
      final h = _tileHeight(s);
      centers.add(top + h / 2);
      top += h;
    }
    return centers;
  }

  double _runnerTop(List<double> centers, TrainPosition p) {
    final pos = p.indexPosition.clamp(0.0, (centers.length - 1).toDouble());
    final i = pos.floor();
    if (i >= centers.length - 1) return centers.last - 15;
    return centers[i] + (centers[i + 1] - centers[i]) * (pos - i) - 15;
  }

  @override
  Widget build(BuildContext context) {
    final train = widget.train;
    final pal = context.pal;
    final hereIndex =
        train.route.indexWhere((s) => s.stationCode == widget.highlight);
    final centers = _centers();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        OfflineBanner(offline: ApiClient.offline),
        _Header(train: train),
        // Real data when we have it. Otherwise an estimate from the timetable.
        if (_liveStatus?.available == true)
          LiveStatusCard(status: _liveStatus!)
        else
          LivePositionCard(controller: _live, onShare: _share),
        if (train.coachPosition != null)
          CoachStrip(coaches: train.coachPosition!),
        _Actions(
          live: _live,
          stops: train.route,
          onWake: _pickAlert,
          onLog: _logJourney,
        ),
        CommunityCard(trainNumber: train.number),
        SectionHeader(context.tr('route')),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pal.border),
          ),
          child: ListenableBuilder(
            listenable: _live,
            builder: (context, _) {
              final p = _live.position;
              final target = p.status == TrainStatus.completed
                  ? train.route.length - 1
                  : p.prevIndex;
              return Stack(
                children: [
                  Column(
                    children: [
                      for (var i = 0; i < train.route.length; i++)
                        _StopTile(
                          key: i == hereIndex ? _hereKey : null,
                          stop: train.route[i],
                          isFirst: i == 0,
                          isLast: i == train.route.length - 1,
                          isHere: i == hereIndex,
                          // The line is coloured up to where the train is now.
                          lineBefore: i <= target,
                          lineAfter: i < target,
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    duration: Duration(milliseconds: _firstRun ? 1800 : 950),
                    curve: _firstRun ? Curves.easeInOutCubic : Curves.linear,
                    left: 0,
                    top: _firstRun && p.status == TrainStatus.notStarted
                        ? centers.first - 15
                        : _runnerTop(centers, p),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.5),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.train,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "Wake me before my stop" and "I travelled on this" buttons.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.live,
    required this.stops,
    required this.onWake,
    required this.onLog,
  });

  final LiveTrainController live;
  final List<RouteStop> stops;
  final VoidCallback onWake;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        final stop = live.alertStopIndex;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: stop == null ? onWake : live.clearAlert,
                      icon: Icon(
                          stop == null ? Icons.alarm_add : Icons.alarm_off),
                      label: Text(
                          stop == null
                              ? context.tr('wake_me')
                              : context.tr('wake_cancel'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onLog,
                      icon: const Icon(Icons.luggage),
                      label: Text(context.tr('i_travelled'),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
              if (stop != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active,
                          size: 16, color: AppColors.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                            context.tr('wake_set', args: {
                              's': stops[stop].stationName,
                              'm': '${live.alertLeadMinutes}',
                            }),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              if (stop != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(context.tr('wake_note'),
                      style: TextStyle(
                          fontSize: 11, color: context.pal.textSecondary)),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Pick the stop to be warned about, and how early.
class _WakeSheet extends StatefulWidget {
  const _WakeSheet({required this.route, required this.firstIndex});

  final List<RouteStop> route;
  final int firstIndex;

  @override
  State<_WakeSheet> createState() => _WakeSheetState();
}

class _WakeSheetState extends State<_WakeSheet> {
  static const _leads = [5, 10, 15, 30];
  int _lead = 10;

  @override
  Widget build(BuildContext context) {
    final stops = [
      for (var i = widget.firstIndex; i < widget.route.length; i++)
        if (!_isPass(widget.route[i])) i,
    ];
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(context.tr('wake_title'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              children: [
                for (final m in _leads)
                  ChoiceChip(
                    label: Text('$m min'),
                    selected: _lead == m,
                    onSelected: (_) => setState(() => _lead = m),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(context.tr('wake_pick_stop'),
                style: TextStyle(color: context.pal.textSecondary)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final i in stops)
                  ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(widget.route[i].stationName),
                    trailing: Text(widget.route[i].arrival ??
                        widget.route[i].departure ??
                        ''),
                    onTap: () => Navigator.of(context).pop((i, _lead)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.train});

  final TrainDetail train;

  @override
  Widget build(BuildContext context) {
    final first = train.route.first.stationName;
    final last = train.route.last.stationName;
    final days = train.runDays;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      decoration: BoxDecoration(
        color: Theme.of(context).appBarTheme.backgroundColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(train.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${train.type}  |  $first  >  $last',
              style: const TextStyle(color: Colors.white70)),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                context.tr(train.isLiveSource ? 'src_current' : 'src_old'),
                style: TextStyle(
                    color: train.isLiveSource
                        ? const Color(0xFF69F0AE)
                        : const Color(0xFFFFCC80),
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          if (days != null) ...[
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Text(weekdayShort[i].substring(0, 1),
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        // Dots pop in one after another.
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 300 + i * 90),
                          curve: Curves.elasticOut,
                          builder: (_, v, __) => Transform.scale(
                            scale: v,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    days[i] ? AppColors.accent : Colors.white24,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                train.runsDaily
                    ? context.tr('runs_daily')
                    : context.tr('runs_on'),
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ] else
            Text(context.tr('days_unknown'),
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    super.key,
    required this.stop,
    required this.isFirst,
    required this.isLast,
    required this.isHere,
    required this.lineBefore,
    required this.lineAfter,
  });

  final RouteStop stop;
  final bool isFirst;
  final bool isLast;
  final bool isHere;
  final bool lineBefore;
  final bool lineAfter;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final brand = Theme.of(context).colorScheme.primary;
    final pass = _isPass(stop) && !isHere;
    final dotColor = isHere ? AppColors.accent : (pass ? pal.border : brand);
    final dotSize = isHere ? 16.0 : (pass ? 8.0 : 12.0);
    final platform = stop.platform;

    return SizedBox(
      height: _tileHeight(stop),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? Colors.transparent
                        : (lineBefore ? brand : pal.border),
                  ),
                ),
                Container(
                  width: dotSize,
                  height: dotSize,
                  decoration:
                      BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : (lineAfter ? brand : pal.border),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stop.stationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight:
                                  isHere ? FontWeight.w800 : FontWeight.w600,
                              fontSize: pass ? 13 : 14,
                              color: isHere
                                  ? AppColors.accent
                                  : (pass ? pal.textSecondary : null))),
                      if (!pass && (isHere || platform != null))
                        Text(
                            [
                              if (isHere) context.tr('you_are_here'),
                              if (platform != null) 'PF $platform',
                            ].join('  |  '),
                            style: TextStyle(
                                fontSize: 12, color: pal.textSecondary)),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(stop.arrival ?? stop.departure ?? '--',
                        style: TextStyle(
                            fontWeight:
                                pass ? FontWeight.w500 : FontWeight.w700,
                            fontSize: pass ? 12 : 14,
                            color: pass ? pal.textSecondary : null)),
                    if (!pass && stop.arrival != null && stop.departure != null)
                      Text('dep ${stop.departure}',
                          style: TextStyle(
                              fontSize: 11, color: pal.textSecondary)),
                    if (!pass && stop.dayOffset > 0)
                      Text('Day ${stop.dayOffset + 1}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.warning)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
