import '../../../../core/network/api_client.dart';
import '../models/station.dart';

class StationRepository {
  StationRepository(this._api);

  final ApiClient _api;

  Future<List<Station>> search(String query) async {
    final json = await _api.get('/api/stations', query: {'q': query});
    return _parse(json);
  }

  Future<List<Station>> nearby(double lat, double lng, {int limit = 3}) async {
    final json = await _api.get('/api/stations/nearby',
        query: {'lat': '$lat', 'lng': '$lng', 'limit': '$limit'});
    return _parse(json);
  }

  List<Station> _parse(dynamic json) => (json as List)
      .map((e) => Station.fromJson(e as Map<String, dynamic>))
      .toList();
}
