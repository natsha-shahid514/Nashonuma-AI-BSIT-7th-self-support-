import 'package:material_ui/material_ui.dart';

import '../../widgets/state_views.dart';
import '../../l10n/translate.dart';

/// Reports tab. PDF and CSV exports are added in Phase 10.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Reports'))),
      body: EmptyStateView(
        icon: Icons.description_outlined,
        title: context.tr('No reports yet'),
        message: context.tr('Once children have been screened, you can create PDF reports and export data as CSV from here.'),
      ),
    );
  }
}
