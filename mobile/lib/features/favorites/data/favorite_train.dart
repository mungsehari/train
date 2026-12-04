class FavoriteTrain {
  const FavoriteTrain({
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

  factory FavoriteTrain.fromJson(Map<String, dynamic> json) => FavoriteTrain(
        number: json['number'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        origin: json['origin'] as String,
        destination: json['destination'] as String,
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'name': name,
        'type': type,
        'origin': origin,
        'destination': destination,
      };
}
