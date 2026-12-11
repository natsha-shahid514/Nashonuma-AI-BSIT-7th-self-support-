import 'package:material_ui/material_ui.dart';

import '../../widgets/state_views.dart';

/// Reports tab. PDF and CSV exports are added in Phase 10.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: const EmptyStateView(
        icon: Icons.description_outlined,
        title: 'No reports yet',
        message: 'Once children have been screened, you can create PDF reports '
            'and export data as CSV from here.',
      ),
    );
  }
}
