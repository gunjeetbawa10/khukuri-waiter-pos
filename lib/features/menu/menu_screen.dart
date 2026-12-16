import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/features/menu/edit_drink_dialog.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_card.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final venue = ref.watch(venueProvider);
    final canEdit = ref.watch(sessionProvider) != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        WpTokens.space4,
        WpTokens.space5,
        WpTokens.space4,
        WpTokens.space8,
      ),
      children: [
        Text(
          'Menu',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: WpTokens.space2),
        Text(
          canEdit
              ? 'Tap Edit to change a drink\'s name or prices. It updates every phone, iPad and the dashboard, including drinks on open tickets. Paid tickets keep what was charged.'
              : 'The Khukuri Bar card. Wine is 175ml, 250ml and bottle. Spirits and brandy are 25ml and 50ml. Jack Daniel\'s is stocked by the litre and sold at 175ml, 250ml and bottle.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space5),
        for (final category in venue.categories) ...[
          Text(
            category,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space3),
          for (final item in venue.menu.where(
            (entry) => entry.category == category,
          )) ...[
            _MenuCard(item: item, alcohol: venue.alcohol, canEdit: canEdit),
            const SizedBox(height: WpTokens.space2),
          ],
          const SizedBox(height: WpTokens.space4),
        ],
      ],
    );
  }
}

class _MenuCard extends ConsumerWidget {
  const _MenuCard({
    required this.item,
    required this.alcohol,
    required this.canEdit,
  });

  final MenuItem item;
  final List<AlcoholStock> alcohol;
  final bool canEdit;

  void _show(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final edit = await showEditDrinkDialog(
      context,
      title: 'Edit ${item.name}',
      name: item.name,
      prices: item.servings.isEmpty
          ? [(label: 'Price (£)', pence: item.pricePence)]
          : [
              for (final serving in item.servings)
                (
                  label: '${serving.label} price (£)',
                  pence: serving.pricePence,
                ),
            ],
    );
    if (edit == null) return;
    final error = await ref
        .read(seedRepositoryProvider)
        .saveMenuItem(
          id: item.id,
          name: edit.name,
          pricePence: edit.prices.first,
          servingPrices: {
            for (var i = 0; i < item.servings.length; i++)
              item.servings[i].label: edit.prices[i],
          },
        );
    if (!context.mounted) return;
    _show(context, error ?? '${edit.name} saved everywhere.');
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final error = await ref
        .read(seedRepositoryProvider)
        .setMenuItemAvailable(item.id, !item.available);
    if (!context.mounted || error == null) return;
    _show(context, error);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${item.name}?'),
        content: const Text(
          'It comes off the menu on every phone, iPad and the dashboard. Old tickets keep their name and price.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final message = await ref
        .read(seedRepositoryProvider)
        .deleteMenuItem(item.id);
    if (!context.mounted) return;
    _show(context, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final note = menuStockNote(
      item.stockBarcode,
      alcohol,
      measures: measuresForItem(item),
    );
    final price = item.servings.isEmpty
        ? formatPence(item.pricePence)
        : item.servings
              .map(
                (serving) =>
                    '${serving.label} ${formatPence(serving.pricePence)}',
              )
              .join(' · ');

    final details = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: item.available ? colors.textPrimary : colors.textMuted,
                ),
              ),
              if (!item.available)
                Text(
                  "86'd",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (note != null)
                Text(
                  note,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
            ],
          ),
        ),
        const SizedBox(width: WpTokens.space3),
        Flexible(
          child: Text(
            price,
            textAlign: TextAlign.end,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );

    return WpCard(
      child: canEdit
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: WpTokens.space2),
                Wrap(
                  spacing: WpTokens.space2,
                  children: [
                    TextButton.icon(
                      onPressed: () => _edit(context, ref),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    TextButton(
                      onPressed: () => _toggle(context, ref),
                      child: Text(item.available ? "86 it" : 'Back on'),
                    ),
                    TextButton.icon(
                      onPressed: () => _delete(context, ref),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.danger,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            )
          : details,
    );
  }
}
