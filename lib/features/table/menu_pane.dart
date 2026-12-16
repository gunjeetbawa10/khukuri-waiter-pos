import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_chip.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

/// Laid out like the dashboard: category chips, then a two-column grid of
/// drinks. A drink with measures shows "Choose" and opens its measures below.
class MenuPane extends ConsumerStatefulWidget {
  const MenuPane({super.key, required this.tableId, required this.enabled});

  final String tableId;
  final bool enabled;

  @override
  ConsumerState<MenuPane> createState() => _MenuPaneState();
}

class _MenuPaneState extends ConsumerState<MenuPane> {
  String? _category;
  String? _choice;

  void _add(MenuItem item, String? serving) {
    final waiter = ref.read(sessionProvider);
    if (waiter == null) return;
    final repo = ref.read(seedRepositoryProvider);
    final before = repo.snapshot.openOrderFor(widget.tableId)?.itemCount ?? 0;
    repo.addItem(
      tableId: widget.tableId,
      waiterId: waiter.id,
      menuItemId: item.id,
      servingLabel: serving,
    );
    final after = repo.snapshot.openOrderFor(widget.tableId)?.itemCount ?? 0;
    if (after > before) HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final menu = ref.watch(
      seedRepositoryProvider.select((repo) => repo.snapshot.menu),
    );
    final alcohol = ref.watch(
      seedRepositoryProvider.select((repo) => repo.snapshot.alcohol),
    );
    final session = ref.watch(sessionProvider);
    final order = ref.watch(
      seedRepositoryProvider.select(
        (repo) => repo.snapshot.openOrderFor(widget.tableId),
      ),
    );
    final picked = <String, int>{};
    for (final line in order?.lines ?? const <OrderLine>[]) {
      picked.update(
        line.menuItemId,
        (count) => count + line.quantity,
        ifAbsent: () => line.quantity,
      );
      picked.update(
        '${line.menuItemId}|${line.serving ?? ''}',
        (count) => count + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    final categories = <String>[];
    final seen = <String>{};
    for (final item in menu) {
      if (seen.add(item.category)) categories.add(item.category);
    }
    final selected =
        _category ?? (categories.isEmpty ? null : categories.first);
    final items = selected == null
        ? const <MenuItem>[]
        : menu.where((item) => item.category == selected).toList();
    final canAdd = widget.enabled && session != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 420 ? 2 : 1;
        const gap = WpTokens.space2;
        final cellWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        final chips = [
          for (final category in categories)
            WpChip(
              label: category,
              selected: selected == category,
              onTap: () => setState(() {
                _category = category;
                _choice = null;
              }),
            ),
        ];

        return ListView(
          children: [
            Text(
              'Menu',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: WpTokens.space1),
            Text(
              widget.enabled
                  ? 'Tap a drink to add it to the basket.'
                  : 'Mark the table clean before seating a new party.',
              style: text.bodyMedium?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: WpTokens.space4),
            // Wrapped like the dashboard on an iPad; on a phone the chips
            // would push the drinks off screen, so they scroll sideways.
            if (columns > 1)
              Wrap(
                spacing: WpTokens.space2,
                runSpacing: WpTokens.space2,
                children: chips,
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final chip in chips) ...[
                      chip,
                      const SizedBox(width: WpTokens.space2),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: WpTokens.space4),
            if (items.isEmpty)
              const WpEmptyState(
                icon: Icons.local_bar_outlined,
                title: 'Nothing in this category',
                body: 'Pick another category above.',
              )
            else
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: cellWidth,
                      child: _MenuTile(
                        item: item,
                        picked: picked[item.id] ?? 0,
                        pickedServing: (label) =>
                            picked['${item.id}|$label'] ?? 0,
                        stockNote: menuStockNote(
                          item.stockBarcode,
                          alcohol,
                          measures: measuresForItem(item),
                        ),
                        enabled: canAdd,
                        open: _choice == item.id,
                        onTap: () {
                          if (item.servings.isEmpty) {
                            _add(item, null);
                            return;
                          }
                          setState(
                            () => _choice = _choice == item.id ? null : item.id,
                          );
                        },
                        onServing: (label) => _add(item, label),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.picked,
    required this.pickedServing,
    required this.stockNote,
    required this.enabled,
    required this.open,
    required this.onTap,
    required this.onServing,
  });

  final MenuItem item;
  final int picked;
  final int Function(String servingLabel) pickedServing;
  final String? stockNote;
  final bool enabled;
  final bool open;
  final VoidCallback onTap;
  final void Function(String servingLabel) onServing;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final canAdd = enabled && item.available;
    final choose = item.servings.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Opacity(
          opacity: item.available ? 1 : 0.45,
          child: Material(
            color: colors.surfaceRaised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WpTokens.radiusMd),
              side: BorderSide(color: open ? colors.primary : colors.border),
            ),
            child: InkWell(
              onTap: canAdd ? onTap : null,
              borderRadius: BorderRadius.circular(WpTokens.radiusMd),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: WpTokens.space3,
                    vertical: WpTokens.space2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!item.available)
                              Text(
                                "86'd",
                                style: text.bodySmall?.copyWith(
                                  color: colors.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else if (stockNote != null)
                              Text(
                                stockNote!,
                                style: text.bodySmall?.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (picked > 0) ...[
                        _PickedBadge(count: picked),
                        const SizedBox(width: WpTokens.space2),
                      ],
                      Text(
                        choose ? 'Choose' : formatPence(item.pricePence),
                        style: text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: choose ? colors.primary : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open && choose) ...[
          const SizedBox(height: WpTokens.space2),
          Wrap(
            spacing: WpTokens.space2,
            runSpacing: WpTokens.space2,
            children: [
              for (final serving in item.servings)
                OutlinedButton(
                  onPressed: canAdd ? () => onServing(serving.label) : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    side: BorderSide(color: colors.border),
                    foregroundColor: colors.textPrimary,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${serving.label} ${formatPence(serving.pricePence)}',
                      ),
                      if (pickedServing(serving.label) > 0) ...[
                        const SizedBox(width: WpTokens.space2),
                        _PickedBadge(count: pickedServing(serving.label)),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PickedBadge extends StatelessWidget {
  const _PickedBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WpTokens.space2,
          vertical: 2,
        ),
        child: Text(
          '×$count',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.primaryForeground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
