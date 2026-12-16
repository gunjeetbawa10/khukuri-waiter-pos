import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/session.dart';
import 'package:waiter_pos/theme/surface_theme.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/brand_mark.dart';
import 'package:waiter_pos/widgets/demo_banner.dart';

Future<void> _signOut(WidgetRef ref) => signOut(ref);

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _tabletBreakpoint = 600.0;

  static int indexFor(String location, {required bool isAdmin}) {
    if (location.startsWith('/tables')) return 0;
    final index = _phoneRoutes(isAdmin).indexWhere(
      (route) =>
          location.startsWith(route.startsWith('/admin') ? '/admin' : route),
    );
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final location = GoRouterState.of(context).uri.path;
    final surface = ref.watch(surfaceThemeProvider);
    final session = ref.watch(sessionProvider);
    final isAdmin = session?.isAdmin ?? false;
    final selectedIndex = indexFor(location, isAdmin: isAdmin);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tablet = constraints.maxWidth >= _tabletBreakpoint;
        return Scaffold(
          backgroundColor: colors.surface,
          body: Column(
            children: [
              const DemoBanner(),
              Expanded(
                child: tablet
                    ? Row(
                        children: [
                          _Sidebar(
                            location: location,
                            surface: surface,
                            waiterName: session?.name,
                            isAdmin: isAdmin,
                            onToggleSurface: () {
                              ref
                                  .read(surfaceThemeProvider.notifier)
                                  .state = surface == SurfaceTheme.venue
                                  ? SurfaceTheme.office
                                  : SurfaceTheme.venue;
                            },
                            onSignOut: () => _signOut(ref),
                          ),
                          VerticalDivider(width: 1, color: colors.border),
                          Expanded(child: child),
                        ],
                      )
                    : Column(
                        children: [
                          ColoredBox(
                            color: colors.surfaceRaised,
                            child: SafeArea(
                              bottom: false,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  WpTokens.space4,
                                  WpTokens.space2,
                                  WpTokens.space2,
                                  WpTokens.space2,
                                ),
                                child: Row(
                                  children: [
                                    const BrandMark(compact: true),
                                    const Spacer(),
                                    if (session != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: WpTokens.space2,
                                        ),
                                        child: Text(
                                          session.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(color: colors.textMuted),
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: 'Switch waiter',
                                      onPressed: () => _signOut(ref),
                                      icon: const Icon(Icons.logout),
                                    ),
                                    IconButton(
                                      tooltip: 'Toggle venue / office surface',
                                      onPressed: () {
                                        ref
                                            .read(surfaceThemeProvider.notifier)
                                            .state = surface == SurfaceTheme.venue
                                            ? SurfaceTheme.office
                                            : SurfaceTheme.venue;
                                      },
                                      icon: Icon(
                                        surface == SurfaceTheme.venue
                                            ? Icons.light_mode_outlined
                                            : Icons.dark_mode_outlined,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 1, color: colors.border),
                          Expanded(child: child),
                        ],
                      ),
              ),
            ],
          ),
          bottomNavigationBar: tablet
              ? null
              : NavigationBar(
                  height: 72,
                  backgroundColor: colors.surfaceRaised,
                  indicatorColor: colors.primary.withValues(alpha: 0.22),
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) {
                    context.go(_phoneRoutes(isAdmin)[index]);
                  },
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.table_restaurant_outlined),
                      selectedIcon: Icon(Icons.table_restaurant),
                      label: 'Floor',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.shopping_bag_outlined),
                      selectedIcon: Icon(Icons.shopping_bag),
                      label: 'Takeaway',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.local_bar_outlined),
                      selectedIcon: Icon(Icons.local_bar),
                      label: 'To prepare',
                    ),
                    if (isAdmin)
                      const NavigationDestination(
                        icon: Icon(Icons.liquor_outlined),
                        selectedIcon: Icon(Icons.liquor),
                        label: 'Stock',
                      ),
                    const NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: 'Menu',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.point_of_sale_outlined),
                      selectedIcon: Icon(Icons.point_of_sale),
                      label: 'Takings',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

List<String> _phoneRoutes(bool isAdmin) {
  return [
    '/floor',
    '/takeaway',
    '/prepare',
    if (isAdmin) '/admin/stock',
    '/menu',
    '/takings',
  ];
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.location,
    required this.surface,
    required this.waiterName,
    required this.isAdmin,
    required this.onToggleSurface,
    required this.onSignOut,
  });

  final String location;
  final SurfaceTheme surface;
  final String? waiterName;
  final bool isAdmin;
  final VoidCallback onToggleSurface;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return ColoredBox(
      color: colors.surfaceRaised,
      child: SizedBox(
        width: 240,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(WpTokens.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandMark(compact: true),
                const SizedBox(height: WpTokens.space6),
                _NavItem(
                  icon: Icons.table_restaurant_outlined,
                  label: 'Floor',
                  selected:
                      location.startsWith('/floor') ||
                      location.startsWith('/tables'),
                  onTap: () => context.go('/floor'),
                ),
                _NavItem(
                  key: const ValueKey('nav-takeaway'),
                  icon: Icons.shopping_bag_outlined,
                  label: 'Takeaway',
                  selected: location.startsWith('/takeaway'),
                  onTap: () => context.go('/takeaway'),
                ),
                _NavItem(
                  icon: Icons.local_bar_outlined,
                  label: 'To prepare',
                  selected: location.startsWith('/prepare'),
                  onTap: () => context.go('/prepare'),
                ),
                if (isAdmin)
                  _NavItem(
                    icon: Icons.liquor_outlined,
                    label: 'Alcohol stock',
                    selected: location.startsWith('/admin'),
                    onTap: () => context.go('/admin/stock'),
                  ),
                _NavItem(
                  key: const ValueKey('nav-menu'),
                  icon: Icons.menu_book_outlined,
                  label: 'Menu',
                  selected: location.startsWith('/menu'),
                  onTap: () => context.go('/menu'),
                ),
                _NavItem(
                  key: const ValueKey('nav-takings'),
                  icon: Icons.point_of_sale_outlined,
                  label: 'Takings',
                  selected: location.startsWith('/takings'),
                  onTap: () => context.go('/takings'),
                ),
                const Spacer(),
                if (waiterName != null) ...[
                  Text(
                    waiterName!,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: WpTokens.space2),
                  _NavItem(
                    icon: Icons.logout,
                    label: 'Switch waiter',
                    selected: false,
                    onTap: onSignOut,
                  ),
                  const SizedBox(height: WpTokens.space4),
                ],
                Text(
                  'Preview surface',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: WpTokens.space2),
                _NavItem(
                  icon: surface == SurfaceTheme.venue
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  label: surface == SurfaceTheme.venue
                      ? 'Venue (dark)'
                      : 'Office (light)',
                  selected: false,
                  onTap: onToggleSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: WpTokens.space2),
      child: Material(
        color: selected ? colors.surfaceOverlay : Colors.transparent,
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(WpTokens.radiusMd),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: WpTokens.minTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WpTokens.space3),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? colors.primary : colors.textMuted,
                  ),
                  const SizedBox(width: WpTokens.space3),
                  Expanded(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
