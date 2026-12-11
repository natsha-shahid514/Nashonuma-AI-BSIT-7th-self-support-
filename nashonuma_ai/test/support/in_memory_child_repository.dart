import 'package:nashonuma_ai/data/child_repository.dart';
import 'package:nashonuma_ai/models/child.dart';

/// [ChildRepository] kept in a list, for fast widget tests without SQLite.
class InMemoryChildRepository extends ChildRepository {
  InMemoryChildRepository({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final _children = <Child>[];
  var _nextId = 1;

  @override
  Future<List<Child>> list({String query = '', int? limit}) async {
    final q = query.trim().toUpperCase();
    final matches = _children.reversed
        .where((c) => q.isEmpty || c.code.contains(q) || (c.notes?.toUpperCase().contains(q) ?? false))
        .toList();
    return limit == null ? matches : matches.take(limit).toList();
  }

  @override
  Future<Child?> getById(int id) async {
    for (final c in _children) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<int> count() async => _children.length;

  @override
  Future<Child> create({
    required Sex sex,
    required DateTime dateOfBirth,
    bool dobEstimated = false,
    String? notes,
  }) async {
    final id = _nextId++;
    final now = _clock();
    final child = Child(
      id: id,
      code: 'NA-TEST${id.toString().padLeft(2, '0')}',
      sex: sex,
      dateOfBirth: dateOnly(dateOfBirth),
      dobEstimated: dobEstimated,
      notes: (notes?.trim().isEmpty ?? true) ? null : notes!.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _children.add(child);
    notifyListeners();
    return child;
  }

  @override
  Future<Child> update(Child child) async {
    final i = _children.indexWhere((c) => c.id == child.id);
    final cleaned = child.notes?.trim();
    _children[i] = child.copyWith(notes: () => (cleaned?.isEmpty ?? true) ? null : cleaned, updatedAt: _clock());
    notifyListeners();
    return _children[i];
  }

  @override
  Future<void> delete(int id) async {
    _children.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  @override
  Future<void> deleteAll() async {
    _children.clear();
    notifyListeners();
  }
}
