import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// A random id made once per install. It is not a login, it only lets the server
/// count one report or rating per device.
class DeviceId {
  static const _key = 'device_id';
  static String? _cached;

  static Future<String> get() async {
    if (_cached != null) return _cached!;
    try {
      final prefs = await SharedPreferences.getInstance();
      var id = prefs.getString(_key);
      if (id == null) {
        id = _random();
        await prefs.setString(_key, id);
      }
      return _cached = id;
    } catch (_) {
      return _cached = _random();
    }
  }

  static String _random() {
    final r = Random.secure();
    return List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}
