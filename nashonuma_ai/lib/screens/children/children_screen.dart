import 'package:material_ui/material_ui.dart';

import '../../utils/coming_soon.dart';
import '../../widgets/state_views.dart';

/// Children tab. Lists registered children once profiles exist (Phase 3).
class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Children')),
      body: EmptyStateView(
        icon: Icons.people_outline_rounded,
        title: 'No children registered yet',
        message: 'Registered children appear here with their latest growth status.',
        actionLabel: 'Register a child',
        onAction: () => showComingSoon(context, 'Child registration', 3),
      ),
    );
  }
}
