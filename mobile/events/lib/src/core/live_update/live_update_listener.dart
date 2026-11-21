import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'live_update_event.dart';
import 'live_update_service.dart';

/// Lightweight listener widget that observes [LiveUpdateService] for specific scopes.
/// Triggers [onUpdate] only when matching scopes are received and the widget is mounted.
class LiveUpdateListener extends StatefulWidget {
  /// Targeted scopes to listen for (e.g. `{'events', 'event:14'}`)
  final Set<String> scopes;

  /// Callback executed when a matching LiveUpdate arrives after delta sync
  final void Function(LiveUpdateEvent event) onUpdate;

  /// Child widget subtree
  final Widget child;

  const LiveUpdateListener({
    super.key,
    required this.scopes,
    required this.onUpdate,
    required this.child,
  });

  @override
  State<LiveUpdateListener> createState() => _LiveUpdateListenerState();
}

class _LiveUpdateListenerState extends State<LiveUpdateListener> {
  StreamSubscription<LiveUpdateEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(LiveUpdateListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!setEquals(oldWidget.scopes, widget.scopes)) {
      _subscription?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    // Read from Provider if available, or fall back to singleton instance
    final service = Provider.of<ILiveUpdateService?>(context, listen: false) ??
        LiveUpdateService.instance;

    _subscription = service.scopeStream.listen((event) {
      if (!mounted) return;

      // Check for scope intersection
      final hasMatch = widget.scopes.any((s) => event.scopes.contains(s));
      if (hasMatch) {
        widget.onUpdate(event);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
