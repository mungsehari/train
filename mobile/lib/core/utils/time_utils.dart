String whenLabel(int minutes, {String now = 'Now'}) {
  if (minutes < 0) return '${-minutes} min ago';
  if (minutes == 0) return now;
  if (minutes < 60) return 'in $minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? 'in ${h}h' : 'in ${h}h ${m}m';
}

/// "05m 12s", or "1h 05m 12s" when an hour or more is left.
String formatCountdown(Duration d) {
  final h = d.inHours;
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '${h}h ${m}m ${s}s' : '${m}m ${s}s';
}

String durationLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return '${h}h ${m.toString().padLeft(2, '0')}m';
}

const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Next moment the clock shows "HH:mm", counting from [from].
/// If that time already passed by more than [graceMinutes], it means tomorrow.
DateTime nextOccurrence(String hhmm, DateTime from, {int graceMinutes = 12}) {
  final parts = hhmm.split(':');
  var t = DateTime(from.year, from.month, from.day, int.parse(parts[0]),
      int.parse(parts[1]));
  if (t.isBefore(from.subtract(Duration(minutes: graceMinutes)))) {
    t = t.add(const Duration(days: 1));
  }
  return t;
}
