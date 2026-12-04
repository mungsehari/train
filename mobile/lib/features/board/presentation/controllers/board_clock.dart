import 'dart:async';

import 'package:flutter/foundation.dart';

/// One shared clock for the board. Every train on screen listens to it, so we run a single timer.
class BoardClock extends ChangeNotifier {
  BoardClock() {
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
