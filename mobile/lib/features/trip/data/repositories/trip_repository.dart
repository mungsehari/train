import '../../../../core/network/api_client.dart';
import '../../../../core/utils/time_utils.dart';
import '../models/connection.dart';
import '../models/trip.dart';

class TripRepository {
  TripRepository(this._api);

  final ApiClient _api;

  Future<List<Trip>> between(String from, String to, DateTime date) async {
    final json = await _api.get('/api/trips',
        query: {'from': from, 'to': to, 'date': isoDate(date)});
    return (json as List)
        .map((e) => Trip.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Journeys with one change of train.
  Future<List<Connection>> connecting(
      String from, String to, DateTime date) async {
    final json = await _api.get('/api/trips/connecting',
        query: {'from': from, 'to': to, 'date': isoDate(date)});
    return (json as List)
        .map((e) => Connection.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
