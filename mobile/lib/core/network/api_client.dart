import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// True while the last answer came from the saved copy, not the server.
  static final ValueNotifier<bool> offline = ValueNotifier(false);

  final http.Client _client;

  /// GET and decode JSON. Good answers are saved, and used when the network is down.
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path')
        .replace(queryParameters: query);
    final cacheKey = 'cache:$uri';
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 404) throw ApiException('Not found');
      if (res.statusCode == 400) throw ApiException('Invalid request');
      if (res.statusCode != 200) {
        throw ApiException('Server error (${res.statusCode})');
      }
      final body = utf8.decode(res.bodyBytes);
      offline.value = false;
      _save(cacheKey, body);
      return jsonDecode(body);
    } on ApiException {
      rethrow;
    } catch (_) {
      final saved = await _load(cacheKey);
      if (saved != null) {
        offline.value = true;
        return jsonDecode(saved);
      }
      throw ApiException('Cannot reach server. Check your connection.');
    }
  }

  /// POST a JSON body and decode the JSON answer. Not cached.
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
    try {
      final res = await _client
          .post(uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 409) throw ApiException('Already done');
      if (res.statusCode == 404) throw ApiException('Not found');
      if (res.statusCode != 200) {
        throw ApiException('Server error (${res.statusCode})');
      }
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Cannot reach server. Check your connection.');
    }
  }

  Future<void> _save(String key, String body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, body);
    } catch (_) {
      // Caching is a bonus.
    }
  }

  Future<String?> _load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }
}
