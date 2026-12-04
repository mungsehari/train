import '../../../station/data/models/station.dart';

class BoardEntry {
  const BoardEntry({
    required this.trainNumber,
    required this.trainName,
    required this.trainType,
    required this.origin,
    required this.destination,
    required this.arrival,
    required this.departure,
    required this.platform,
    required this.kind,
    required this.minutesFromNow,
  });

  final String trainNumber;
  final String trainName;
  final String trainType;
  final String origin;
  final String destination;
  final String? arrival;
  final String? departure;

  /// Null when the timetable does not say.
  final String? platform;

  /// ORIGINATES, TERMINATES, HALTS or PASSES (goes through without stopping).
  final String kind;
  final int minutesFromNow;

  bool get passes => kind == 'PASSES';

  factory BoardEntry.fromJson(Map<String, dynamic> json) => BoardEntry(
        trainNumber: json['trainNumber'] as String,
        trainName: json['trainName'] as String,
        trainType: json['trainType'] as String,
        origin: json['origin'] as String,
        destination: json['destination'] as String,
        arrival: json['arrival'] as String?,
        departure: json['departure'] as String?,
        platform: json['platform'] as String?,
        kind: json['kind'] as String,
        minutesFromNow: json['minutesFromNow'] as int,
      );
}

class StationBoard {
  const StationBoard({
    required this.station,
    required this.date,
    required this.asOf,
    required this.trains,
  });

  final Station station;
  final String date;
  final String asOf;
  final List<BoardEntry> trains;

  factory StationBoard.fromJson(Map<String, dynamic> json) => StationBoard(
        station: Station.fromJson(json['station'] as Map<String, dynamic>),
        date: json['date'] as String,
        asOf: json['asOf'] as String,
        trains: (json['trains'] as List)
            .map((e) => BoardEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
