import '../../../station/data/models/station.dart';

class SavedTrip {
  const SavedTrip({required this.from, required this.to});

  final Station from;
  final Station to;

  bool matches(Station f, Station t) =>
      from.code == f.code && to.code == t.code;

  SavedTrip get reversed => SavedTrip(from: to, to: from);

  factory SavedTrip.fromJson(Map<String, dynamic> json) => SavedTrip(
        from: Station.fromJson(json['from'] as Map<String, dynamic>),
        to: Station.fromJson(json['to'] as Map<String, dynamic>),
      );

  Map<String, dynamic> toJson() => {'from': from.toJson(), 'to': to.toJson()};
}
