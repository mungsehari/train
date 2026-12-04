import '../data/models/train_detail.dart';

enum TrainStatus { notStarted, running, atStation, completed }

/// Where a train should be right now, worked out from its timetable.
/// This is an estimate. It does not know about delays.
class TrainPosition {
  const TrainPosition({
    required this.status,
    required this.prevIndex,
    required this.nextIndex,
    required this.segmentProgress,
    required this.routeProgress,
    required this.untilNext,
    required this.originDate,
    this.arrivalMinutes = const [],
    this.nowMinutes = 0,
  });

  final TrainStatus status;

  /// Last stop the train left or is standing at.
  final int prevIndex;

  /// Stop the train is heading to. Same as [prevIndex] when at a station or not moving.
  final int nextIndex;

  /// 0 to 1 between [prevIndex] and [nextIndex].
  final double segmentProgress;

  /// 0 to 1 over the whole journey, by time.
  final double routeProgress;

  /// Running: time to reach [nextIndex]. At station: time to leave. Not started: time to start.
  final Duration untilNext;

  /// The day this run left its first station.
  final DateTime originDate;

  /// Arrival minute of every stop, counted from midnight of [originDate].
  final List<double> arrivalMinutes;

  /// Now, counted the same way.
  final double nowMinutes;

  /// Time until the train reaches stop [index]. Zero or negative if already past.
  Duration untilArrival(int index) {
    if (index < 0 || index >= arrivalMinutes.length) return Duration.zero;
    return Duration(
        seconds: ((arrivalMinutes[index] - nowMinutes) * 60).round());
  }

  TrainPosition _withClock(List<double> arrivals, double now) => TrainPosition(
        status: status,
        prevIndex: prevIndex,
        nextIndex: nextIndex,
        segmentProgress: segmentProgress,
        routeProgress: routeProgress,
        untilNext: untilNext,
        originDate: originDate,
        arrivalMinutes: arrivals,
        nowMinutes: now,
      );

  /// Position along the route as a fractional stop number, for drawing.
  double get indexPosition =>
      prevIndex + (nextIndex - prevIndex) * segmentProgress;

  /// Picks the run of the train that matters right now and returns where it is.
  ///
  /// A train that started yesterday may still be running, so earlier start dates are checked too.
  /// [runDays] is Monday first. If null (unknown), the train is assumed to run every day.
  static TrainPosition compute(
    List<RouteStop> route,
    DateTime now, {
    List<bool>? runDays,
  }) {
    final times = _times(route);
    final today = DateTime(now.year, now.month, now.day);
    final maxDay = route.last.dayOffset;

    TrainPosition? running;
    TrainPosition? recentlyCompleted;
    TrainPosition? upcoming;
    TrainPosition? lastCompleted;

    // Look back for runs still on the way, and a week ahead for the next run of a rare train.
    for (var k = -maxDay; k <= 7; k++) {
      final origin = DateTime(today.year, today.month, today.day + k);
      if (runDays != null && !runDays[origin.weekday - 1]) continue;

      final nowMin = now.difference(origin).inSeconds / 60.0;
      final p = _at(times, nowMin, origin)
          ._withClock(times.map((t) => t.arrive).toList(), nowMin);
      switch (p.status) {
        case TrainStatus.running:
        case TrainStatus.atStation:
          running ??= p;
        case TrainStatus.completed:
          lastCompleted = p;
          final ago = nowMin - times.last.arrive;
          if (ago <= 120) recentlyCompleted = p;
        case TrainStatus.notStarted:
          if (upcoming == null || p.untilNext < upcoming.untilNext) {
            upcoming = p;
          }
      }
    }

    return running ??
        recentlyCompleted ??
        upcoming ??
        lastCompleted ??
        _at(times, 0, today);
  }

  static TrainPosition _at(List<_Time> t, double nowMin, DateTime origin) {
    final n = t.length;
    final first = t.first.depart;
    final last = t.last.arrive;
    final total = last - first;
    double progress(double m) =>
        total <= 0 ? 1.0 : ((m - first) / total).clamp(0.0, 1.0);
    Duration minutes(double m) =>
        Duration(seconds: (m * 60).round().clamp(0, 1 << 30));

    if (nowMin < first) {
      return TrainPosition(
        status: TrainStatus.notStarted,
        prevIndex: 0,
        nextIndex: 0,
        segmentProgress: 0,
        routeProgress: 0,
        untilNext: minutes(first - nowMin),
        originDate: origin,
      );
    }
    if (nowMin >= last) {
      return TrainPosition(
        status: TrainStatus.completed,
        prevIndex: n - 1,
        nextIndex: n - 1,
        segmentProgress: 0,
        routeProgress: 1,
        untilNext: Duration.zero,
        originDate: origin,
      );
    }
    for (var i = 0; i < n; i++) {
      if (nowMin >= t[i].arrive && nowMin < t[i].depart) {
        return TrainPosition(
          status: TrainStatus.atStation,
          prevIndex: i,
          nextIndex: i,
          segmentProgress: 0,
          routeProgress: progress(nowMin),
          untilNext: minutes(t[i].depart - nowMin),
          originDate: origin,
        );
      }
      if (i < n - 1 && nowMin >= t[i].depart && nowMin < t[i + 1].arrive) {
        final span = t[i + 1].arrive - t[i].depart;
        return TrainPosition(
          status: TrainStatus.running,
          prevIndex: i,
          nextIndex: i + 1,
          segmentProgress: span <= 0 ? 1 : (nowMin - t[i].depart) / span,
          routeProgress: progress(nowMin),
          untilNext: minutes(t[i + 1].arrive - nowMin),
          originDate: origin,
        );
      }
    }
    // Should not happen. Treat as not moving at the last stop.
    return TrainPosition(
      status: TrainStatus.completed,
      prevIndex: n - 1,
      nextIndex: n - 1,
      segmentProgress: 0,
      routeProgress: 1,
      untilNext: Duration.zero,
      originDate: origin,
    );
  }

  /// Stop times as minutes from midnight of the day the train left its first station.
  static List<_Time> _times(List<RouteStop> route) {
    double minutes(String hhmm, int day) {
      final p = hhmm.split(':');
      return day * 1440.0 + int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    final result = <_Time>[];
    var floor = 0.0;
    for (final s in route) {
      final a = s.arrival == null ? null : minutes(s.arrival!, s.dayOffset);
      final d = s.departure == null ? null : minutes(s.departure!, s.dayOffset);
      // Timetable rows can be out of order. Never let time go backwards.
      final arrive = ((a ?? d) ?? floor).clamp(floor, double.infinity);
      final depart = ((d ?? a) ?? arrive).clamp(arrive, double.infinity);
      result.add(_Time(arrive, depart));
      floor = depart;
    }
    return result;
  }
}

class _Time {
  const _Time(this.arrive, this.depart);
  final double arrive;
  final double depart;
}
