import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/settings/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/favorites/presentation/favorites_controller.dart';
import 'features/journeys/presentation/journeys_controller.dart';
import 'features/trip/presentation/controllers/saved_trips_controller.dart';
import 'features/splash/presentation/splash_screen.dart';

class TrainApp extends StatelessWidget {
  const TrainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController()),
        ChangeNotifierProvider(create: (_) => FavoritesController()),
        ChangeNotifierProvider(create: (_) => SavedTripsController()),
        ChangeNotifierProvider(create: (_) => JourneysController()),
      ],
      child: Builder(
        builder: (context) {
          final settings = context.watch<SettingsController>();
          return MaterialApp(
            title: 'Train Board',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
