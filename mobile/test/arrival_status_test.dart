import 'package:flutter_test/flutter_test.dart';
import 'package:train_app/features/board/data/models/board.dart';
import 'package:train_app/features/board/domain/arrival_status.dart';

BoardEntry entry(String kind, {String? arrival, String? departure}) =>
    BoardEntry(
      trainNumber: '1',
      trainName: 'T',
      trainType: 'EXPRESS',
      origin: 'A',
      destination: 'B',
      arrival: arrival,
      departure: departure,
      platform: null,
      kind: kind,
      minutesFromNow: 0,
    );

void main() {
  DateTime at(int h, int m, [int s = 0]) => DateTime(2026, 10, 24, h, m, s);

  test('far away train is later', () {
    final s = ArrivalStatus.of(
        entry('HALTS', arrival: '12:00', departure: '12:05'), at(10, 0));
    expect(s.phase, ArrivalPhase.later);
    expect(s.approach, 0);
  });

  test('train inside the window is coming and gets closer', () {
    final e = entry('HALTS', arrival: '10:20', departure: '10:25');
    final far = ArrivalStatus.of(e, at(10, 0));
    final near = ArrivalStatus.of(e, at(10, 15));
    expect(far.phase, ArrivalPhase.coming);
    expect(near.approach, greaterThan(far.approach));
    expect(near.time, const Duration(minutes: 5));
  });

  test('standing at the platform until it leaves', () {
    final s = ArrivalStatus.of(
        entry('HALTS', arrival: '10:20', departure: '10:25'), at(10, 22));
    expect(s.phase, ArrivalPhase.atPlatform);
    expect(s.time, const Duration(minutes: 3));
  });

  test('left the station', () {
    final s = ArrivalStatus.of(
        entry('HALTS', arrival: '10:20', departure: '10:25'), at(10, 28));
    expect(s.phase, ArrivalPhase.departed);
    expect(s.time, const Duration(minutes: 3));
  });

  test('train that ends here stays at the platform once arrived', () {
    final s =
        ArrivalStatus.of(entry('TERMINATES', arrival: '10:20'), at(10, 25));
    expect(s.phase, ArrivalPhase.atPlatform);
    expect(s.arrived, isTrue);
  });

  test('train that starts here waits, then leaves', () {
    final e = entry('ORIGINATES', departure: '10:20');
    expect(ArrivalStatus.of(e, at(10, 0)).phase, ArrivalPhase.startsHere);
    expect(ArrivalStatus.of(e, at(10, 25)).phase, ArrivalPhase.departed);
  });

  test('train that does not stop is passing, never at the platform', () {
    final e = entry('PASSES', arrival: '10:20', departure: '10:20');
    final coming = ArrivalStatus.of(e, at(10, 10));
    expect(coming.phase, ArrivalPhase.coming);
    expect(coming.passes, isTrue);
    expect(ArrivalStatus.of(e, at(10, 21)).phase, ArrivalPhase.departed);
  });

  test('halt that crosses midnight', () {
    final e = entry('HALTS', arrival: '23:58', departure: '00:03');
    expect(ArrivalStatus.of(e, at(23, 59)).phase, ArrivalPhase.atPlatform);
    final after = ArrivalStatus.of(e, DateTime(2026, 10, 25, 0, 5));
    expect(after.phase, ArrivalPhase.departed);
  });
}
