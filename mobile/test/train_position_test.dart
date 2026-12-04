import 'package:flutter_test/flutter_test.dart';
import 'package:train_app/features/train/data/models/train_detail.dart';
import 'package:train_app/features/train/domain/train_position.dart';

RouteStop stop(String code, String? arr, String? dep, {int day = 0}) =>
    RouteStop(
      stationCode: code,
      stationName: code,
      arrival: arr,
      departure: dep,
      platform: null,
      dayOffset: day,
    );

void main() {
  // A 10:00, B 11:00 to 11:10, C 12:00.
  final route = [
    stop('A', null, '10:00'),
    stop('B', '11:00', '11:10'),
    stop('C', '12:00', null),
  ];
  final day = DateTime(2026, 10, 24);

  TrainPosition at(int h, int m, {List<RouteStop>? r, List<bool>? runDays}) =>
      TrainPosition.compute(r ?? route, DateTime(2026, 10, 24, h, m),
          runDays: runDays);

  test('running between two stops', () {
    final p = at(10, 30);
    expect(p.status, TrainStatus.running);
    expect(p.prevIndex, 0);
    expect(p.nextIndex, 1);
    expect(p.segmentProgress, closeTo(0.5, 0.001));
    expect(p.untilNext, const Duration(minutes: 30));
  });

  test('standing at a station', () {
    final p = at(11, 5);
    expect(p.status, TrainStatus.atStation);
    expect(p.prevIndex, 1);
    expect(p.untilNext, const Duration(minutes: 5));
  });

  test('before the first departure, today', () {
    final p = at(9, 0);
    expect(p.status, TrainStatus.notStarted);
    expect(p.untilNext, const Duration(hours: 1));
    expect(p.originDate, day);
  });

  test('just after reaching the destination shows completed', () {
    final p = at(12, 30);
    expect(p.status, TrainStatus.completed);
    expect(p.routeProgress, 1);
  });

  test('long after arrival shows the next start', () {
    final p = at(20, 0);
    expect(p.status, TrainStatus.notStarted);
    expect(p.originDate, DateTime(2026, 10, 25));
  });

  test('overnight train that started yesterday is still running', () {
    final night = [
      stop('A', null, '22:00'),
      stop('B', '02:00', null, day: 1),
    ];
    final p = at(0, 0, r: night);
    expect(p.status, TrainStatus.running);
    expect(p.originDate, DateTime(2026, 10, 23));
    expect(p.segmentProgress, closeTo(0.5, 0.001));
  });

  test('skips days the train does not run', () {
    // 2026-10-24 is a Saturday. Run only on Monday.
    final mondayOnly = [true, false, false, false, false, false, false];
    final p = at(10, 30, runDays: mondayOnly);
    expect(p.status, TrainStatus.notStarted);
    expect(p.originDate.weekday, DateTime.monday);
  });

  test('timetable going backwards does not break', () {
    final messy = [
      stop('A', null, '10:00'),
      stop('B', '09:50', '10:10'),
      stop('C', '10:30', null),
    ];
    final p = at(10, 5, r: messy);
    expect(p.status, TrainStatus.atStation);
    expect(p.prevIndex, 1);
  });
}
