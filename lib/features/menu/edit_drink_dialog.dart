import 'package:flutter/material.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_text_field.dart';

class DrinkEdit {
  const DrinkEdit({required this.name, required this.prices});

  final String name;

  /// Pence for each price field, in the order they were passed in.
  final List<int> prices;
}

/// Asks for a name and one or more prices. Returns null when cancelled.
Future<DrinkEdit?> showEditDrinkDialog(
  BuildContext context, {
  required String title,
  required String name,
  required List<({String label, int pence})> prices,
  String nameLabel = 'Name',
}) {
  return showDialog<DrinkEdit>(
    context: context,
    builder: (context) => _EditDrinkDialog(
      title: title,
      name: name,
      prices: prices,
      nameLabel: nameLabel,
    ),
  );
}

class _EditDrinkDialog extends StatefulWidget {
  const _EditDrinkDialog({
    required this.title,
    required this.name,
    required this.prices,
    required this.nameLabel,
  });

  final String title;
  final String name;
  final List<({String label, int pence})> prices;
  final String nameLabel;

  @override
  State<_EditDrinkDialog> createState() => _EditDrinkDialogState();
}

class _EditDrinkDialogState extends State<_EditDrinkDialog> {
  late final TextEditingController _name;
  late final List<TextEditingController> _prices;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.name);
    _prices = [
      for (final price in widget.prices)
        TextEditingController(text: poundsInput(price.pence)),
    ];
  }

  @override
  void dispose() {
    _name.dispose();
    for (final controller in _prices) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give the drink a name.');
      return;
    }
    final prices = [for (final field in _prices) parsePounds(field.text)];
    if (prices.any((price) => price == null)) {
      setState(() => _error = 'Enter prices like 5.50.');
      return;
    }
    Navigator.of(
      context,
    ).pop(DrinkEdit(name: name, prices: [for (final p in prices) p!]));
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WpTextField(label: widget.nameLabel, controller: _name),
            for (var i = 0; i < widget.prices.length; i++) ...[
              const SizedBox(height: WpTokens.space3),
              WpTextField(
                label: widget.prices[i].label,
                controller: _prices[i],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: WpTokens.space3),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
