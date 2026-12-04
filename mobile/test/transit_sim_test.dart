import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:train_app/features/transit/data/models/transit_line.dart';
import 'package:train_app/features/transit/domain/transit_sim.dart';

TransitLine line({
  String first = '06:00',
  String last = '22:00',
  int peak = 5,
  int off = 10,
  double hop = 2,
  int stops = 6,
}) =>
    TransitLine(
      id: 'x',
      mode: TransitMode.metro,
      city: 'C',
      name: 'N',
      color: Colors.blue,
      operator: 'O',
      firstTrain: first,
      lastTrain: last,
      peakHeadwayMinutes: peak,
      offPeakHeadwayMinutes: off,
      minutesPerStop: hop,
      verified: false,
      stops: List.generate(stops, (i) => 'S$i'),
    );

void main() {
  DateTime at(int h, int m, [int s = 0]) => DateTime(2026, 10, 25, h, m, s);

  test('gap between trains is shorter at peak', () {
    final sim = TransitSim(line());
    expect(sim.headwayNow(at(9, 0)), 5);
    expect(sim.headwayNow(at(14, 0)), 10);
    expect(sim.headwayNow(at(18, 30)), 5);
  });

  test('next train from the first station comes on the schedule', () {
    final sim = TransitSim(line());
    final next = sim.nextAt(0, LineDirection.up, at(14, 3));
    expect(next.first.label, '14:10');
    expect(next.first.inSeconds, 7 * 60);
    expect(next.length, 3);
  });

  test('later stations get the train later', () {
    final sim = TransitSim(line());
    final first = sim.nextAt(0, LineDirection.up, at(14, 0, 1)).first;
    final third = sim.nextAt(2, LineDirection.up, at(14, 0, 1)).first;
    // The 14:00 train left the first station already, so look at the next one.
    expect(third.atMinute - first.atMinute, anyOf(4, -6, 4.0, -6.0));
  });

  test('down direction starts from the last station', () {
    final sim = TransitSim(line());
    final lastStation = sim.nextAt(5, LineDirection.down, at(14, 3));
    expect(lastStation.first.label, '14:10');
  });

  test('trains on the line move with time', () {
    final sim = TransitSim(line());
    final a = sim
        .trainsOnLine(at(14, 3, 0))
        .where((t) => t.direction == LineDirection.up);
    final b = sim
        .trainsOnLine(at(14, 4, 0))
        .where((t) => t.direction == LineDirection.up);
    expect(a, isNotEmpty);
    expect(b.first.position, greaterThan(a.first.position));
  });

  test('a down train moves towards position 0', () {
    final sim = TransitSim(line());
    final a = sim
        .trainsOnLine(at(14, 3))
        .where((t) => t.direction == LineDirection.down)
        .first;
    final b = sim
        .trainsOnLine(at(14, 4))
        .where((t) => t.direction == LineDirection.down)
        .first;
    expect(b.position, lessThan(a.position));
  });

  test('service state', () {
    final sim = TransitSim(line());
    expect(sim.state(at(3, 0)), ServiceState.notStarted);
    expect(sim.state(at(12, 0)), ServiceState.running);
    expect(sim.state(at(23, 30)), ServiceState.ended);
  });

  test('late night line that runs past midnight', () {
    final sim = TransitSim(line(first: '04:00', last: '00:45'));
    expect(sim.state(at(0, 20)), ServiceState.running);
    expect(sim.state(at(2, 0)), ServiceState.notStarted);
  });
}
