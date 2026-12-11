import 'package:material_ui/material_ui.dart';

import '../../l10n/translate.dart';
import '../../theme/app_colors.dart';
import '../children/children_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';

/// The four main sections of the app, in bottom-bar order.
enum AppTab {
  dashboard('Home', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  children('Children', Icons.people_outline_rounded, Icons.people_rounded),
  reports('Reports', Icons.description_outlined, Icons.description_rounded),
  settings('Settings', Icons.settings_outlined, Icons.settings_rounded);

  const AppTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The app's main frame after onboarding: a bottom navigation bar with one
/// screen per [AppTab].
///
/// Tabs are kept alive in an [IndexedStack], so scroll positions survive
/// switching. The Android back button returns to Home before leaving the app.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = AppTab.dashboard});

  final AppTab initialTab;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late AppTab _tab = widget.initialTab;

  void _open(AppTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == AppTab.dashboard,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(AppTab.dashboard);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab.index,
          children: [
            DashboardScreen(onOpenTab: _open),
            const ChildrenScreen(),
            const ReportsScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: NavigationBar(
            selectedIndex: _tab.index,
            onDestinationSelected: (i) => _open(AppTab.values[i]),
            destinations: [
              for (final tab in AppTab.values)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: context.tr(tab.label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
