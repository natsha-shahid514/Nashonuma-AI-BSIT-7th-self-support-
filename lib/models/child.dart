/// Biological sex, used to pick the correct WHO growth reference.
enum Sex {
  male('Boy', 'لڑکا'),
  female('Girl', 'لڑکی');

  const Sex(this.label, this.urdu);
  final String label;
  final String urdu;

  static Sex fromDb(String value) => Sex.values.byName(value);
}

/// A registered child. Always identified by an anonymised [code]; a [name] is
/// optional and only shown inside the app and on PDF reports, never in
/// notifications or the CSV export.
class Child {
  const Child({
    this.id,
    required this.code,
    required this.sex,
    required this.dateOfBirth,
    this.dobEstimated = false,
    this.name,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Database row id; null until saved.
  final int? id;

  /// Anonymised ID shown in the app, e.g. `NA-7K3P2Q`.
  final String code;
  final Sex sex;

  /// Date only (no time part).
  final DateTime dateOfBirth;

  /// True when the exact birth date is unknown and was estimated.
  final bool dobEstimated;

  /// The child's name, if one was entered. Optional.
  final String? name;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Child copyWith({
    Sex? sex,
    DateTime? dateOfBirth,
    bool? dobEstimated,
    String? Function()? name,
    String? Function()? notes,
    DateTime? updatedAt,
  }) =>
      Child(
        id: id,
        code: code,
        sex: sex ?? this.sex,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        dobEstimated: dobEstimated ?? this.dobEstimated,
        name: name != null ? name() : this.name,
        notes: notes != null ? notes() : this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toDb() => {
        'id': ?id,
        'code': code,
        'sex': sex.name,
        'date_of_birth': dateOnlyString(dateOfBirth),
        'dob_estimated': dobEstimated ? 1 : 0,
        'name': name,
        'notes': notes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory Child.fromDb(Map<String, Object?> row) => Child(
        id: row['id'] as int,
        code: row['code'] as String,
        sex: Sex.fromDb(row['sex'] as String),
        dateOfBirth: DateTime.parse(row['date_of_birth'] as String),
        dobEstimated: (row['dob_estimated'] as int) == 1,
        name: row['name'] as String?,
        notes: row['notes'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      );
}

/// Drops the time part of [d].
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// `yyyy-MM-dd`, the format dates are stored in.
String dateOnlyString(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
