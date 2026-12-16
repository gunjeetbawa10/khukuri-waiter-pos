import 'package:flutter/material.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

/// Exact money, then the next few notes a customer is likely to hand over.
List<int> cashSuggestions(int totalPence) {
  final amounts = [totalPence];
  for (final note in const [500, 1000, 2000, 5000]) {
    final rounded = (totalPence / note).ceil() * note;
    if (rounded > totalPence && !amounts.contains(rounded)) {
      amounts.add(rounded);
    }
  }
  return amounts.take(4).toList();
}

int? parsePoundsToPence(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[£,\s]'), '');
  if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(cleaned)) return null;
  return (double.parse(cleaned) * 100).round();
}

/// Asks how much cash was handed over. Returns the pence received, or null.
Future<int?> showCashDialog(BuildContext context, {required int totalPence}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _CashDialog(totalPence: totalPence),
  );
}

class _CashDialog extends StatefulWidget {
  const _CashDialog({required this.totalPence});

  final int totalPence;

  @override
  State<_CashDialog> createState() => _CashDialogState();
}

class _CashDialogState extends State<_CashDialog> {
  final _received = TextEditingController();

  @override
  void dispose() {
    _received.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final total = widget.totalPence;
    final received = parsePoundsToPence(_received.text);
    final enough = received != null && received >= total;

    return AlertDialog(
      title: Text('Cash for ${formatPence(total)}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('cash-received'),
            controller: _received,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Cash received (£)',
              hintText: (total / 100).toStringAsFixed(2),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: WpTokens.space3),
          Wrap(
            spacing: WpTokens.space2,
            runSpacing: WpTokens.space2,
            children: [
              for (final (index, amount) in cashSuggestions(total).indexed)
                ActionChip(
                  label: Text(
                    index == 0
                        ? 'Exact ${formatPence(amount)}'
                        : formatPence(amount),
                  ),
                  onPressed: () => setState(
                    () => _received.text = (amount / 100).toStringAsFixed(2),
                  ),
                ),
            ],
          ),
          const SizedBox(height: WpTokens.space3),
          if (_received.text.trim().isNotEmpty)
            Text(
              enough
                  ? 'Change to give: ${formatPence(received - total)}'
                  : received == null
                  ? 'Type the amount, for example 20 or 20.00.'
                  : '${formatPence(total - received)} still to pay.',
              key: const ValueKey('cash-change'),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: enough ? colors.textPrimary : colors.danger,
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
          key: const ValueKey('cash-confirm'),
          onPressed: enough ? () => Navigator.pop(context, received) : null,
          child: const Text('Paid in cash'),
        ),
      ],
    );
  }
}
