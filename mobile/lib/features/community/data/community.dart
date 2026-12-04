import '../../../core/network/api_client.dart';
import '../../../core/device/device_id.dart';

class Community {
  const Community({
    required this.reports,
    required this.ratingAverage,
    required this.ratingCount,
    required this.windowHours,
  });

  /// Report type to how many in the last [windowHours] hours.
  final Map<String, int> reports;
  final double? ratingAverage;
  final int ratingCount;
  final int windowHours;

  factory Community.fromJson(Map<String, dynamic> json) => Community(
        reports: (json['reports'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toInt())),
        ratingAverage: (json['ratingAverage'] as num?)?.toDouble(),
        ratingCount: (json['ratingCount'] as num).toInt(),
        windowHours: (json['reportWindowHours'] as num).toInt(),
      );
}

class CommunityRepository {
  CommunityRepository(this._api);

  final ApiClient _api;

  Future<Community> load(String train) async => Community.fromJson(
      await _api.get('/api/trains/$train/community') as Map<String, dynamic>);

  Future<Community> report(String train, String type) async =>
      Community.fromJson(await _api.post('/api/trains/$train/reports', {
        'type': type,
        'deviceId': await DeviceId.get()
      }) as Map<String, dynamic>);

  Future<Community> rate(String train, int stars) async =>
      Community.fromJson(await _api.post('/api/trains/$train/rating', {
        'stars': stars,
        'deviceId': await DeviceId.get()
      }) as Map<String, dynamic>);
}
