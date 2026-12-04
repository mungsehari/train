import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../station/data/models/station.dart';
import '../../data/models/saved_trip.dart';

/// Routes the user saved, like "home to work". Kept on the device.
class SavedTripsController extends ChangeNotifier {
  SavedTripsController() {
    _load();
  }

  static const _key = 'saved_trips';

  List<SavedTrip> trips = [];

  bool isSaved(Station from, Station to) =>
      trips.any((t) => t.matches(from, to));

  Future<void> toggle(Station from, Station to) async {
    if (isSaved(from, to)) {
      trips = trips.where((t) => !t.matches(from, to)).toList();
    } else {
      trips = [SavedTrip(from: from, to: to), ...trips];
    }
    notifyListeners();
    await _save();
  }

  Future<void> remove(SavedTrip trip) => toggle(trip.from, trip.to);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      trips = (prefs.getStringList(_key) ?? [])
          .map((e) => SavedTrip.fromJson(jsonDecode(e) as Map<String, dynamic>))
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
          _key, trips.map((t) => jsonEncode(t.toJson())).toList());
    } catch (_) {
      // Not saving is not fatal.
    }
  }
}
