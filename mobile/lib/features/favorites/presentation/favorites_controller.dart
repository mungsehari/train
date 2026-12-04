import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/favorite_train.dart';

/// Trains the user hearted. Saved on the device.
class FavoritesController extends ChangeNotifier {
  FavoritesController() {
    _load();
  }

  static const _key = 'favorite_trains';

  List<FavoriteTrain> trains = [];

  bool isFavorite(String number) => trains.any((t) => t.number == number);

  Future<void> toggle(FavoriteTrain train) async {
    if (isFavorite(train.number)) {
      trains = trains.where((t) => t.number != train.number).toList();
    } else {
      trains = [train, ...trains];
    }
    notifyListeners();
    await _save();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      trains = (prefs.getStringList(_key) ?? [])
          .map((e) =>
              FavoriteTrain.fromJson(jsonDecode(e) as Map<String, dynamic>))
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
          _key, trains.map((t) => jsonEncode(t.toJson())).toList());
    } catch (_) {
      // Not saving is not fatal.
    }
  }
}
