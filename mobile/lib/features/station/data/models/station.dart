class Station {
  const Station({
    required this.code,
    required this.name,
    this.state,
    this.distanceKm,
  });

  final String code;
  final String name;
  final String? state;

  /// Only set for results from the nearby search.
  final double? distanceKm;

  factory Station.fromJson(Map<String, dynamic> json) => Station(
        code: json['code'] as String,
        name: json['name'] as String,
        state: json['state'] as String?,
        distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {'code': code, 'name': name, 'state': state};
}
