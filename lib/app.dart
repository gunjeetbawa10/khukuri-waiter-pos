import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/routing/app_router.dart';
import 'package:waiter_pos/theme/surface_theme.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/idle_sign_out.dart';

class WaiterApp extends ConsumerWidget {
  const WaiterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final surface = ref.watch(surfaceThemeProvider);

    return MaterialApp.router(
      title: 'Waiter POS',
      debugShowCheckedModeBanner: false,
      theme: WaiterTheme.from(surface),
      routerConfig: router,
      builder: (context, child) =>
          IdleSignOut(child: child ?? const SizedBox.shrink()),
    );
  }
}
