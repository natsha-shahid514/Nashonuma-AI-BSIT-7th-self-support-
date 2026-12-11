import 'package:material_ui/material_ui.dart';

/// Runs [load] and rebuilds with its result, re-running it whenever
/// [listenable] notifies (e.g. after a repository change) or [queryKey] changes.
///
/// While reloading, the previous result stays on screen to avoid flicker.
class LiveQuery<T> extends StatefulWidget {
  const LiveQuery({
    super.key,
    required this.listenable,
    required this.load,
    required this.builder,
    this.queryKey,
  });

  final Listenable listenable;
  final Future<T> Function() load;
  final Widget Function(BuildContext context, AsyncSnapshot<T> snapshot) builder;

  /// Change this (e.g. the search text) to force a reload.
  final Object? queryKey;

  @override
  State<LiveQuery<T>> createState() => _LiveQueryState<T>();
}

class _LiveQueryState<T> extends State<LiveQuery<T>> {
  AsyncSnapshot<T> _snapshot = AsyncSnapshot<T>.waiting();
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_run);
    _run();
  }

  @override
  void didUpdateWidget(LiveQuery<T> old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_run);
      widget.listenable.addListener(_run);
      _run();
    } else if (old.queryKey != widget.queryKey) {
      _run();
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_run);
    super.dispose();
  }

  Future<void> _run() async {
    final generation = ++_generation;
    try {
      final data = await widget.load();
      if (mounted && generation == _generation) {
        setState(() => _snapshot = AsyncSnapshot.withData(ConnectionState.done, data));
      }
    } catch (error, stack) {
      if (mounted && generation == _generation) {
        setState(() => _snapshot = AsyncSnapshot.withError(ConnectionState.done, error, stack));
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _snapshot);
}
