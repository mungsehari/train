import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../data/models/board.dart';

/// Big ticking countdown to the next train. Digits roll when they change.
class NextTrainCard extends StatefulWidget {
  const NextTrainCard({super.key, required this.entry, required this.onTap});

  final BoardEntry entry;
  final VoidCallback onTap;

  @override
  State<NextTrainCard> createState() => _NextTrainCardState();
}

class _NextTrainCardState extends State<NextTrainCard>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final arriving = e.arrival != null;
    final time = e.arrival ?? e.departure!;
    final now = DateTime.now();
    var remaining = nextOccurrence(time, now).difference(now);
    if (remaining.isNegative) remaining = Duration.zero;

    final h = remaining.inHours;
    final m = remaining.inMinutes % 60;
    final s = remaining.inSeconds % 60;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppColors.brand, Color(0xFF3A57C4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FadeTransition(
                      opacity: Tween(begin: 0.3, end: 1.0).animate(_pulse),
                      child: const Icon(Icons.circle,
                          size: 10, color: AppColors.accent),
                    ),
                    const SizedBox(width: 8),
                    Text(context.tr('next_train'),
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (e.platform != null)
                      Text('${context.tr('platform')} ${e.platform}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 10),
                Text('${e.trainNumber}  ${e.trainName}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                    '${arriving ? context.tr('arriving_in') : context.tr('departing_in')}  |  $time',
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (h > 0) ...[
                      _Digits(value: h, unit: 'h'),
                      const SizedBox(width: 8),
                    ],
                    _Digits(value: m, unit: 'm'),
                    const SizedBox(width: 8),
                    _Digits(value: s, unit: 's', accent: true),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Digits extends StatelessWidget {
  const _Digits({required this.value, required this.unit, this.accent = false});

  final int value;
  final String unit;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final text = value.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: accent ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.6),
                end: Offset.zero,
              ).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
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
          ),
          const SizedBox(width: 2),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(unit,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
