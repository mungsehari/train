import '../../../../core/network/api_client.dart';
import '../models/live_status.dart';

class LiveStatusRepository {
  LiveStatusRepository(this._api);

  final ApiClient _api;

  Future<LiveStatus> live(String number) async => LiveStatus.fromJson(
      await _api.get('/api/trains/$number/live') as Map<String, dynamic>);
}
