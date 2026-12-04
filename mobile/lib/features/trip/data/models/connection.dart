class TripLeg {
  const TripLeg({
    required this.trainNumber,
    required this.trainName,
    required this.trainType,
    required this.fromStation,
    required this.toStation,
    required this.departure,
    required this.arrival,
  });

  final String trainNumber;
  final String trainName;
  final String trainType;
  final String fromStation;
  final String toStation;
  final String departure;
  final String arrival;

  factory TripLeg.fromJson(Map<String, dynamic> json) => TripLeg(
        trainNumber: json['trainNumber'] as String,
        trainName: json['trainName'] as String,
        trainType: json['trainType'] as String,
        fromStation: json['fromStation'] as String,
        toStation: json['toStation'] as String,
        departure: json['departure'] as String,
        arrival: json['arrival'] as String,
      );
}

/// A journey with one change of train.
class Connection {
  const Connection({
    required this.first,
    required this.second,
    required this.changeStation,
    required this.layoverMinutes,
    required this.totalMinutes,
    required this.arrivalDayDiff,
  });

  final TripLeg first;
  final TripLeg second;
  final String changeStation;
  final int layoverMinutes;
  final int totalMinutes;
  final int arrivalDayDiff;

  factory Connection.fromJson(Map<String, dynamic> json) => Connection(
        first: TripLeg.fromJson(json['first'] as Map<String, dynamic>),
        second: TripLeg.fromJson(json['second'] as Map<String, dynamic>),
        changeStation: json['changeStation'] as String,
        layoverMinutes: json['layoverMinutes'] as int,
        totalMinutes: json['totalMinutes'] as int,
        arrivalDayDiff: json['arrivalDayDiff'] as int,
      );
}
