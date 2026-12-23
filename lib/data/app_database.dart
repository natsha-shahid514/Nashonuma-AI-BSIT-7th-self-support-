import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the app's single on-device SQLite database and keeps its schema up to date.
///
/// Every schema change bumps [version] and adds a step to [_migrate], so
/// existing installs are upgraded without losing data.
abstract final class AppDatabase {
  static const fileName = 'nashonuma.db';
  static const version = 3;

  /// Opens (creating if needed) the database in the app's private storage.
  static Future<Database> open() async =>
      openWith(databaseFactory, p.join(await getDatabasesPath(), fileName));

  /// Opens with an explicit factory and path. Tests pass an in-memory path.
  static Future<Database> openWith(DatabaseFactory factory, String path) => factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, newVersion) => _migrate(db, 0, newVersion),
          onUpgrade: _migrate,
        ),
      );

  static Future<void> _migrate(Database db, int from, int to) async {
    if (from < 1) {
      await db.execute('''
        CREATE TABLE children (
          id            INTEGER PRIMARY KEY AUTOINCREMENT,
          code          TEXT    NOT NULL UNIQUE,
          sex           TEXT    NOT NULL CHECK (sex IN ('male', 'female')),
          date_of_birth TEXT    NOT NULL,
          dob_estimated INTEGER NOT NULL DEFAULT 0,
          notes         TEXT,
          created_at    TEXT    NOT NULL,
          updated_at    TEXT    NOT NULL
        )''');
      await db.execute('CREATE INDEX idx_children_created ON children (created_at)');
    }
    if (from < 2) {
      // Deleting a child deletes their measurements (ON DELETE CASCADE).
      await db.execute('''
        CREATE TABLE measurements (
          id            INTEGER PRIMARY KEY AUTOINCREMENT,
          child_id      INTEGER NOT NULL REFERENCES children (id) ON DELETE CASCADE,
          measured_on   TEXT    NOT NULL,
          height_cm     REAL    CHECK (height_cm IS NULL OR height_cm BETWEEN 35 AND 220),
          height_method TEXT    CHECK (height_method IS NULL OR height_method IN ('length', 'height')),
          weight_kg     REAL    CHECK (weight_kg IS NULL OR weight_kg BETWEEN 0.5 AND 200),
          muac_cm       REAL    CHECK (muac_cm IS NULL OR muac_cm BETWEEN 5 AND 45),
          oedema        INTEGER NOT NULL DEFAULT 0,
          notes         TEXT,
          created_at    TEXT    NOT NULL,
          updated_at    TEXT    NOT NULL,
          CHECK ((height_cm IS NULL) = (height_method IS NULL)),
          CHECK (height_cm IS NOT NULL OR weight_kg IS NOT NULL OR muac_cm IS NOT NULL)
        )''');
      await db.execute('CREATE INDEX idx_measurements_child ON measurements (child_id, measured_on)');
    }
    if (from < 3) {
      // An optional name, entered when registering a child.
      await db.execute('ALTER TABLE children ADD COLUMN name TEXT');
    }
  }
}
