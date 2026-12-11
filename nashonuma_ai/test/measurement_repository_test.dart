import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/data/app_database.dart';
import 'package:nashonuma_ai/data/child_repository.dart';
import 'package:nashonuma_ai/data/measurement_repository.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqliteChildRepository children;
  late SqliteMeasurementRepository measurements;
  late Child child;

  Measurement m(DateTime on, {double? h, double? w, double? muac}) => Measurement(
        childId: child.id!,
        measuredOn: on,
        heightCm: h,
        heightMethod: h == null ? null : HeightMethod.height,
        weightKg: w,
        muacCm: muac,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  setUp(() async {
    db = await AppDatabase.openWith(databaseFactoryFfi, inMemoryDatabasePath);
    children = SqliteChildRepository(db);
    measurements = SqliteMeasurementRepository(db);
    child = await children.create(sex: Sex.female, dateOfBirth: DateTime(2022, 1, 1));
  });

  tearDown(() => db.close());

  test('create and list newest visit first', () async {
    await measurements.create(m(DateTime(2026, 1, 5), w: 12));
    await measurements.create(m(DateTime(2026, 6, 5, 15, 30), h: 95.4, w: 13.25, muac: 14.2));
    final list = await measurements.forChild(child.id!);
    expect(list.map((x) => x.measuredOn), [DateTime(2026, 6, 5), DateTime(2026, 1, 5)]);
    final latest = list.first;
    expect((latest.heightCm, latest.heightMethod, latest.weightKg, latest.muacCm),
        (95.4, HeightMethod.height, 13.25, 14.2));
    expect(await measurements.count(), 2);
  });

  test('update and delete', () async {
    final saved = await measurements.create(m(DateTime(2026, 1, 5), w: 12));
    await measurements.update(Measurement(
      id: saved.id, childId: child.id!, measuredOn: DateTime(2026, 1, 6), weightKg: 12.5, oedema: true,
      notes: 'rechecked', createdAt: saved.createdAt, updatedAt: saved.updatedAt,
    ));
    final stored = (await measurements.forChild(child.id!)).single;
    expect((stored.measuredOn, stored.weightKg, stored.oedema, stored.notes),
        (DateTime(2026, 1, 6), 12.5, true, 'rechecked'));
    await measurements.delete(saved.id!);
    expect(await measurements.count(), 0);
  });

  test('deleting a child deletes their measurements', () async {
    await measurements.create(m(DateTime(2026, 1, 5), w: 12));
    final other = await children.create(sex: Sex.male, dateOfBirth: DateTime(2021, 1, 1));
    await measurements.create(Measurement(
      childId: other.id!, measuredOn: DateTime(2026, 1, 5), weightKg: 15,
      createdAt: DateTime(2026), updatedAt: DateTime(2026),
    ));
    await children.delete(child.id!);
    expect(await measurements.forChild(child.id!), isEmpty);
    expect(await measurements.count(), 1);
  });

  test('database rejects empty visits, height without method and impossible values', () async {
    Future<int> insert(Map<String, Object?> values) => db.insert('measurements', {
          'child_id': child.id, 'measured_on': '2026-01-01',
          'created_at': '2026-01-01', 'updated_at': '2026-01-01', ...values,
        });
    expect(() => insert({}), throwsA(isA<DatabaseException>()));
    expect(() => insert({'height_cm': 90}), throwsA(isA<DatabaseException>()));
    expect(() => insert({'weight_kg': 500}), throwsA(isA<DatabaseException>()));
    expect(() => insert({'weight_kg': 10, 'child_id': 9999}), throwsA(isA<DatabaseException>()));
  });

  test('listeners are notified on create, update and delete', () async {
    var calls = 0;
    measurements.addListener(() => calls++);
    final saved = await measurements.create(m(DateTime(2026, 1, 5), w: 12));
    await measurements.update(saved);
    await measurements.delete(saved.id!);
    expect(calls, 3);
  });

  test('upgrading a version 1 database keeps children and adds measurements', () async {
    final dir = await Directory.systemTemp.createTemp('nashonuma_migration');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v1.db');

    // Build the exact Phase 3 (version 1) schema with one child.
    final v1 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute('''
            CREATE TABLE children (
              id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT NOT NULL UNIQUE,
              sex TEXT NOT NULL CHECK (sex IN ('male', 'female')), date_of_birth TEXT NOT NULL,
              dob_estimated INTEGER NOT NULL DEFAULT 0, notes TEXT,
              created_at TEXT NOT NULL, updated_at TEXT NOT NULL)'''),
        ));
    await v1.insert('children', {
      'code': 'NA-OLD001', 'sex': 'male', 'date_of_birth': '2021-03-04',
      'created_at': '2026-12-01T00:00:00Z', 'updated_at': '2026-12-01T00:00:00Z',
    });
    await v1.close();

    final upgraded = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(upgraded.close);
    expect(await upgraded.getVersion(), AppDatabase.version);
    final kept = (await SqliteChildRepository(upgraded).list()).single;
    expect(kept.code, 'NA-OLD001');
    final repo = SqliteMeasurementRepository(upgraded);
    await repo.create(Measurement(
      childId: kept.id!, measuredOn: DateTime(2026, 12, 10), weightKg: 16,
      createdAt: DateTime(2026), updatedAt: DateTime(2026),
    ));
    expect(await repo.count(), 1);
  });
}
