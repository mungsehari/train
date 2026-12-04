import '../../../../core/network/api_client.dart';
import '../models/transit_line.dart';

class TransitRepository {
  TransitRepository(this._api);

  final ApiClient _api;

  Future<TransitData> lines(TransitMode mode) async {
    final json = await _api.get('/api/transit/lines',
        query: {'mode': mode == TransitMode.metro ? 'METRO' : 'LOCAL'});
    return TransitData.fromJson(json as Map<String, dynamic>);
  }
}
