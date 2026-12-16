import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/session.dart';

/// Counts every tap as activity and signs out after an hour without any.
class IdleSignOut extends ConsumerStatefulWidget {
  const IdleSignOut({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<IdleSignOut> createState() => _IdleSignOutState();
}

class _IdleSignOutState extends ConsumerState<IdleSignOut> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _check());
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _check() {
    if (ref.read(sessionProvider) == null) return;
    if (SessionStore.idleTooLong) unawaited(signOut(ref));
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => SessionStore.touch(),
      child: widget.child,
    );
  }
}
