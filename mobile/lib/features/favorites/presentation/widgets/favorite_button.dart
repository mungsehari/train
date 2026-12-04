import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/favorite_train.dart';
import '../favorites_controller.dart';

/// Heart that pops when tapped.
class FavoriteButton extends StatefulWidget {
  const FavoriteButton({
    super.key,
    required this.train,
    this.size = 24,
    this.offColor,
  });

  final FavoriteTrain train;
  final double size;
  final Color? offColor;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 380));

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.5, end: 0.9), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.0), weight: 30),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOut));

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesController>();
    final on = favorites.isFavorite(widget.train.number);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!on) _pop.forward(from: 0);
        favorites.toggle(widget.train);
      },
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ScaleTransition(
          scale: _scale,
          child: Icon(
            on ? Icons.favorite : Icons.favorite_border,
            size: widget.size,
            color:
                on ? Colors.redAccent : (widget.offColor ?? AppColors.accent),
          ),
        ),
      ),
    );
  }
}
