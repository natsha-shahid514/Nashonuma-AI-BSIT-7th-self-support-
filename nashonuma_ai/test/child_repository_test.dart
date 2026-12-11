import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/data/app_database.dart';
import 'package:nashonuma_ai/data/child_repository.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Always returns the same codes in order, to force a clash.
class _FixedCodes extends ChildCodeGenerator {
  _FixedCodes(this.codes);
  final List<String> codes;
  var _i = 0;
  @override
  String next() => codes[_i++];
}

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqliteChildRepository repo;
  var clock = DateTime(2026, 12, 11, 10);

  setUp(() async {
    db = await AppDatabase.openWith(databaseFactoryFfi, inMemoryDatabasePath);
    clock = DateTime(2026, 12, 11, 10);
    repo = SqliteChildRepository(db, clock: () => clock = clock.add(const Duration(minutes: 1)));
  });

  tearDown(() => db.close());

  test('codes look like NA-XXXXXX without confusable characters', () {
    final gen = ChildCodeGenerator(Random(1));
    for (var i = 0; i < 200; i++) {
      expect(gen.next(), matches(RegExp(r'^NA-[A-HJ-NP-Z2-9]{6}$')));
    }
  });

  test('create stores a child with a date-only birth date and trimmed notes', () async {
    final c = await repo.create(
      sex: Sex.female,
      dateOfBirth: DateTime(2022, 5, 3, 14, 30),
      dobEstimated: true,
      notes: '  Class 2  ',
    );
    expect(c.id, isNotNull);
    expect(c.dateOfBirth, DateTime(2022, 5, 3));
    expect(c.notes, 'Class 2');
    expect(c.dobEstimated, isTrue);
    expect(await repo.getById(c.id!), isNotNull);
    expect(await repo.count(), 1);
  });

  test('blank notes are stored as null', () async {
    final c = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020), notes: '   ');
    expect(c.notes, isNull);
  });

  test('list is newest first, filters by code or notes, and respects limit', () async {
    final a = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020), notes: 'Mohalla Ali');
    final b = await repo.create(sex: Sex.female, dateOfBirth: DateTime(2021));
    final c = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2022));

    expect((await repo.list()).map((x) => x.id), [c.id, b.id, a.id]);
    expect((await repo.list(limit: 2)).map((x) => x.id), [c.id, b.id]);
    expect((await repo.list(query: 'mohalla')).single.id, a.id);
    final codeFragment = b.code.substring(3, 7).toLowerCase();
    expect((await repo.list(query: codeFragment)).map((x) => x.id), contains(b.id));
  });

  test('update changes details but keeps code and created date', () async {
    final c = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020, 1, 1));
    final updated = await repo.update(c.copyWith(sex: Sex.female, dateOfBirth: DateTime(2019, 6, 6), notes: () => 'x'));
    final stored = (await repo.getById(c.id!))!;
    expect(stored.code, c.code);
    expect(stored.sex, Sex.female);
    expect(stored.dateOfBirth, DateTime(2019, 6, 6));
    expect(stored.notes, 'x');
    expect(stored.createdAt, c.createdAt);
    expect(updated.updatedAt.isAfter(c.updatedAt), isTrue);
  });

  test('delete removes the child', () async {
    final c = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020));
    await repo.delete(c.id!);
    expect(await repo.getById(c.id!), isNull);
    expect(await repo.count(), 0);
  });

  test('retries when a generated code is already taken', () async {
    final clashing = SqliteChildRepository(db, codes: _FixedCodes(['NA-AAAAAA', 'NA-AAAAAA', 'NA-BBBBBB']));
    await clashing.create(sex: Sex.male, dateOfBirth: DateTime(2020));
    final second = await clashing.create(sex: Sex.male, dateOfBirth: DateTime(2020));
    expect(second.code, 'NA-BBBBBB');
  });

  test('listeners are notified after each change', () async {
    var calls = 0;
    repo.addListener(() => calls++);
    final c = await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020));
    await repo.update(c);
    await repo.delete(c.id!);
    expect(calls, 3);
  });

  test('the database rejects an unknown sex value', () async {
    expect(
      () => db.insert('children', {
        'code': 'NA-ZZZZZZ', 'sex': 'other', 'date_of_birth': '2020-01-01',
        'created_at': '2026-01-01', 'updated_at': '2026-01-01',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
}
