import 'package:flutter/foundation.dart';

import '../../../../core/utils/time_utils.dart';
import '../../../station/data/models/station.dart';
import '../../data/models/connection.dart';
import '../../data/models/trip.dart';
import '../../data/repositories/trip_repository.dart';

enum TripSort { earliest, fastest }

/// Time of day for the departure filter.
enum TimeBand {
  morning(5, 12),
  afternoon(12, 17),
  evening(17, 21),
  night(21, 5);

  const TimeBand(this.from, this.to);
  final int from;
  final int to;

  bool contains(int hour) =>
      from < to ? hour >= from && hour < to : hour >= from || hour < to;
}

class TripController extends ChangeNotifier {
  TripController(this._repo, {this.from, this.to}) {
    if (ready) search();
  }

  static const dayCount = 7;

  final TripRepository _repo;
  bool _disposed = false;

  Station? from;
  Station? to;
  final DateTime today = dateOnly(DateTime.now());
  late DateTime date = today;

  /// Turns by half a rotation each swap, so the swap icon spins.
  double swapTurns = 0;

  List<Trip>? trips;
  String? error;
  bool loading = false;

  TripSort sort = TripSort.earliest;
  TimeBand? band;

  List<Connection>? connections;
  bool loadingConnections = false;

  List<DateTime> get days =>
      List.generate(dayCount, (i) => today.add(Duration(days: i)));

  bool get ready => from != null && to != null;

  /// The trips after the time filter and sort chosen by the user.
  List<Trip> get visible {
    var list = (trips ?? const <Trip>[])
        .where((t) => band == null || band!.contains(_hour(t.departure)))
        .toList();
    if (sort == TripSort.fastest) {
      list.sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));
    }
    return list;
  }

  /// Train numbers that get a "Fastest" or "Earliest" badge.
  String? get fastestNumber =>
      _pick((a, b) => a.durationMinutes <= b.durationMinutes);

  String? get earliestNumber =>
      _pick((a, b) => a.departure.compareTo(b.departure) <= 0);

  String? _pick(bool Function(Trip a, Trip b) better) {
    final all = trips;
    if (all == null || all.length < 2) return null;
    var best = all.first;
    for (final t in all.skip(1)) {
      if (!better(best, t)) best = t;
    }
    return best.trainNumber;
  }

  static int _hour(String hhmm) => int.parse(hhmm.split(':').first);

  void setFrom(Station s) {
    from = s;
    search();
  }

  void setTo(Station s) {
    to = s;
    search();
  }

  void swap() {
    final f = from;
    from = to;
    to = f;
    swapTurns += 0.5;
    search();
  }

  void selectDate(DateTime d) {
    date = d;
    search();
  }

  void setSort(TripSort s) {
    sort = s;
    _notify();
  }

  void setBand(TimeBand? b) {
    band = b;
    _notify();
  }

  Future<void> search() async {
    connections = null;
    if (!ready) {
      _notify();
      return;
    }
    if (from!.code == to!.code) {
      trips = [];
      error = null;
      _notify();
      return;
    }
    loading = true;
    error = null;
    _notify();
    try {
      trips = await _repo.between(from!.code, to!.code, date);
    } catch (e) {
      error = '$e';
    }
    loading = false;
    _notify();
    // With no direct train, look for one with a change right away.
    if (error == null && (trips?.isEmpty ?? false)) loadConnections();
  }

  Future<void> loadConnections() async {
    if (!ready || loadingConnections) return;
    loadingConnections = true;
    _notify();
    try {
      connections = await _repo.connecting(from!.code, to!.code, date);
    } catch (_) {
      connections = [];
    }
    loadingConnections = false;
    _notify();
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
