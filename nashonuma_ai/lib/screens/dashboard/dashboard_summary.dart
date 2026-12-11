/// The numbers shown on the dashboard.
///
/// Until child profiles and measurements are stored (Phases 3 and 4) every
/// count is zero. Later phases build this from the local database.
class DashboardSummary {
  const DashboardSummary({
    required this.childrenCount,
    required this.measurementsCount,
    required this.followUpsDue,
  });

  static const empty = DashboardSummary(childrenCount: 0, measurementsCount: 0, followUpsDue: 0);

  final int childrenCount;
  final int measurementsCount;
  final int followUpsDue;

  bool get hasChildren => childrenCount > 0;
}
