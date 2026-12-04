import 'package:flutter/foundation.dart';

import '../../../../core/services/location_service.dart';
import '../../../station/data/local/recent_stations_store.dart';
import '../../../station/data/models/station.dart';
import '../../../station/data/repositories/station_repository.dart';

enum NearbyStatus { loading, ready, needsPermission, failed }

class HomeController extends ChangeNotifier {
  HomeController(this._stations, this._location, this._recents) {
    refresh();
  }

  final StationRepository _stations;
  final LocationService _location;
  final RecentStationsStore _recents;

  bool _disposed = false;

  List<Station> popular = [];
  List<Station> recent = [];
  List<Station> nearby = [];
  NearbyStatus nearbyStatus = NearbyStatus.loading;
  String? popularError;
  bool popularLoading = true;

  Future<void> refresh() async {
    await Future.wait([_loadPopular(), _loadRecent(), loadNearby()]);
  }

  Future<void> _loadPopular() async {
    popularLoading = true;
    popularError = null;
    _notify();
    try {
      popular = await _stations.search('');
    } catch (e) {
      popularError = '$e';
    }
    popularLoading = false;
    _notify();
  }

  Future<void> _loadRecent() async {
    recent = await _recents.load();
    _notify();
  }

  Future<void> loadNearby() async {
    nearbyStatus = NearbyStatus.loading;
    _notify();
    try {
      final pos = await _location.current();
      nearby = await _stations.nearby(pos.latitude, pos.longitude);
      nearbyStatus = NearbyStatus.ready;
    } on LocationException {
      nearbyStatus = NearbyStatus.needsPermission;
    } catch (_) {
      nearbyStatus = NearbyStatus.failed;
    }
    _notify();
  }

  Future<void> remember(Station station) async {
    await _recents.add(station);
    await _loadRecent();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
