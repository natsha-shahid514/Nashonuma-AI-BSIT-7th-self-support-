import 'child.dart';

/// How height was taken. WHO measures length lying down under 2 years and
/// standing height from 2 years; the two differ by about 0.7 cm.
enum HeightMethod {
  length('Length', 'Lying down'),
  height('Height', 'Standing');

  const HeightMethod(this.label, this.description);
  final String label;
  final String description;

  /// The WHO-recommended method for a child of [ageInMonths].
  static HeightMethod recommendedFor(int ageInMonths) =>
      ageInMonths < 24 ? HeightMethod.length : HeightMethod.height;
}

/// One visit's anthropometric measurements for a child.
class Measurement {
  const Measurement({
    this.id,
    required this.childId,
    required this.measuredOn,
    this.heightCm,
    this.heightMethod,
    this.weightKg,
    this.muacCm,
    this.oedema = false,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int childId;

  /// Date only.
  final DateTime measuredOn;

  /// Length or height in cm; [heightMethod] says which. Both null or both set.
  final double? heightCm;
  final HeightMethod? heightMethod;
  final double? weightKg;

  /// Mid-upper arm circumference in cm.
  final double? muacCm;

  /// Bilateral pitting oedema (a sign of severe acute malnutrition).
  final bool oedema;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Body mass index (kg/m²) when both height and weight are recorded.
  double? get bmi {
    final h = heightCm, w = weightKg;
    if (h == null || w == null || h <= 0) return null;
    final m = h / 100;
    return w / (m * m);
  }

  Measurement copyWith({int? id, DateTime? updatedAt}) => Measurement(
        id: id ?? this.id,
        childId: childId,
        measuredOn: measuredOn,
        heightCm: heightCm,
        heightMethod: heightMethod,
        weightKg: weightKg,
        muacCm: muacCm,
        oedema: oedema,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toDb() => {
        'id': ?id,
        'child_id': childId,
        'measured_on': dateOnlyString(measuredOn),
        'height_cm': heightCm,
        'height_method': heightMethod?.name,
        'weight_kg': weightKg,
        'muac_cm': muacCm,
        'oedema': oedema ? 1 : 0,
        'notes': notes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory Measurement.fromDb(Map<String, Object?> row) => Measurement(
        id: row['id'] as int,
        childId: row['child_id'] as int,
        measuredOn: DateTime.parse(row['measured_on'] as String),
        heightCm: (row['height_cm'] as num?)?.toDouble(),
        heightMethod: switch (row['height_method']) {
          final String name => HeightMethod.values.byName(name),
          _ => null,
        },
        weightKg: (row['weight_kg'] as num?)?.toDouble(),
        muacCm: (row['muac_cm'] as num?)?.toDouble(),
        oedema: (row['oedema'] as int) == 1,
        notes: row['notes'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      );
}

/// Formats a measurement value without needless trailing zeros: 92.4, 13.25, 14.
String formatMeasure(double value, {int decimals = 1}) {
  var s = value.toStringAsFixed(decimals);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return s;
}
