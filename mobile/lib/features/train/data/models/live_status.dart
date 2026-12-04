/// Live running status of a train, from the backend. Not available when live data is off or used up.
class LiveStatus {
  const LiveStatus({
    required this.available,
    this.status,
    this.delayMinutes,
    this.currentStation,
    this.currentState,
    this.nextHalt,
    this.segmentProgress,
    this.speedKmh,
    this.trackingMode,
    this.lastUpdated,
    this.callsLeft,
  });

  final bool available;

  /// Like "not-started" or "running", as the source says.
  final String? status;

  /// Minutes late. Negative means early. Null if unknown.
  final int? delayMinutes;
  final String? currentStation;

  /// Like "at-station", as the source says.
  final String? currentState;
  final String? nextHalt;

  /// 0 to 1 between the current station and the next halt.
  final double? segmentProgress;
  final int? speedKmh;
  final String? trackingMode;
  final DateTime? lastUpdated;
  final int? callsLeft;

  bool get notStarted => status == 'not-started';
  bool get completed => status == 'completed' || status == 'arrived';
  bool get atStation => currentState?.contains('at') ?? false;

  factory LiveStatus.fromJson(Map<String, dynamic> json) => LiveStatus(
        available: json['available'] as bool? ?? false,
        status: json['status'] as String?,
        delayMinutes: (json['delayMinutes'] as num?)?.toInt(),
        currentStation: json['currentStation'] as String?,
        currentState: json['currentState'] as String?,
        nextHalt: json['nextHalt'] as String?,
        segmentProgress: (json['segmentProgress'] as num?)?.toDouble(),
        speedKmh: (json['speedKmh'] as num?)?.toInt(),
        trackingMode: json['trackingMode'] as String?,
        lastUpdated: json['lastUpdated'] == null
            ? null
            : DateTime.tryParse(json['lastUpdated'] as String)?.toLocal(),
        callsLeft: (json['callsLeftThisMonth'] as num?)?.toInt(),
      );
}
