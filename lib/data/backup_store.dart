import 'package:sqflite/sqflite.dart';

import '../core/backup/backup_format.dart';
import '../core/backup/backup_merge.dart';
import '../models/child.dart';
import '../models/measurement.dart';
import 'child_repository.dart';
import 'measurement_repository.dart';

/// Reads every record for a backup and adds a backup's records back.
abstract class BackupStore {
  /// All children with all their visits.
  Future<BackupData> readAll();

  /// Adds [data] to what is stored, all or nothing. See [planMerge] for the rules.
  Future<RestoreSummary> merge(BackupData data);
}

/// [BackupStore] on the on-device SQLite database.
class SqliteBackupStore implements BackupStore {
  SqliteBackupStore(this._db, {required this.children, required this.measurements});

  final Database _db;

  /// Told to reload their screens after a restore.
  final ChildRepository children;
  final MeasurementRepository measurements;

  Future<List<ExistingChild>> _existing(DatabaseExecutor db) async {
    final childRows = await db.query('children', orderBy: 'id');
    final visitRows = await db.query('measurements', orderBy: 'measured_on, id');
    final visitsByChild = <int, List<Measurement>>{};
    for (final row in visitRows) {
      final m = Measurement.fromDb(row);
      (visitsByChild[m.childId] ??= []).add(m);
    }
    return [
      for (final row in childRows)
        (child: Child.fromDb(row), visits: visitsByChild[row['id'] as int] ?? const <Measurement>[]),
    ];
  }

  @override
  Future<BackupData> readAll() async => BackupData(
        children: [for (final e in await _existing(_db)) BackupChild(child: e.child, visits: e.visits)],
      );

  @override
  Future<RestoreSummary> merge(BackupData data) async {
    final summary = await _db.transaction((txn) async {
      final plan = planMerge(existing: await _existing(txn), incoming: data);
      for (final change in plan.changes) {
        final int childId;
        if (change.existingId == null) {
          childId = await txn.insert('children', change.child.toDb());
        } else {
          childId = change.existingId!;
          if (change.updateProfile) {
            await txn.update('children', change.child.toDb(), where: 'id = ?', whereArgs: [childId]);
          }
        }
        for (final v in change.visits) {
          final row = Measurement(
            childId: childId,
            measuredOn: v.visit.measuredOn,
            heightCm: v.visit.heightCm,
            heightMethod: v.visit.heightMethod,
            weightKg: v.visit.weightKg,
            muacCm: v.visit.muacCm,
            oedema: v.visit.oedema,
            notes: v.visit.notes,
            createdAt: v.visit.createdAt,
            updatedAt: v.visit.updatedAt,
          ).toDb();
          if (v.existingVisitId == null) {
            await txn.insert('measurements', row);
          } else {
            await txn.update('measurements', row, where: 'id = ?', whereArgs: [v.existingVisitId]);
          }
        }
      }
      return plan.summary;
    });
    if (summary.changedAnything) {
      children.notifyChanged();
      measurements.notifyChanged();
    }
    return summary;
  }
}
