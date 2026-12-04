import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/models/train_detail.dart';
import 'train_position.dart';

/// Recomputes where the train is every second, so countdowns and animation stay fresh.
/// It can also warn you before a chosen stop, as long as the app is open.
class LiveTrainController extends ChangeNotifier {
  LiveTrainController(this.train) {
    position = _now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      position = _now();
      _checkAlert();
      notifyListeners();
    });
  }

  final TrainDetail train;
  late TrainPosition position;
  late final Timer _timer;

  /// Stop the user wants to be warned about, and how many minutes before it.
  int? alertStopIndex;
  int alertLeadMinutes = 10;

  /// True once the warning has gone off. The screen shows a message, then calls [dismissAlert].
  bool alertFired = false;

  TrainPosition _now() => TrainPosition.compute(train.route, DateTime.now(),
      runDays: train.runDays);

  void setAlert(int stopIndex, int leadMinutes) {
    alertStopIndex = stopIndex;
    alertLeadMinutes = leadMinutes;
    alertFired = false;
    notifyListeners();
  }

  void clearAlert() {
    alertStopIndex = null;
    alertFired = false;
    notifyListeners();
  }

  void dismissAlert() => clearAlert();

  void _checkAlert() {
    final stop = alertStopIndex;
    if (stop == null || alertFired) return;
    final running = position.status == TrainStatus.running ||
        position.status == TrainStatus.atStation;
    if (!running || stop < position.prevIndex) return;
    if (position.untilArrival(stop) <= Duration(minutes: alertLeadMinutes)) {
      alertFired = true;
      _buzz();
    }
  }

  Future<void> _buzz() async {
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await SystemSound.play(SystemSoundType.alert);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
