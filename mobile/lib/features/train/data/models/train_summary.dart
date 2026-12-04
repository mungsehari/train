class TrainSummary {
  const TrainSummary({
    required this.number,
    required this.name,
    required this.type,
    required this.origin,
    required this.destination,
  });

  final String number;
  final String name;
  final String type;
  final String origin;
  final String destination;

  factory TrainSummary.fromJson(Map<String, dynamic> json) => TrainSummary(
        number: json['number'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        origin: json['origin'] as String,
        destination: json['destination'] as String,
      );
}
