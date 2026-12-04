import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../data/community.dart';

/// Star rating and quick "is it crowded / late / clean" reports from other travellers.
class CommunityCard extends StatefulWidget {
  const CommunityCard({super.key, required this.trainNumber});

  final String trainNumber;

  @override
  State<CommunityCard> createState() => _CommunityCardState();
}

class _CommunityCardState extends State<CommunityCard> {
  static const _types = {
    'ON_TIME': Icons.check_circle_outline,
    'LATE': Icons.schedule,
    'CROWDED': Icons.groups,
    'CLEAN': Icons.auto_awesome,
    'DIRTY': Icons.delete_outline,
  };

  final _repo = CommunityRepository(ApiClient());
  Community? _data;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final c = await _repo.load(widget.trainNumber);
      if (mounted) setState(() => _data = c);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _send(Future<Community> Function() call) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final thanks = context.trRead('thanks');
    final already = context.trRead('already_reported');
    try {
      final c = await call();
      if (mounted) setState(() => _data = c);
      messenger.showSnackBar(SnackBar(content: Text(thanks)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(e.message == 'Already done' ? already : e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final d = _data;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.border),
      ),
      child: _failed
          ? Text(context.tr('community_unavailable'),
              style: TextStyle(color: pal.textSecondary))
          : d == null
              ? const SizedBox(
                  height: 40,
                  child:
                      Center(child: CircularProgressIndicator(strokeWidth: 2)))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('community'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          GestureDetector(
                            onTap: () =>
                                _send(() => _repo.rate(widget.trainNumber, i)),
                            child: Icon(
                              (d.ratingAverage ?? 0) >= i - 0.25
                                  ? Icons.star
                                  : (d.ratingAverage ?? 0) >= i - 0.75
                                      ? Icons.star_half
                                      : Icons.star_border,
                              color: AppColors.accent,
                              size: 30,
                            ),
                          ),
                        const SizedBox(width: 8),
                        Text(
                            d.ratingCount == 0
                                ? context.tr('rate_train')
                                : '${d.ratingAverage}  (${d.ratingCount})',
                            style: TextStyle(color: pal.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                        context.tr('reports_window',
                            args: {'h': '${d.windowHours}'}),
                        style:
                            TextStyle(fontSize: 12, color: pal.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in _types.entries)
                          ActionChip(
                            avatar: Icon(e.value, size: 18),
                            label: Text(
                                '${context.tr('rep_${e.key}')}  ${d.reports[e.key] ?? 0}'),
                            onPressed: () => _send(
                                () => _repo.report(widget.trainNumber, e.key)),
                          ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
