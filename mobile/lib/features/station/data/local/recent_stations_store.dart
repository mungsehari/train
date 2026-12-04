import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/station.dart';

/// Remembers the last few stations the user opened.
class RecentStationsStore {
  static const _key = 'recent_stations';
  static const _max = 5;

  Future<List<Station>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? [];
      return raw
          .map((e) => Station.fromJson(jsonDecode(e) as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> add(Station station) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await load();
      final updated = [
        station,
        ...current.where((s) => s.code != station.code),
      ].take(_max);
      await prefs.setStringList(
          _key, updated.map((s) => jsonEncode(s.toJson())).toList());
    } catch (_) {
      // Recents are a convenience. Ignore storage errors.
    }
  }
}
