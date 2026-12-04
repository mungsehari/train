import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_utils.dart';

/// Row of the next days, like the date picker on a movie booking app.
class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelected,
  });

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final d = days[i];
          final isSelected = d == selected;
          final onColor = isSelected ? Colors.white : pal.textPrimary;
          final subColor = isSelected ? Colors.white70 : pal.textSecondary;
          return GestureDetector(
            onTap: () => onSelected(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: 56,
              transform: Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.brand : pal.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: isSelected ? AppColors.brand : pal.border),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.brand.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                      i == 0
                          ? context.tr('today')
                          : weekdayShort[d.weekday - 1],
                      style: TextStyle(fontSize: 11, color: subColor)),
                  const SizedBox(height: 2),
                  Text('${d.day}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: onColor)),
                  Text(monthShort[d.month - 1],
                      style: TextStyle(fontSize: 10, color: subColor)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
