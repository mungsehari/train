import '../../../../core/network/api_client.dart';
import '../models/train_detail.dart';
import '../models/train_summary.dart';

class TrainRepository {
  TrainRepository(this._api);

  final ApiClient _api;

  Future<TrainDetail> detail(String number) async {
    final json = await _api.get('/api/trains/$number');
    return TrainDetail.fromJson(json as Map<String, dynamic>);
  }

  /// Search by train number or name.
  Future<List<TrainSummary>> search(String query) async {
    final json = await _api.get('/api/trains', query: {'q': query});
    return (json as List)
        .map((e) => TrainSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
