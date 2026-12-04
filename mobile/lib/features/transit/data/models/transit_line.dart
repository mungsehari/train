import 'package:flutter/material.dart';

enum TransitMode { local, metro }

class TransitLine {
  const TransitLine({
    required this.id,
    required this.mode,
    required this.city,
    required this.name,
    required this.color,
    required this.operator,
    required this.firstTrain,
    required this.lastTrain,
    required this.peakHeadwayMinutes,
    required this.offPeakHeadwayMinutes,
    required this.minutesPerStop,
    required this.verified,
    required this.stops,
  });

  final String id;
  final TransitMode mode;
  final String city;
  final String name;
  final Color color;
  final String operator;

  /// "HH:mm" at the first station. A last train before the first means after midnight.
  final String firstTrain;
  final String lastTrain;
  final int peakHeadwayMinutes;
  final int offPeakHeadwayMinutes;
  final double minutesPerStop;
  final bool verified;
  final List<String> stops;

  String get firstStop => stops.first;
  String get lastStop => stops.last;

  /// Black or white, whichever is easier to read on [color].
  Color get onColor =>
      color.computeLuminance() > 0.5 ? const Color(0xFF1B1E2B) : Colors.white;

  factory TransitLine.fromJson(Map<String, dynamic> json) => TransitLine(
        id: json['id'] as String,
        mode: (json['mode'] as String).toUpperCase() == 'METRO'
            ? TransitMode.metro
            : TransitMode.local,
        city: json['city'] as String,
        name: json['name'] as String,
        color: _parseColor(json['color'] as String),
        operator: json['operator'] as String,
        firstTrain: json['firstTrain'] as String,
        lastTrain: json['lastTrain'] as String,
        peakHeadwayMinutes: (json['peakHeadwayMinutes'] as num).toInt(),
        offPeakHeadwayMinutes: (json['offPeakHeadwayMinutes'] as num).toInt(),
        minutesPerStop: (json['minutesPerStop'] as num).toDouble(),
        verified: json['verified'] as bool? ?? false,
        stops: (json['stops'] as List).map((e) => e as String).toList(),
      );

  static Color _parseColor(String hex) {
    final h = hex.replaceFirst('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }
}

class TransitData {
  const TransitData({required this.note, required this.lines});

  final String note;
  final List<TransitLine> lines;

  Set<String> get cities => lines.map((l) => l.city).toSet();

  factory TransitData.fromJson(Map<String, dynamic> json) => TransitData(
        note: json['note'] as String? ?? '',
        lines: (json['lines'] as List)
            .map((e) => TransitLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
