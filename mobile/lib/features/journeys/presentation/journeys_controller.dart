import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/time_utils.dart';
import '../data/journey_log.dart';

/// The user's own travel diary. Kept on the device, never sent anywhere.
class JourneysController extends ChangeNotifier {
  JourneysController() {
    _load();
  }

  static const _key = 'journey_log';

  List<JourneyLog> journeys = [];

  /// Adds a journey. Returns false if the same train is already logged for that day.
  Future<bool> add(JourneyLog log) async {
    if (journeys
        .any((j) => j.trainNumber == log.trainNumber && j.date == log.date)) {
      return false;
    }
    journeys = [log, ...journeys];
    notifyListeners();
    await _save();
    return true;
  }

  Future<void> clear() async {
    journeys = [];
    notifyListeners();
    await _save();
  }

  int get total => journeys.length;

  int countSince(DateTime from) {
    final start = dateOnly(from);
    return journeys.where((j) => !j.day.isBefore(start)).length;
  }

  int get thisWeek =>
      countSince(DateTime.now().subtract(const Duration(days: 6)));

  int get thisMonth {
    final n = DateTime.now();
    return countSince(DateTime(n.year, n.month, 1));
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      journeys = (prefs.getStringList(_key) ?? [])
          .map(
              (e) => JourneyLog.fromJson(jsonDecode(e) as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (_) {
      // Start empty.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          _key, journeys.map((j) => jsonEncode(j.toJson())).toList());
    } catch (_) {
      // Not saving is not fatal.
    }
  }
}
