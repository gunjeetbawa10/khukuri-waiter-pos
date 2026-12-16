import 'package:flutter/material.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/features/table/cash_dialog.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

/// Part of the bill in cash, the rest on the SumUp machine. Returns the two
/// parts once the card has gone through, or null.
Future<({int cashPence, int cardPence})?> showSplitDialog(
  BuildContext context, {
  required int totalPence,
}) {
  return showDialog<({int cashPence, int cardPence})>(
    context: context,
    builder: (context) => _SplitDialog(totalPence: totalPence),
  );
}

class _SplitDialog extends StatefulWidget {
  const _SplitDialog({required this.totalPence});

  final int totalPence;

  @override
  State<_SplitDialog> createState() => _SplitDialogState();
}

class _SplitDialogState extends State<_SplitDialog> {
  final _cash = TextEditingController();

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final total = widget.totalPence;
    final cash = parsePoundsToPence(_cash.text);
    final valid = cash != null && cash > 0 && cash < total;
    final card = valid ? total - cash : null;

    return AlertDialog(
      title: Text('Cash + card · ${formatPence(total)}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Take the cash first, then put the rest on the SumUp machine.',
            style: text.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: WpTokens.space3),
          TextField(
            key: const ValueKey('split-cash'),
            controller: _cash,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Paid in cash (£)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: WpTokens.space3),
          if (_cash.text.trim().isNotEmpty)
            Text(
              card != null
                  ? 'Card: ${formatPence(card)}. Type ${formatPence(card)} into the SumUp machine.'
                  : cash == null
                  ? 'Type the cash amount, for example 3 or 3.00.'
                  : cash >= total
                  ? 'That covers the whole bill. Use Cash instead.'
                  : 'Enter more than £0.00 in cash.',
              key: const ValueKey('split-card'),
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: card != null ? colors.textPrimary : colors.danger,
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
        FilledButton(
          key: const ValueKey('split-confirm'),
          onPressed: valid
              ? () =>
                    Navigator.pop(context, (cashPence: cash, cardPence: card!))
              : null,
          child: const Text('Paid cash + card'),
        ),
      ],
    );
  }
}
