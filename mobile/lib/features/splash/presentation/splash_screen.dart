import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/routes.dart';
import '../../../core/widgets/animated_train.dart';
import '../../shell/presentation/root_shell.dart';

/// Short intro: a train rushes past, the name fades in, then home opens.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(appRoute(const RootShell()));
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.brandDark, AppColors.brand],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: fade,
              child: ScaleTransition(
                scale: Tween(begin: 0.8, end: 1.0).animate(fade),
                child: const Icon(Icons.train, size: 64, color: Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            FadeTransition(
              opacity: fade,
              child: Text(context.tr('app_name'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 4),
            FadeTransition(
              opacity: fade,
              child: Text(context.tr('splash_tag'),
                  style: const TextStyle(color: Colors.white70)),
            ),
            const SizedBox(height: 36),
            const AnimatedTrain(
              height: 56,
              duration: Duration(milliseconds: 1800),
              coaches: 4,
            ),
          ],
        ),
      ),
    );
  }
}
