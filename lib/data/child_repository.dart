import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/child.dart';

/// Stores and loads child profiles.
///
/// Notifies listeners after every change so open screens (dashboard, list,
/// detail) reload themselves.
abstract class ChildRepository extends ChangeNotifier {
  /// Tells open screens to reload, after records were changed behind this repository's back (a restore).
  void notifyChanged() => notifyListeners();

  /// Children newest first. [query] matches the name, ID or notes; [limit] caps the count.
  Future<List<Child>> list({String query = '', int? limit});

  Future<Child?> getById(int id);

  Future<int> count();

  /// Registers a child under a new, unique anonymised ID.
  Future<Child> create({
    required Sex sex,
    required DateTime dateOfBirth,
    bool dobEstimated = false,
    String? name,
    String? notes,
  });

  Future<Child> update(Child child);

  Future<void> delete(int id);

  /// Deletes every child (and, through the database, all measurements).
  Future<void> deleteAll();
}

/// Generates anonymised child IDs such as `NA-7K3P2Q`.
///
/// Letters and digits that are easy to confuse (0/O, 1/I) are left out so IDs
/// can be read aloud and copied onto paper records reliably.
class ChildCodeGenerator {
  ChildCodeGenerator([Random? random]) : _random = random ?? Random.secure();

  static const prefix = 'NA-';
  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const length = 6;

  final Random _random;

  String next() =>
      prefix + List.generate(length, (_) => _alphabet[_random.nextInt(_alphabet.length)]).join();
}

/// [ChildRepository] backed by the on-device SQLite database.
class SqliteChildRepository extends ChildRepository {
  SqliteChildRepository(this._db, {ChildCodeGenerator? codes, DateTime Function()? clock})
      : _codes = codes ?? ChildCodeGenerator(),
        _clock = clock ?? DateTime.now;

  final Database _db;
  final ChildCodeGenerator _codes;
  final DateTime Function() _clock;

  static const _table = 'children';

  @override
  Future<List<Child>> list({String query = '', int? limit}) async {
    final q = query.trim();
    final rows = await _db.query(
      _table,
      where: q.isEmpty ? null : 'code LIKE ? OR notes LIKE ? OR name LIKE ?',
      whereArgs: q.isEmpty ? null : ['%${q.toUpperCase()}%', '%$q%', '%$q%'],
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(Child.fromDb).toList();
  }

  @override
  Future<Child?> getById(int id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Child.fromDb(rows.first);
  }

  @override
  Future<int> count() async =>
      Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM $_table')) ?? 0;

  @override
  Future<Child> create({
    required Sex sex,
    required DateTime dateOfBirth,
    bool dobEstimated = false,
    String? name,
    String? notes,
  }) async {
    final now = _clock();
    // A clash is astronomically unlikely (32^6 IDs), but retry rather than fail.
    for (var attempt = 0; attempt < 5; attempt++) {
      final child = Child(
        code: _codes.next(),
        sex: sex,
        dateOfBirth: dateOnly(dateOfBirth),
        dobEstimated: dobEstimated,
        name: _clean(name),
        notes: _clean(notes),
        createdAt: now,
        updatedAt: now,
      );
      try {
        final id = await _db.insert(_table, child.toDb());
        notifyListeners();
        return (await getById(id))!;
      } on DatabaseException catch (e) {
        if (!e.isUniqueConstraintError()) rethrow;
      }
    }
    throw StateError('Could not generate a unique child ID');
  }

  @override
  Future<Child> update(Child child) async {
    final updated = child.copyWith(
      dateOfBirth: dateOnly(child.dateOfBirth),
      name: () => _clean(child.name),
      notes: () => _clean(child.notes),
      updatedAt: _clock(),
    );
    await _db.update(_table, updated.toDb(), where: 'id = ?', whereArgs: [child.id]);
    notifyListeners();
    return updated;
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  @override
  Future<void> deleteAll() async {
    await _db.delete(_table);
    notifyListeners();
  }

  static String? _clean(String? text) {
    final t = text?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
