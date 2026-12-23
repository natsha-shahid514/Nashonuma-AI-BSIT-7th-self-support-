import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/child.dart';
import '../models/measurement.dart';

/// Stores and loads measurement visits. Notifies listeners after every change.
abstract class MeasurementRepository extends ChangeNotifier {
  /// Tells open screens to reload, after records were changed behind this repository's back (a restore).
  void notifyChanged() => notifyListeners();

  /// A child's measurements, most recent visit first.
  Future<List<Measurement>> forChild(int childId);

  Future<int> count();

  /// Saves a new measurement; the id on [m] is ignored.
  Future<Measurement> create(Measurement m);

  Future<Measurement> update(Measurement m);

  Future<void> delete(int id);
}

/// The most recent measurement in [history] taken before [date], skipping [excludeId].
///
/// Used to compare a new or edited visit with the one before it.
Measurement? previousMeasurement(List<Measurement> history, DateTime date, {int? excludeId}) {
  Measurement? best;
  for (final m in history) {
    if (m.id == excludeId || !m.measuredOn.isBefore(dateOnly(date))) continue;
    if (best == null || m.measuredOn.isAfter(best.measuredOn)) best = m;
  }
  return best;
}

/// [MeasurementRepository] backed by the on-device SQLite database.
class SqliteMeasurementRepository extends MeasurementRepository {
  SqliteMeasurementRepository(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  static const _table = 'measurements';

  @override
  Future<List<Measurement>> forChild(int childId) async {
    final rows = await _db.query(
      _table,
      where: 'child_id = ?',
      whereArgs: [childId],
      orderBy: 'measured_on DESC, id DESC',
    );
    return rows.map(Measurement.fromDb).toList();
  }

  @override
  Future<int> count() async =>
      Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM $_table')) ?? 0;

  @override
  Future<Measurement> create(Measurement m) async {
    final now = _clock();
    final row = Measurement(
      childId: m.childId,
      measuredOn: dateOnly(m.measuredOn),
      heightCm: m.heightCm,
      heightMethod: m.heightMethod,
      weightKg: m.weightKg,
      muacCm: m.muacCm,
      oedema: m.oedema,
      notes: m.notes,
      createdAt: now,
      updatedAt: now,
    );
    final id = await _db.insert(_table, row.toDb());
    notifyListeners();
    return row.copyWith(id: id);
  }

  @override
  Future<Measurement> update(Measurement m) async {
    final updated = m.copyWith(updatedAt: _clock());
    await _db.update(_table, updated.toDb(), where: 'id = ?', whereArgs: [m.id]);
    notifyListeners();
    return updated;
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }
}
