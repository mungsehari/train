class JourneyLog {
  const JourneyLog({
    required this.trainNumber,
    required this.trainName,
    required this.from,
    required this.to,
    required this.date,
  });

  final String trainNumber;
  final String trainName;
  final String from;
  final String to;

  /// yyyy-MM-dd
  final String date;

  DateTime get day => DateTime.parse(date);

  factory JourneyLog.fromJson(Map<String, dynamic> json) => JourneyLog(
        trainNumber: json['trainNumber'] as String,
        trainName: json['trainName'] as String,
        from: json['from'] as String,
        to: json['to'] as String,
        date: json['date'] as String,
      );

  Map<String, dynamic> toJson() => {
        'trainNumber': trainNumber,
        'trainName': trainName,
        'from': from,
        'to': to,
        'date': date,
      };
}
