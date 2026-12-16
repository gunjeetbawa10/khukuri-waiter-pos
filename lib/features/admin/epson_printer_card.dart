import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/features/admin/bluetooth_printer_section.dart';
import 'package:waiter_pos/printing/printer_address.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_text_field.dart';

class EpsonPrinterCard extends ConsumerStatefulWidget {
  const EpsonPrinterCard({super.key});

  @override
  ConsumerState<EpsonPrinterCard> createState() => _EpsonPrinterCardState();
}

class _EpsonPrinterCardState extends ConsumerState<EpsonPrinterCard> {
  final _host = TextEditingController();
  String? _message;
  var _saved = false;

  @override
  void initState() {
    super.initState();
    PrinterAddress.load().then((host) {
      if (!mounted || host.isEmpty || _host.text.isNotEmpty) return;
      setState(() => _host.text = host);
    });
  }

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = await PrinterAddress.save(_host.text);
    if (!mounted) return;
    setState(() {
      _saved = error == null;
      _message =
          error ??
          'The network printer is saved. Bills and receipts print on their own.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return WpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Receipt printer',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space2),
          Text(
            'Bills print when you press Prepare bill, and receipts print when a bill is paid by cash or card.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: WpTokens.space4),
          const BluetoothPrinterSection(),
          const SizedBox(height: WpTokens.space5),
          Text(
            'Or a network printer',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space1),
          Text(
            'Only if the printer is plugged into the router with a network cable. Use its IP address; port 9100 is assumed. A Bluetooth printer chosen above is used first.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: WpTokens.space3),
          WpTextField(
            label: 'Printer address',
            hint: '192.168.0.50',
            controller: _host,
            fieldKey: const ValueKey('epson-printer'),
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {
              _message = null;
              _saved = false;
            }),
          ),
          const SizedBox(height: WpTokens.space3),
          WpButton(
            label: 'Save network printer',
            icon: Icons.print_outlined,
            expand: true,
            onPressed: _save,
          ),
          if (_message != null) ...[
            const SizedBox(height: WpTokens.space3),
            Text(
              _message!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _saved ? colors.success : colors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
