class RouteStop {
  const RouteStop({
    required this.stationCode,
    required this.stationName,
    required this.arrival,
    required this.departure,
    required this.platform,
    required this.dayOffset,
    this.isHalt,
  });

  final String stationCode;
  final String stationName;
  final String? arrival;
  final String? departure;
  final String? platform;

  /// Days after the train left its first station.
  final int dayOffset;

  /// Null when the timetable does not say. Then equal arrival and departure times mean it passes.
  final bool? isHalt;

  /// The train goes through without stopping.
  bool get isPass =>
      isHalt == false ||
      (isHalt == null && arrival != null && arrival == departure);

  factory RouteStop.fromJson(Map<String, dynamic> json) => RouteStop(
        stationCode: json['stationCode'] as String,
        stationName: json['stationName'] as String,
        arrival: json['arrival'] as String?,
        departure: json['departure'] as String?,
        platform: json['platform'] as String?,
        dayOffset: json['dayOffset'] as int,
        isHalt: json['halt'] as bool?,
      );
}

class TrainDetail {
  const TrainDetail({
    required this.number,
    required this.name,
    required this.type,
    required this.runDays,
    required this.route,
    this.coachPosition,
    this.source,
  });

  final String number;
  final String name;
  final String type;

  /// Seven flags, Monday first. Null when the timetable does not say.
  final List<bool>? runDays;
  final List<RouteStop> route;

  /// Coach order from the engine, like "ENG-B1-B2-A1". Null when unknown.
  final String? coachPosition;

  /// RAILRADAR (current) or TIMETABLE_2016 (old data).
  final String? source;

  bool get isLiveSource => source == 'RAILRADAR';

  bool get runsDaily => runDays?.every((d) => d) ?? false;

  factory TrainDetail.fromJson(Map<String, dynamic> json) => TrainDetail(
        number: json['number'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        runDays: (json['runDays'] as List?)?.map((e) => e as bool).toList(),
        route: (json['route'] as List)
            .map((e) => RouteStop.fromJson(e as Map<String, dynamic>))
            .toList(),
        coachPosition: json['coachPosition'] as String?,
        source: json['source'] as String?,
      );
}
