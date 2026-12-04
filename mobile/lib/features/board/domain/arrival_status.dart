import '../data/models/board.dart';

/// Where a train is, from the point of view of one station.
enum ArrivalPhase {
  /// More than the radar window away.
  later,

  /// On its way, inside the radar window.
  coming,

  /// Standing at the platform.
  atPlatform,

  /// Already left, or already gone through.
  departed,

  /// Starts its journey at this station, and has not left yet.
  startsHere,
}

/// Worked out from the timetable and the clock. It does not know about delays.
class ArrivalStatus {
  const ArrivalStatus({
    required this.phase,
    required this.time,
    required this.approach,
    this.passes = false,
    this.arrived = false,
  });

  final ArrivalPhase phase;

  /// later, coming, startsHere: time until it arrives or starts.
  /// atPlatform: time until it leaves (zero if it ends here).
  /// departed: time since it left.
  final Duration time;

  /// 0 (far) to 1 (at the station). Used to place the train on a track.
  final double approach;

  /// The train goes through without stopping.
  final bool passes;

  /// atPlatform and the train ends its journey here.
  final bool arrived;

  static const defaultWindowMinutes = 30;

  static ArrivalStatus of(
    BoardEntry e,
    DateTime now, {
    int windowMinutes = defaultWindowMinutes,
  }) {
    final window = Duration(minutes: windowMinutes);
    final arrivalAt = _around(e.arrival ?? e.departure!, now);
    final remaining = arrivalAt.difference(now);
    final passes = e.kind == 'PASSES';

    ArrivalStatus before() {
      if (remaining > window) {
        return ArrivalStatus(
            phase: ArrivalPhase.later,
            time: remaining,
            approach: 0,
            passes: passes);
      }
      final approach =
          (1 - remaining.inSeconds / window.inSeconds).clamp(0.0, 1.0);
      return ArrivalStatus(
          phase: ArrivalPhase.coming,
          time: remaining,
          approach: approach,
          passes: passes);
    }

    ArrivalStatus departed(Duration since) => ArrivalStatus(
        phase: ArrivalPhase.departed, time: since, approach: 1, passes: passes);

    switch (e.kind) {
      case 'ORIGINATES':
        return remaining > Duration.zero
            ? ArrivalStatus(
                phase: ArrivalPhase.startsHere, time: remaining, approach: 0)
            : departed(-remaining);
      case 'PASSES':
        return remaining > Duration.zero ? before() : departed(-remaining);
      case 'TERMINATES':
        return remaining > Duration.zero
            ? before()
            : const ArrivalStatus(
                phase: ArrivalPhase.atPlatform,
                time: Duration.zero,
                approach: 1,
                arrived: true);
      default:
        if (remaining > Duration.zero) return before();
        // Leaving time, on the same day as the arrival (or the next if it crosses midnight).
        final parts = e.departure!.split(':');
        var leaveAt = DateTime(arrivalAt.year, arrivalAt.month, arrivalAt.day,
            int.parse(parts[0]), int.parse(parts[1]));
        if (leaveAt.isBefore(arrivalAt)) {
          leaveAt = leaveAt.add(const Duration(days: 1));
        }
        return now.isBefore(leaveAt)
            ? ArrivalStatus(
                phase: ArrivalPhase.atPlatform,
                time: leaveAt.difference(now),
                approach: 1)
            : departed(now.difference(leaveAt));
    }
  }

  /// The moment "HH:mm" means, for a train on a board that shows a few minutes back and a day ahead.
  /// Looks at yesterday, today and tomorrow and takes the first that is not more than 2 hours past.
  static DateTime _around(String hhmm, DateTime now) {
    final parts = hhmm.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    for (var d = -1; d <= 1; d++) {
      final t = DateTime(now.year, now.month, now.day + d, h, m);
      if (t.difference(now) >= const Duration(hours: -2)) return t;
    }
    return DateTime(now.year, now.month, now.day + 1, h, m);
  }
}
