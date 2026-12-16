import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/surface_theme.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_badge.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_chip.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';
import 'package:waiter_pos/widgets/wp_text_field.dart';
import 'package:waiter_pos/widgets/wp_toggle.dart';

class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  int _chipIndex = 0;
  bool _rememberDevice = true;
  bool _ice = false;
  TableStatus _liveStatus = TableStatus.occupied;

  static const _categories = ['Beers & Ciders', 'Spirits', 'Wine', 'Shots'];

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final surface = ref.watch(surfaceThemeProvider);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            WpTokens.space4,
            WpTokens.space5,
            WpTokens.space4,
            WpTokens.space8,
          ),
          sliver: SliverList.list(
            children: [
              Text(
                'Brass & Bone',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: WpTokens.space2),
              Text(
                'Design system',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: WpTokens.space2),
              Text(
                'Venue-dark for the waiter floor. Bone-paper for back office. Same brass accent, same badge language.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: WpTokens.space5),
              _StyleTile(colors: colors),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Colour tokens',
                subtitle: 'Semantic, not raw hex in UI code.',
              ),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space3,
                runSpacing: WpTokens.space3,
                children: [
                  _Swatch(
                    label: 'surface',
                    color: colors.surface,
                    onColor: colors.textPrimary,
                  ),
                  _Swatch(
                    label: 'surfaceRaised',
                    color: colors.surfaceRaised,
                    onColor: colors.textPrimary,
                  ),
                  _Swatch(
                    label: 'primary',
                    color: colors.primary,
                    onColor: colors.primaryForeground,
                  ),
                  _Swatch(
                    label: 'success',
                    color: colors.success,
                    onColor: colors.textPrimary,
                  ),
                  _Swatch(
                    label: 'warning',
                    color: colors.warning,
                    onColor: colors.primaryForeground,
                  ),
                  _Swatch(
                    label: 'danger',
                    color: colors.danger,
                    onColor: colors.textPrimary,
                  ),
                  _Swatch(
                    label: 'textPrimary',
                    color: colors.textPrimary,
                    onColor: colors.surface,
                  ),
                  _Swatch(
                    label: 'textMuted',
                    color: colors.textMuted,
                    onColor: colors.surface,
                  ),
                ],
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Type',
                subtitle:
                    'Inter. Tight tracking on labels, generous on totals.',
              ),
              const SizedBox(height: WpTokens.space3),
              WpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '£42.80',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'House gin & tonic · Table 5',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Specials: no ice. Tonic on the side.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Buttons',
                subtitle: '48px minimum tap target.',
              ),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space3,
                runSpacing: WpTokens.space3,
                children: [
                  WpButton(
                    label: 'Send to bar',
                    icon: Icons.send_outlined,
                    onPressed: () {},
                  ),
                  WpButton(
                    label: 'Secondary',
                    variant: WpButtonVariant.secondary,
                    onPressed: () {},
                  ),
                  WpButton(
                    label: 'Ghost',
                    variant: WpButtonVariant.ghost,
                    onPressed: () {},
                  ),
                  WpButton(
                    label: 'Charge card',
                    variant: WpButtonVariant.danger,
                    onPressed: () {},
                  ),
                  const WpButton(
                    label: 'Add staff',
                    disabledTooltip: 'Not available in this demo.',
                  ),
                ],
              ),
              const SizedBox(height: WpTokens.space3),
              Align(
                alignment: Alignment.centerLeft,
                child: WpBadge.tag(context, 'Test mode'),
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Table status',
                subtitle: 'Same shape language as order status.',
              ),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space2,
                runSpacing: WpTokens.space2,
                children: [
                  for (final status in TableStatus.values)
                    WpBadge.table(status, surface),
                ],
              ),
              const SizedBox(height: WpTokens.space4),
              _SectionTitle(title: 'Order status'),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space2,
                runSpacing: WpTokens.space2,
                children: [
                  for (final status in OrderStatus.values)
                    WpBadge.order(status, surface),
                ],
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Motion',
                subtitle: 'Tap the table card — 200ms status change.',
              ),
              const SizedBox(height: WpTokens.space3),
              WpCard(
                accented: true,
                onTap: () {
                  setState(() {
                    _liveStatus =
                        TableStatus.values[(_liveStatus.index + 1) %
                            TableStatus.values.length];
                  });
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Table 5',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '4 seats · Manoj',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: WpTokens.motionBase,
                      child: WpBadge.table(_liveStatus, surface),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(title: 'Category chips'),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space2,
                runSpacing: WpTokens.space2,
                children: [
                  for (var i = 0; i < _categories.length; i++)
                    WpChip(
                      label: _categories[i],
                      selected: _chipIndex == i,
                      onTap: () => setState(() => _chipIndex = i),
                    ),
                ],
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(title: 'Inputs'),
              const SizedBox(height: WpTokens.space3),
              const WpTextField(label: 'Email', hint: 'waiter@demo.bar'),
              const SizedBox(height: WpTokens.space4),
              WpToggle(
                label: 'Remember this device',
                value: _rememberDevice,
                onChanged: (value) => setState(() => _rememberDevice = value),
              ),
              Text(
                'Toggle is visual only — it does not persist.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: WpTokens.space3),
              WpToggle(
                label: 'Ice',
                value: _ice,
                onChanged: (value) => setState(() => _ice = value),
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(title: 'Empty state'),
              WpCard(
                child: WpEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No active orders',
                  body: 'Open a table from the floor plan to start a bill.',
                  actionLabel: 'Go to floor',
                  onAction: () => context.go('/floor'),
                ),
              ),
              const SizedBox(height: WpTokens.space6),
              _SectionTitle(
                title: 'Coming soon (wired)',
                subtitle: 'Refunds is a real route, not an orphan screen.',
              ),
              const SizedBox(height: WpTokens.space3),
              WpButton(
                label: 'Reports → Refunds (coming soon)',
                variant: WpButtonVariant.secondary,
                onPressed: () => context.go('/reports/refunds'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        ],
      ],
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({required this.colors});

  final WpColors colors;

  @override
  Widget build(BuildContext context) {
    return WpCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(WpTokens.space5),
            decoration: BoxDecoration(
              color: WpTokens.darkSurface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(WpTokens.radiusLg),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VENUE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: WpTokens.brandPrimary,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: WpTokens.space2),
                Text(
                  'Scan fast under bar light.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: WpTokens.darkTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(WpTokens.space5),
            color: WpTokens.lightSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BACK OFFICE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: WpTokens.brandPrimaryPressed,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: WpTokens.space2),
                Text(
                  'Airy paper, same brass.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: WpTokens.lightTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: WpTokens.space3),
                Text(
                  'Current preview: ${colors.surfaceTheme == SurfaceTheme.venue ? 'venue-dark' : 'office-light'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: WpTokens.lightTextMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.color,
    required this.onColor,
  });

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 148,
      padding: const EdgeInsets.all(WpTokens.space3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
        border: Border.all(color: WpColors.of(context).border),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: onColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
