import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/state_views.dart';
import '../../station/data/models/station.dart';
import '../../station/data/repositories/station_repository.dart';
import '../../train/data/models/train_summary.dart';
import '../../train/data/repositories/train_repository.dart';

class _Results {
  const _Results(this.stations, this.trains);
  final List<Station> stations;
  final List<TrainSummary> trains;
}

/// Search for stations and trains. Pops with a [Station] or a [TrainSummary].
/// With [stationsOnly] it hides trains and only returns a [Station].
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.stationsOnly = false});

  final bool stationsOnly;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _api = ApiClient();
  late final _stations = StationRepository(_api);
  late final _trains = TrainRepository(_api);
  Timer? _debounce;
  String _query = '';
  late Future<_Results> _results = _search('');

  Future<_Results> _search(String q) async {
    final stations = _stations.search(q);
    final trains = widget.stationsOnly || q.trim().isEmpty
        ? Future.value(<TrainSummary>[])
        : _trains.search(q);
    return _Results(await stations, await trains);
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      setState(() {
        _query = text;
        _results = _search(text);
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          onChanged: _onChanged,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            hintText: context.tr('search_hint'),
            hintStyle: const TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
        ),
      ),
      body: FutureBuilder<_Results>(
        future: _results,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snap.hasError) {
            return ErrorView(
              message: '${snap.error}',
              onRetry: () => setState(() => _results = _search(_query)),
            );
          }
          final r = snap.data!;
          if (r.stations.isEmpty && r.trains.isEmpty) {
            return EmptyView(
                message: context.tr('no_results'), icon: Icons.search_off);
          }
          return ListView(
            children: [
              if (r.trains.isNotEmpty) ...[
                SectionHeader(context.tr('trains')),
                for (var i = 0; i < r.trains.length; i++)
                  FadeSlideIn(
                    index: i,
                    child: _Tile(
                      icon: Icons.directions_railway,
                      title: '${r.trains[i].number}  ${r.trains[i].name}',
                      subtitle:
                          '${r.trains[i].origin}  >  ${r.trains[i].destination}',
                      trailing: r.trains[i].type,
                      onTap: () => Navigator.of(context).pop(r.trains[i]),
                    ),
                  ),
              ],
              if (r.stations.isNotEmpty) ...[
                SectionHeader(context.tr('stations')),
                for (var i = 0; i < r.stations.length; i++)
                  FadeSlideIn(
                    index: i,
                    child: _Tile(
                      icon: Icons.train,
                      title: r.stations[i].name,
                      subtitle: r.stations[i].state ?? r.stations[i].code,
                      trailing: r.stations[i].code,
                      onTap: () => Navigator.of(context).pop(r.stations[i]),
                    ),
                  ),
              ],
              Container(height: 24, color: pal.background),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: CircleAvatar(
          backgroundColor: pal.muted,
          child: Icon(icon, color: AppColors.brand),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: Text(trailing,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: pal.textSecondary)),
        onTap: onTap,
      ),
    );
  }
}
