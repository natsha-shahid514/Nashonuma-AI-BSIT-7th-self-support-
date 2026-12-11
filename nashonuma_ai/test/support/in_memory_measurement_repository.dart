import 'package:nashonuma_ai/data/measurement_repository.dart';
import 'package:nashonuma_ai/models/measurement.dart';

/// [MeasurementRepository] kept in a list, for fast widget tests without SQLite.
class InMemoryMeasurementRepository extends MeasurementRepository {
  final items = <Measurement>[];
  var _nextId = 1;

  @override
  Future<List<Measurement>> forChild(int childId) async {
    final list = items.where((m) => m.childId == childId).toList()
      ..sort((a, b) {
        final byDate = b.measuredOn.compareTo(a.measuredOn);
        return byDate != 0 ? byDate : b.id!.compareTo(a.id!);
      });
    return list;
  }

  @override
  Future<int> count() async => items.length;

  @override
  Future<Measurement> create(Measurement m) async {
    final saved = m.copyWith(id: _nextId++);
    items.add(saved);
    notifyListeners();
    return saved;
  }

  @override
  Future<Measurement> update(Measurement m) async {
    items[items.indexWhere((x) => x.id == m.id)] = m;
    notifyListeners();
    return m;
  }

  @override
  Future<void> delete(int id) async {
    items.removeWhere((m) => m.id == id);
    notifyListeners();
  }
}
