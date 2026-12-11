import 'package:material_ui/material_ui.dart';

import '../screens/lock/lock_screen.dart';
import '../services/app_lock_service.dart';

/// Shows the [LockScreen] when the app starts and when it returns from the
/// background after [AppLockService.lockAfter], if a PIN is set.
///
/// Sits in `MaterialApp.builder`, above the navigator, and pushes the lock
/// screen as a route so dialogs work on it and the app's screens keep their state.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.lock, required this.navigatorKey, required this.child});

  final AppLockService lock;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _showing = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.lock.isEnabled) WidgetsBinding.instance.addPostFrameCallback((_) => _showLock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _leftAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final leftAt = _leftAt;
        _leftAt = null;
        if (leftAt != null &&
            widget.lock.isEnabled &&
            DateTime.now().difference(leftAt) >= widget.lock.lockAfter) {
          _showLock();
        }
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  void _showLock() {
    if (_showing) return;
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showLock());
      return;
    }
    _showing = true;
    navigator.push(LockScreen.route()).whenComplete(() => _showing = false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
