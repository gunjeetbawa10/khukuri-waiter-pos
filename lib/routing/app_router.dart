import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/features/admin/alcohol_screen.dart';
import 'package:waiter_pos/features/auth/login_screen.dart';
import 'package:waiter_pos/features/floor/floor_screen.dart';
import 'package:waiter_pos/features/menu/menu_screen.dart';
import 'package:waiter_pos/features/prepare/prepare_screen.dart';
import 'package:waiter_pos/features/sales/takings_screen.dart';
import 'package:waiter_pos/features/takeaway/takeaway_screen.dart';
import 'package:waiter_pos/features/table/table_screen.dart';
import 'package:waiter_pos/models/staff.dart';
import 'package:waiter_pos/widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<Staff?>(sessionProvider, (_, __) {
    refresh.value++;
  });

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final loggingIn = state.matchedLocation == '/login';
      final adminRoute = state.matchedLocation.startsWith('/admin');
      if (session == null && !loggingIn) return '/login';
      if (session != null && loggingIn) {
        return session.isAdmin ? '/admin/stock' : '/floor';
      }
      if (session != null && adminRoute && !session.isAdmin) return '/floor';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: LoginScreen()),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) =>
            NoTransitionPage(child: AppShell(child: child)),
        routes: [
          GoRoute(
            path: '/floor',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FloorScreen()),
          ),
          GoRoute(
            path: '/prepare',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: PrepareScreen()),
          ),
          GoRoute(
            path: '/admin/stock',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AlcoholStockScreen()),
          ),
          GoRoute(
            path: '/menu',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: MenuScreen()),
          ),
          GoRoute(
            path: '/takeaway',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TakeawayScreen()),
          ),
          GoRoute(
            path: '/takings',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TakingsScreen()),
          ),
          GoRoute(
            path: '/tables/:tableId',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: TableScreen(tableId: state.pathParameters['tableId']!),
            ),
          ),
        ],
      ),
    ],
  );
});
