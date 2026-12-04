import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/train_detail.dart';
import '../../domain/live_train_controller.dart';
import '../../domain/train_position.dart';
import 'journey_strip.dart';

/// "Where is my train" card. Position is worked out from the timetable, not GPS.
class LivePositionCard extends StatelessWidget {
  const LivePositionCard({
    super.key,
    required this.controller,
    required this.onShare,
  });

  final LiveTrainController controller;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context, controller.position),
    );
  }

  Widget _build(BuildContext context, TrainPosition p) {
    final route = controller.train.route;
    final n = route.length;

    // Which two stops the strip shows.
    final int a;
    final int b;
    switch (p.status) {
      case TrainStatus.notStarted:
        a = 0;
        b = 1;
      case TrainStatus.atStation:
        a = p.prevIndex;
        b = (p.prevIndex + 1).clamp(0, n - 1);
      case TrainStatus.running:
        a = p.prevIndex;
        b = p.nextIndex;
      case TrainStatus.completed:
        a = n >= 2 ? n - 2 : 0;
        b = n - 1;
    }
    final progress = switch (p.status) {
      TrainStatus.running => p.segmentProgress,
      TrainStatus.completed => 1.0,
      _ => 0.0,
    };

    final nameA = route[a].stationName;
    final nameB = route[b].stationName;
    final headline = switch (p.status) {
      TrainStatus.running =>
        context.tr('running_between', args: {'a': nameA, 'b': nameB}),
      TrainStatus.atStation => context
          .tr('at_station_name', args: {'a': route[p.prevIndex].stationName}),
      TrainStatus.notStarted =>
        context.tr('starts_from', args: {'a': route.first.stationName}),
      TrainStatus.completed =>
        context.tr('reached_name', args: {'a': route.last.stationName}),
    };
    final countdownLabel = switch (p.status) {
      TrainStatus.running => context.tr('next_stop_in', args: {'b': nameB}),
      TrainStatus.atStation => context.tr('leaves_in'),
      TrainStatus.notStarted => context.tr('starts_in'),
      TrainStatus.completed => '',
    };
    final chip = switch (p.status) {
      TrainStatus.running => context.tr('st_running'),
      TrainStatus.atStation => context.tr('st_at_station'),
      TrainStatus.notStarted => context.tr('st_not_started'),
      TrainStatus.completed => context.tr('st_completed'),
    };
    final stopsDone = p.status == TrainStatus.completed
        ? n
        : (p.prevIndex + (p.status == TrainStatus.atStation ? 1 : 0))
            .clamp(0, n);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [AppColors.brandDark, Color(0xFF3A57C4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PulseDot(active: p.status == TrainStatus.running),
              const SizedBox(width: 8),
              Text(context.tr('live_position'),
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(chip,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(headline,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          JourneyStrip(
            fromName: nameA,
            toName: nameB,
            progress: progress,
            moving: p.status == TrainStatus.running,
            atStation: p.status == TrainStatus.atStation,
          ),
          if (p.status != TrainStatus.completed) ...[
            const SizedBox(height: 12),
            Text(countdownLabel,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            _Ticking(text: formatCountdown(p.untilNext)),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: p.routeProgress),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(AppColors.accent),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                  context
                      .tr('stops_done', args: {'n': '$stopsDone', 'm': '$n'}),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const Spacer(),
              InkWell(
                onTap: onShare,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.share, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(context.tr('share_status'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(context.tr('estimated_note'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Digits roll when the value changes.
class _Ticking extends StatelessWidget {
  const _Ticking({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.35),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Text(
        text,
        key: ValueKey(text),
        style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()]),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.active});

  final bool active;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: widget.active
          ? Tween(begin: 0.3, end: 1.0).animate(_c)
          : const AlwaysStoppedAnimation(0.6),
      child: const Icon(Icons.circle, size: 10, color: AppColors.accent),
    );
  }
}

/// Short text for sharing the current position.
String shareText(
    TrainDetail train, TrainPosition p, String Function(String) tr) {
  final route = train.route;
  final head = '${train.name} (${train.number})';
  final where = switch (p.status) {
    TrainStatus.running =>
      '${route[p.prevIndex].stationName} > ${route[p.nextIndex].stationName}',
    TrainStatus.atStation => route[p.prevIndex].stationName,
    TrainStatus.notStarted => route.first.stationName,
    TrainStatus.completed => route.last.stationName,
  };
  final status = switch (p.status) {
    TrainStatus.running => tr('st_running'),
    TrainStatus.atStation => tr('st_at_station'),
    TrainStatus.notStarted => tr('st_not_started'),
    TrainStatus.completed => tr('st_completed'),
  };
  return '$head\n$status: $where\n${tr('estimated_note')}';
}
