import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/clocks.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/routes.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/models/transit_line.dart';
import '../../data/repositories/transit_repository.dart';
import '../../domain/transit_sim.dart';
import '../transit_theme.dart';
import '../widgets/line_card.dart';
import 'line_screen.dart';

/// The Local tab or the Metro tab: every line, and a search for a station.
class TransitScreen extends StatefulWidget {
  const TransitScreen({super.key, required this.mode});

  final TransitMode mode;

  @override
  State<TransitScreen> createState() => _TransitScreenState();
}

class _TransitScreenState extends State<TransitScreen>
    with TickerProviderStateMixin {
  late final FrameClock _clock = FrameClock(this);
  final _repo = TransitRepository(ApiClient());
  late Future<TransitData> _future = _repo.lines(widget.mode);
  final _sims = <String, TransitSim>{};
  String _query = '';
  String? _city;

  TransitTheme get _theme => TransitTheme.of(widget.mode);

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  TransitSim _sim(TransitLine l) =>
      _sims.putIfAbsent(l.id, () => TransitSim(l));

  void _open(TransitLine line, [int? station]) => Navigator.of(context)
      .push(appRoute(LineScreen(line: line, initialStation: station)));

  @override
  Widget build(BuildContext context) {
    final isMetro = widget.mode == TransitMode.metro;
    return Scaffold(
      body: FutureBuilder<TransitData>(
        future: _future,
        builder: (context, snap) {
          final data = snap.data;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(
                theme: _theme,
                title: context.tr(isMetro ? 'metro_title' : 'local_title'),
                subtitle: context.tr(isMetro ? 'metro_sub' : 'local_sub'),
                onChanged: (v) => setState(() => _query = v.trim()),
              ),
              OfflineBanner(offline: ApiClient.offline),
              if (snap.connectionState != ConnectionState.done)
                const SizedBox(height: 240, child: LoadingView())
              else if (snap.hasError)
                SizedBox(
                  height: 240,
                  child: ErrorView(
                    message: '${snap.error}',
                    onRetry: () =>
                        setState(() => _future = _repo.lines(widget.mode)),
                  ),
                )
              else
                ..._content(context, data!),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, TransitData data) {
    final cities = data.cities.toList()..sort();
    final lines =
        data.lines.where((l) => _city == null || l.city == _city).toList();

    return [
      if (cities.length > 1)
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              for (final c in cities)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _city == c,
                    showCheckmark: false,
                    selectedColor: _theme.gradient.last,
                    labelStyle: TextStyle(
                        color: _city == c ? Colors.white : null,
                        fontWeight: FontWeight.w600),
                    onSelected: (on) => setState(() => _city = on ? c : null),
                  ),
                ),
            ],
          ),
        ),
      if (_query.isNotEmpty)
        ..._searchResults(context, lines)
      else ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: Text(context.tr('lines'),
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        if (lines.isEmpty)
          EmptyView(message: context.tr('no_lines'), icon: Icons.alt_route),
        for (var i = 0; i < lines.length; i++)
          FadeSlideIn(
            index: i,
            child: LineCard(
              line: lines[i],
              sim: _sim(lines[i]),
              now: _clock.now,
              onTap: () => _open(lines[i]),
            ),
          ),
        _Notes(data: data),
      ],
    ];
  }

  List<Widget> _searchResults(BuildContext context, List<TransitLine> lines) {
    final q = _query.toLowerCase();
    // Station name to the lines that serve it.
    final found = <String, List<(TransitLine, int)>>{};
    for (final l in lines) {
      for (var i = 0; i < l.stops.length; i++) {
        if (l.stops[i].toLowerCase().contains(q)) {
          found.putIfAbsent(l.stops[i], () => []).add((l, i));
        }
      }
    }
    if (found.isEmpty) {
      return [
        const SizedBox(height: 40),
        EmptyView(message: context.tr('no_results'), icon: Icons.search_off),
      ];
    }
    final pal = context.pal;
    final names = found.keys.toList()..sort();
    return [
      for (var i = 0; i < names.length; i++)
        FadeSlideIn(
          index: i,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: pal.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(names[i],
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (line, index) in found[names[i]]!)
                      ActionChip(
                        avatar: CircleAvatar(
                            backgroundColor: line.color, radius: 7),
                        label: Text(line.name),
                        onPressed: () => _open(line, index),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final TransitTheme theme;
  final String title;
  final String subtitle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(theme.icon, color: Colors.white),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            Material(
              color: context.pal.surface,
              borderRadius: BorderRadius.circular(14),
              child: TextField(
                onChanged: onChanged,
                decoration: InputDecoration(
                  prefixIcon:
                      Icon(Icons.search, color: context.pal.textSecondary),
                  hintText: context.tr('transit_search_hint'),
                  hintStyle: TextStyle(color: context.pal.textSecondary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes({required this.data});

  final TransitData data;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${context.tr('transit_note')}\n${context.tr('data_note')}',
              style: TextStyle(fontSize: 12, color: pal.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
