import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/routes.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/state_views.dart';
import '../../train/presentation/screens/train_detail_screen.dart';
import 'journeys_controller.dart';

class JourneysScreen extends StatelessWidget {
  const JourneysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<JourneysController>();
    final pal = context.pal;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('journeys')),
        actions: [
          if (c.journeys.isNotEmpty)
            IconButton(
              tooltip: context.tr('clear'),
              icon: const Icon(Icons.delete_sweep),
              onPressed: c.clear,
            ),
        ],
      ),
      body: c.journeys.isEmpty
          ? EmptyView(message: context.tr('no_journeys'), icon: Icons.luggage)
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Row(
                    children: [
                      _Stat(label: context.tr('this_week'), value: c.thisWeek),
                      const SizedBox(width: 10),
                      _Stat(
                          label: context.tr('this_month'), value: c.thisMonth),
                      const SizedBox(width: 10),
                      _Stat(label: context.tr('all_time'), value: c.total),
                    ],
                  ),
                ),
                const SectionHeaderPad(),
                for (var i = 0; i < c.journeys.length; i++)
                  FadeSlideIn(
                    index: i,
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        color: pal.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pal.border),
                      ),
                      child: ListTile(
                        onTap: () => Navigator.of(context).push(appRoute(
                            TrainDetailScreen(
                                number: c.journeys[i].trainNumber))),
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.brand,
                          child: Icon(Icons.train, color: Colors.white),
                        ),
                        title: Text(
                            '${c.journeys[i].trainNumber}  ${c.journeys[i].trainName}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${c.journeys[i].from}  >  ${c.journeys[i].to}'),
                        trailing: Text(c.journeys[i].date,
                            style: TextStyle(
                                fontSize: 12, color: pal.textSecondary)),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class SectionHeaderPad extends StatelessWidget {
  const SectionHeaderPad({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(height: 12);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.brandDark, Color(0xFF3A57C4)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.toDouble()),
              duration: const Duration(milliseconds: 700),
              builder: (_, v, __) => Text('${v.round()}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
            ),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
