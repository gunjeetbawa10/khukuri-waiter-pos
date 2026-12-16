import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:waiter_pos/theme/tokens.dart';

/// Asks how many people just sat down. Returns null when the waiter cancels.
Future<int?> showGuestCountDialog(
  BuildContext context, {
  required String tableLabel,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _GuestCountDialog(tableLabel: tableLabel),
  );
}

class _GuestCountDialog extends StatefulWidget {
  const _GuestCountDialog({required this.tableLabel});

  final String tableLabel;

  @override
  State<_GuestCountDialog> createState() => _GuestCountDialogState();
}

class _GuestCountDialogState extends State<_GuestCountDialog> {
  final _controller = TextEditingController(text: '2');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _count {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 1 || value > 30) return null;
    return value;
  }

  void _choose(int value) {
    setState(() => _controller.text = '$value');
  }

  @override
  Widget build(BuildContext context) {
    final count = _count;
    return AlertDialog(
      title: Text('Table ${widget.tableLabel}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How many guests are sitting down?'),
          const SizedBox(height: WpTokens.space3),
          Wrap(
            spacing: WpTokens.space2,
            runSpacing: WpTokens.space2,
            children: [
              for (var value = 1; value <= 8; value++)
                ChoiceChip(
                  label: Text('$value'),
                  selected: count == value,
                  onSelected: (_) => _choose(value),
                ),
            ],
          ),
          const SizedBox(height: WpTokens.space3),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Number of guests'),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: count == null ? null : () => Navigator.pop(context, count),
          child: const Text('Seat table'),
        ),
      ],
    );
  }
}
