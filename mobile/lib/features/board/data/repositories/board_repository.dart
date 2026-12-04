import '../../../../core/network/api_client.dart';
import '../../../../core/utils/time_utils.dart';
import '../models/board.dart';

class BoardRepository {
  BoardRepository(this._api);

  final ApiClient _api;

  /// Today: next [hours] from now. Another date: the whole day.
  Future<StationBoard> board(String stationCode,
      {required DateTime date, int hours = 3}) async {
    final json = await _api.get(
      '/api/stations/$stationCode/board',
      query: {'date': isoDate(date), 'hours': '$hours'},
    );
    return StationBoard.fromJson(json as Map<String, dynamic>);
  }
}
