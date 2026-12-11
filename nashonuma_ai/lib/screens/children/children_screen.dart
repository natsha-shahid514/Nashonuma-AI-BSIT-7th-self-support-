import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../models/child.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/live_query.dart';
import '../../widgets/state_views.dart';

/// Children tab: searchable list of registered children, newest first.
class ChildrenScreen extends StatefulWidget {
  const ChildrenScreen({super.key});

  @override
  State<ChildrenScreen> createState() => _ChildrenScreenState();
}

class _ChildrenScreenState extends State<ChildrenScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _register() => Navigator.of(context).pushNamed(AppRoutes.childForm);

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).children;
    return Scaffold(
      appBar: AppBar(title: const Text('Children')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _register,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Register'),
      ),
      body: LiveQuery<List<Child>>(
        listenables: [repo],
        queryKey: _query,
        load: () => repo.list(query: _query),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const ErrorView(message: 'The children list could not be loaded.');
          }
          if (!snapshot.hasData) return const LoadingView();
          final children = snapshot.data!;
          if (children.isEmpty && _query.isEmpty) {
            return EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: 'No children registered yet',
              message: 'Registered children appear here with their age and growth status.',
              actionLabel: 'Register a child',
              onAction: _register,
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by ID or notes',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: children.isEmpty
                    ? EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'No matches',
                        message: 'No child ID or note contains "$_query".',
                      )
                    : ListView.separated(
                        // Bottom padding keeps the last card clear of the button.
                        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 96),
                        itemCount: children.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, i) {
                          if (i == 0) {
                            final n = children.length;
                            return Text(
                              _query.isEmpty ? '$n ${n == 1 ? 'child' : 'children'}' : '$n found',
                              style: Theme.of(context).textTheme.bodySmall,
                            );
                          }
                          final child = children[i - 1];
                          return ChildTile(
                            child: child,
                            onTap: () => Navigator.of(context).pushNamed(AppRoutes.childDetail, arguments: child.id),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
