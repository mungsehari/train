import 'package:flutter/material.dart';

import '../../../station/data/models/station.dart';

class StationChips extends StatelessWidget {
  const StationChips({super.key, required this.stations, required this.onTap});

  final List<Station> stations;
  final ValueChanged<Station> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in stations)
            ActionChip(label: Text(s.name), onPressed: () => onTap(s)),
        ],
      ),
    );
  }
}
