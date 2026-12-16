import 'package:flutter/material.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/features/table/cash_dialog.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

/// First payment step: an optional tip, then cash, card, or both.
Future<({PaymentMethod method, int tipPence})?> showPaymentChoice(
  BuildContext context, {
  required int totalPence,
}) {
  return showDialog<({PaymentMethod method, int tipPence})>(
    context: context,
    builder: (context) => _PayDialog(totalPence: totalPence),
  );
}

class _PayDialog extends StatefulWidget {
  const _PayDialog({required this.totalPence});

  final int totalPence;

  @override
  State<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<_PayDialog> {
  final _tip = TextEditingController();

  @override
  void dispose() {
    _tip.dispose();
    super.dispose();
  }

  int? get _tipPence {
    final raw = _tip.text.trim();
    if (raw.isEmpty) return 0;
    return parsePoundsToPence(raw);
  }

  void _setPercent(double percent) {
    final pence = (widget.totalPence * percent / 100).round();
    setState(
      () => _tip.text = pence == 0 ? '' : (pence / 100).toStringAsFixed(2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final tip = _tipPence;
    final valid = tip != null;
    final due = widget.totalPence + (tip ?? 0);

    void pick(PaymentMethod method) =>
        Navigator.pop(context, (method: method, tipPence: tip ?? 0));

    return AlertDialog(
      title: Text('Take payment · ${formatPence(widget.totalPence)}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tip',
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space2),
          Wrap(
            spacing: WpTokens.space2,
            runSpacing: WpTokens.space2,
            children: [
              ActionChip(
                key: const ValueKey('tip-none'),
                label: const Text('No tip'),
                onPressed: () => setState(_tip.clear),
              ),
              for (final percent in const [10.0, 12.5, 15.0])
                ActionChip(
                  label: Text(
                    '${percent % 1 == 0 ? percent.toStringAsFixed(0) : percent}%',
                  ),
                  onPressed: () => _setPercent(percent),
                ),
            ],
          ),
          const SizedBox(height: WpTokens.space2),
          TextField(
            key: const ValueKey('tip-amount'),
            controller: _tip,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Tip (£), optional'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: WpTokens.space3),
          Text(
            valid
                ? (tip == 0
                      ? 'To pay ${formatPence(due)}'
                      : 'To pay ${formatPence(due)} · bill ${formatPence(widget.totalPence)} + tip ${formatPence(tip)}')
                : 'Type the tip, for example 2 or 2.50.',
            key: const ValueKey('pay-due'),
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: valid ? colors.textPrimary : colors.danger,
            ),
          ),
          const SizedBox(height: WpTokens.space1),
          Text(
            'For card, type the amount into the SumUp machine yourself.',
            style: text.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Not paid yet'),
        ),
        TextButton(
          key: const ValueKey('pay-cash'),
          onPressed: valid ? () => pick(PaymentMethod.cash) : null,
          child: const Text('Cash'),
        ),
        TextButton(
          key: const ValueKey('pay-split'),
          onPressed: valid ? () => pick(PaymentMethod.mixed) : null,
          child: const Text('Cash + card'),
        ),
        FilledButton(
          key: const ValueKey('pay-card'),
          onPressed: valid ? () => pick(PaymentMethod.card) : null,
          child: const Text('Card'),
        ),
      ],
    );
  }
}
