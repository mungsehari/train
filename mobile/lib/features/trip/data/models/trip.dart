class Trip {
  const Trip({
    required this.trainNumber,
    required this.trainName,
    required this.trainType,
    required this.fromStation,
    required this.toStation,
    required this.departure,
    required this.arrival,
    required this.platform,
    required this.durationMinutes,
    required this.arrivalDayDiff,
  });

  final String trainNumber;
  final String trainName;
  final String trainType;
  final String fromStation;
  final String toStation;
  final String departure;
  final String arrival;
  final String? platform;
  final int durationMinutes;

  /// 0 if it arrives the same day, 1 for the next day.
  final int arrivalDayDiff;

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        trainNumber: json['trainNumber'] as String,
        trainName: json['trainName'] as String,
        trainType: json['trainType'] as String,
        fromStation: json['fromStation'] as String,
        toStation: json['toStation'] as String,
        departure: json['departure'] as String,
        arrival: json['arrival'] as String,
        platform: json['platform'] as String?,
        durationMinutes: json['durationMinutes'] as int,
        arrivalDayDiff: json['arrivalDayDiff'] as int,
      );
}
