import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/settings_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_train.dart';

class HeroHeader extends StatelessWidget {
  const HeroHeader({super.key, required this.onSearchTap});

  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            settings.isDark ? const Color(0xFF0B1030) : AppColors.brandDark,
            AppColors.brand,
          ],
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
                const Icon(Icons.train, color: Colors.white),
                const SizedBox(width: 8),
                Text(context.tr('app_name'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: context.tr('language'),
                  icon: const Icon(Icons.translate, color: Colors.white),
                  onSelected: settings.setLanguage,
                  itemBuilder: (_) => [
                    for (final e in supportedLanguages.entries)
                      CheckedPopupMenuItem(
                        value: e.key,
                        checked: settings.language == e.key,
                        child: Text(e.value),
                      ),
                  ],
                ),
                IconButton(
                  tooltip: context.tr('dark_mode'),
                  onPressed: settings.toggleTheme,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) => RotationTransition(
                      turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Icon(
                      settings.isDark ? Icons.light_mode : Icons.dark_mode,
                      key: ValueKey(settings.isDark),
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('hero_title'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.15,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(context.tr('hero_sub'),
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  const AnimatedTrain(height: 44),
                  const SizedBox(height: 12),
                  Material(
                    color: context.pal.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: onSearchTap,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        child: Row(
                          children: [
                            Icon(Icons.search,
                                color: context.pal.textSecondary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(context.tr('search_hint'),
                                  style: TextStyle(
                                      color: context.pal.textSecondary)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
