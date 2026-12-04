import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Gives the time on every frame, for smooth drawing. Own it from a State that uses a TickerProviderStateMixin.
class FrameClock {
  FrameClock(TickerProvider vsync) {
    _ticker = vsync.createTicker((_) => now.value = DateTime.now())..start();
  }

  final ValueNotifier<DateTime> now = ValueNotifier(DateTime.now());
  late final Ticker _ticker;

  void dispose() {
    _ticker.dispose();
    now.dispose();
  }
}

/// Gives the time once a second, for countdowns and widgets that glide between positions.
class SecondClock extends ChangeNotifier {
  SecondClock() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      now = DateTime.now();
      notifyListeners();
    });
  }

  DateTime now = DateTime.now();
  late final Timer _timer;

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
