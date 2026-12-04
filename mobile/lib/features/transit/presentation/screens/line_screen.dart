import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/clocks.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/transit_line.dart';
import '../../domain/transit_sim.dart';

/// One line from end to end. Trains move along it, you pick your station and see the next trains.
class LineScreen extends StatelessWidget {
  const LineScreen({super.key, required this.line, this.initialStation});

  final TransitLine line;
  final int? initialStation;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SecondClock(),
      child: _LineView(line: line, initialStation: initialStation),
    );
  }
}

class _LineView extends StatefulWidget {
  const _LineView({required this.line, this.initialStation});

  final TransitLine line;
  final int? initialStation;

  @override
  State<_LineView> createState() => _LineViewState();
}

class _LineViewState extends State<_LineView> {
  static const double _tile = 58;
  static const double _railWidth = 56;

  late final TransitSim _sim = TransitSim(widget.line);
  final _selectedKey = GlobalKey();
  LineDirection _dir = LineDirection.up;
  int? _selected;

  TransitLine get _line => widget.line;
  int get _n => _line.stops.length;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialStation;
    if (_selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _selectedKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOutCubic,
              alignment: 0.3);
        }
      });
    }
  }

  /// Station numbers in the order shown on screen, top to bottom.
  List<int> get _order => _dir == LineDirection.up
      ? List.generate(_n, (i) => i)
      : List.generate(_n, (i) => _n - 1 - i);

  String get _toward =>
      _dir == LineDirection.up ? _line.lastStop : _line.firstStop;

  void _flip(LineDirection d) => setState(() => _dir = d);

  @override
  Widget build(BuildContext context) {
    final line = _line;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: line.color,
        foregroundColor: line.onColor,
        title: Text(line.name,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _DirectionToggle(
              line: line,
              direction: _dir,
              onChanged: _flip,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _NextPanel(
            line: line,
            sim: _sim,
            direction: _dir,
            station: _selected,
            toward: _toward,
            onClear: () => setState(() => _selected = null),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin:
                            Offset(0, _dir == LineDirection.up ? 0.03 : -0.03),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_dir),
                    child: _diagram(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    '${context.tr('transit_note')}\n${context.tr('data_note')}',
                    style: TextStyle(
                        fontSize: 12, color: context.pal.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _diagram(BuildContext context) {
    final pal = context.pal;
    final line = _line;
    final order = _order;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Column(
              children: [
                for (var d = 0; d < order.length; d++)
                  _StationTile(
                    key: order[d] == _selected ? _selectedKey : null,
                    name: line.stops[order[d]],
                    color: line.color,
                    isFirst: d == 0,
                    isLast: d == order.length - 1,
                    selected: order[d] == _selected,
                    height: _tile,
                    railWidth: _railWidth,
                    onTap: () => setState(() => _selected = order[d]),
                  ),
              ],
            ),
            // Trains for this direction, gliding down the line.
            Positioned.fill(
              child: Consumer<SecondClock>(
                builder: (context, clock, _) {
                  final trains = _sim
                      .trainsOnLine(clock.now)
                      .where((t) => t.direction == _dir)
                      .toList();
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      for (final t in trains)
                        AnimatedPositioned(
                          key: ValueKey(t.departedAt),
                          duration: const Duration(milliseconds: 950),
                          curve: Curves.linear,
                          left: _railWidth / 2 - 13,
                          top: _travelled(t) * _tile + _tile / 2 - 13,
                          child: _TrainDot(line: line),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// How many stations the train has covered, counted from the top of the list.
  double _travelled(SimTrain t) =>
      _dir == LineDirection.up ? t.position : (_n - 1) - t.position;
}

class _TrainDot extends StatelessWidget {
  const _TrainDot({required this.line});

  final TransitLine line;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: line.color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(color: line.color.withValues(alpha: 0.6), blurRadius: 8),
          ],
        ),
        child: Icon(
          line.mode == TransitMode.metro ? Icons.subway : Icons.train,
          size: 14,
          color: line.onColor,
        ),
      ),
    );
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile({
    super.key,
    required this.name,
    required this.color,
    required this.isFirst,
    required this.isLast,
    required this.selected,
    required this.height,
    required this.railWidth,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool isFirst;
  final bool isLast;
  final bool selected;
  final double height;
  final double railWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final end = isFirst || isLast;
    final dot = selected ? 18.0 : (end ? 14.0 : 9.0);
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: height,
        color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
        child: Row(
          children: [
            SizedBox(
              width: railWidth,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    children: [
                      Expanded(
                          child: Container(
                              width: 5,
                              color: isFirst ? Colors.transparent : color)),
                      Expanded(
                          child: Container(
                              width: 5,
                              color: isLast ? Colors.transparent : color)),
                    ],
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: dot,
                    height: dot,
                    decoration: BoxDecoration(
                      color: selected || end ? color : pal.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: selected ? Colors.white : color, width: 2.5),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: end || selected ? 16 : 14,
                      fontWeight:
                          end || selected ? FontWeight.w800 : FontWeight.w600)),
            ),
            if (selected)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Icon(Icons.my_location, size: 18, color: color),
              ),
          ],
        ),
      ),
    );
  }
}

/// Two choices: trains going each way. The highlight slides between them.
class _DirectionToggle extends StatelessWidget {
  const _DirectionToggle({
    required this.line,
    required this.direction,
    required this.onChanged,
  });

  final TransitLine line;
  final LineDirection direction;
  final ValueChanged<LineDirection> onChanged;

  @override
  Widget build(BuildContext context) {
    final up = direction == LineDirection.up;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: up ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Row(
            children: [
              _Option(
                text: context.tr('toward', args: {'s': line.lastStop}),
                selected: up,
                lineColor: line.color,
                onTap: () => onChanged(LineDirection.up),
              ),
              _Option(
                text: context.tr('toward', args: {'s': line.firstStop}),
                selected: !up,
                lineColor: line.color,
                onTap: () => onChanged(LineDirection.down),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.selected,
    required this.lineColor,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final Color lineColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected
                    ? (lineColor.computeLuminance() > 0.7
                        ? const Color(0xFF1B1E2B)
                        : lineColor)
                    : Colors.white,
              ),
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}

/// Next trains from the chosen station, with a ticking countdown.
class _NextPanel extends StatelessWidget {
  const _NextPanel({
    required this.line,
    required this.sim,
    required this.direction,
    required this.station,
    required this.toward,
    required this.onClear,
  });

  final TransitLine line;
  final TransitSim sim;
  final LineDirection direction;
  final int? station;
  final String toward;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final now = context.watch<SecondClock>().now;
    final s = station;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [line.color, line.color.withValues(alpha: 0.78)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: s == null
            ? Row(
                children: [
                  Icon(Icons.touch_app, color: line.onColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(context.tr('tap_station'),
                        style: TextStyle(
                            color: line.onColor, fontWeight: FontWeight.w700)),
                  ),
                ],
              )
            : _nextContent(context, pal, now, s),
      ),
    );
  }

  Widget _nextContent(BuildContext context, Palette pal, DateTime now, int s) {
    final next = sim.nextAt(s, direction, now, count: 3);
    final fg = line.onColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.tr('next_from', args: {'s': line.stops[s]}),
                  style: TextStyle(
                      color: fg, fontSize: 14, fontWeight: FontWeight.w800)),
            ),
            InkWell(
              onTap: onClear,
              child: Icon(Icons.close, size: 18, color: fg),
            ),
          ],
        ),
        Text(context.tr('toward', args: {'s': toward}),
            style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 12)),
        const SizedBox(height: 8),
        if (next.isEmpty)
          Text(context.tr('no_more_today'),
              style: TextStyle(color: fg, fontWeight: FontWeight.w700))
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0, -0.3), end: Offset.zero)
                        .animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  formatCountdown(Duration(seconds: next.first.inSeconds)),
                  key: ValueKey(next.first.inSeconds),
                  style: TextStyle(
                      color: fg,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              const Spacer(),
              for (final d in next.skip(1))
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(d.label,
                      style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
            ],
          ),
      ],
    );
  }
}
