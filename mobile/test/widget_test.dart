import 'package:flutter_test/flutter_test.dart';
import 'package:train_app/core/utils/time_utils.dart';

void main() {
  test('whenLabel formats minutes', () {
    expect(whenLabel(0), 'Now');
    expect(whenLabel(18), 'in 18 min');
    expect(whenLabel(90), 'in 1h 30m');
    expect(whenLabel(-5), '5 min ago');
  });

  test('durationLabel pads minutes', () {
    expect(durationLabel(185), '3h 05m');
  });

  test('isoDate pads month and day', () {
    expect(isoDate(DateTime(2026, 3, 4)), '2026-03-04');
  });

  test('nextOccurrence rolls to tomorrow when time is long past', () {
    final now = DateTime(2026, 10, 24, 22, 0);
    expect(nextOccurrence('21:55', now), DateTime(2026, 10, 24, 21, 55));
    expect(nextOccurrence('00:15', now), DateTime(2026, 10, 25, 0, 15));
    expect(nextOccurrence('09:00', now), DateTime(2026, 10, 25, 9, 0));
  });
}
