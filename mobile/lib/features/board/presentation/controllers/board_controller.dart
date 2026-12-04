import 'package:flutter/foundation.dart';

import '../../../../core/utils/time_utils.dart';
import '../../../station/data/models/station.dart';
import '../../data/models/board.dart';
import '../../data/repositories/board_repository.dart';

class BoardController extends ChangeNotifier {
  BoardController(this._repo, this.station) {
    load();
  }

  static const dayCount = 7;
  static const hourOptions = [1, 3, 6, 12];

  final BoardRepository _repo;
  final Station station;

  bool _disposed = false;

  final DateTime today = dateOnly(DateTime.now());
  late DateTime date = today;
  int hours = 3;
  String? typeFilter;

  StationBoard? board;
  String? error;
  bool loading = true;

  bool get isToday => date == today;

  List<DateTime> get days =>
      List.generate(dayCount, (i) => today.add(Duration(days: i)));

  List<String> get types {
    final set = <String>{...?board?.trains.map((t) => t.trainType)};
    return set.toList()..sort();
  }

  List<BoardEntry> get visible {
    final all = board?.trains ?? const <BoardEntry>[];
    return typeFilter == null
        ? all
        : all.where((t) => t.trainType == typeFilter).toList();
  }

  /// The first train still to come today, if any.
  BoardEntry? get nextTrain {
    if (!isToday) return null;
    final upcoming = (board?.trains ?? const <BoardEntry>[])
        .where((t) => t.minutesFromNow >= 0 && !t.passes);
    return upcoming.isEmpty ? null : upcoming.first;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      board = await _repo.board(station.code, date: date, hours: hours);
    } catch (e) {
      error = '$e';
    }
    loading = false;
    _notify();
  }

  void selectDate(DateTime d) {
    date = d;
    load();
  }

  void setHours(int h) {
    hours = h;
    load();
  }

  void setType(String? type) {
    typeFilter = type;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
