import '../data/models/transit_line.dart';

/// Which way along the line a train goes. [up] follows the order of the stations in the data.
enum LineDirection { up, down }

/// A train that is on the line right now.
class SimTrain {
  const SimTrain({
    required this.direction,
    required this.position,
    required this.departedAt,
  });

  final LineDirection direction;

  /// Fractional station number along the line, 0 at the first station of the data.
  final double position;

  /// Minutes from midnight (today) when it left its first station. Unique per direction, so it works as a key.
  final double departedAt;
}

/// How soon a train reaches a station.
class SimDeparture {
  const SimDeparture({required this.atMinute, required this.inSeconds});

  /// Minutes from midnight (today). Can be more than 1440 after midnight.
  final double atMinute;
  final int inSeconds;

  /// "HH:mm"
  String get label {
    final m = atMinute.floor() % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}

enum ServiceState { running, notStarted, ended }

/// Works out train positions from the gap between trains. It is an estimate, not live data.
/// Every train is treated as stopping at every station, at the same speed.
class TransitSim {
  TransitSim(this.line) : _schedule = _buildSchedule(line);

  final TransitLine line;
  final List<double> _schedule;

  static const _peakWindows = [(8 * 60, 11 * 60), (17 * 60, 21 * 60)];

  int get stationCount => line.stops.length;
  double get tripMinutes => (stationCount - 1) * line.minutesPerStop;

  static double _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60.0 + int.parse(p[1]);
  }

  /// Minutes between trains at this time of day.
  int headwayAt(double minuteOfDay) {
    final m = minuteOfDay % 1440;
    final peak = _peakWindows.any((w) => m >= w.$1 && m < w.$2);
    return peak ? line.peakHeadwayMinutes : line.offPeakHeadwayMinutes;
  }

  /// Gap between trains right now.
  int headwayNow(DateTime now) => headwayAt(_minuteOfDay(now));

  static List<double> _buildSchedule(TransitLine line) {
    final first = _minutes(line.firstTrain);
    var last = _minutes(line.lastTrain);
    if (last <= first) last += 1440;
    final sim = <double>[];
    var t = first;
    while (t <= last) {
      sim.add(t);
      final m = t % 1440;
      final peak = _peakWindows.any((w) => m >= w.$1 && m < w.$2);
      t += peak ? line.peakHeadwayMinutes : line.offPeakHeadwayMinutes;
    }
    return sim;
  }

  /// Departures from the first station, for yesterday, today and tomorrow, as minutes from today's midnight.
  Iterable<double> get _allDepartures sync* {
    for (final day in [-1, 0, 1]) {
      for (final d in _schedule) {
        yield d + day * 1440;
      }
    }
  }

  static double _minuteOfDay(DateTime now) =>
      now.hour * 60 + now.minute + now.second / 60.0;

  /// Station index of the data, for a train going [dir] that has covered [travelled] stations.
  double _positionOnLine(LineDirection dir, double travelled) =>
      dir == LineDirection.up ? travelled : (stationCount - 1) - travelled;

  /// Trains on the line right now, both ways.
  List<SimTrain> trainsOnLine(DateTime now) {
    final nowMin = _minuteOfDay(now);
    final result = <SimTrain>[];
    for (final dep in _allDepartures) {
      final elapsed = nowMin - dep;
      if (elapsed < 0 || elapsed > tripMinutes) continue;
      final travelled = elapsed / line.minutesPerStop;
      for (final dir in LineDirection.values) {
        result.add(SimTrain(
          direction: dir,
          position: _positionOnLine(dir, travelled),
          departedAt: dep,
        ));
      }
    }
    return result;
  }

  /// Next trains to reach station [index] going [dir].
  List<SimDeparture> nextAt(
    int index,
    LineDirection dir,
    DateTime now, {
    int count = 3,
  }) {
    final nowMin = _minuteOfDay(now);
    final stopsFromStart =
        dir == LineDirection.up ? index : (stationCount - 1) - index;
    final offset = stopsFromStart * line.minutesPerStop;
    final result = <SimDeparture>[];
    for (final dep in _allDepartures) {
      final at = dep + offset;
      if (at < nowMin) continue;
      result.add(
          SimDeparture(atMinute: at, inSeconds: ((at - nowMin) * 60).round()));
    }
    result.sort((a, b) => a.atMinute.compareTo(b.atMinute));
    return result.take(count).toList();
  }

  /// Is the line running right now, or when does it start.
  ServiceState state(DateTime now) {
    if (trainsOnLine(now).isNotEmpty) return ServiceState.running;
    final nowMin = _minuteOfDay(now);
    final first = _minutes(line.firstTrain);
    return nowMin < first ? ServiceState.notStarted : ServiceState.ended;
  }
}
