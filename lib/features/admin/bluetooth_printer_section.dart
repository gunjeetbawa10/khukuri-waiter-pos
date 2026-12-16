import 'dart:async';

import 'package:flutter/material.dart';
import 'package:waiter_pos/printing/ble_printer.dart';
import 'package:waiter_pos/printing/epson_printer.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';

/// Picks the Bluetooth receipt printer this iPad or phone prints to.
class BluetoothPrinterSection extends StatefulWidget {
  const BluetoothPrinterSection({super.key});

  @override
  State<BluetoothPrinterSection> createState() =>
      _BluetoothPrinterSectionState();
}

class _BluetoothPrinterSectionState extends State<BluetoothPrinterSection> {
  BlePrinterInfo? _printer;
  final _found = <String, BlePrinterInfo>{};
  StreamSubscription<BlePrinterInfo>? _scan;
  Timer? _stopTimer;
  bool _testing = false;
  String? _message;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    BlePrinter.saved()
        .then((printer) {
          if (mounted) setState(() => _printer = printer);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _stopScan();
    super.dispose();
  }

  void _stopScan() {
    _stopTimer?.cancel();
    _stopTimer = null;
    unawaited(_scan?.cancel());
    _scan = null;
  }

  void _startScan() {
    _stopScan();
    setState(() {
      _found.clear();
      _message = null;
    });
    _scan = BlePrinter.scan().listen(
      (printer) {
        if (!mounted || _found.containsKey(printer.id)) return;
        setState(() => _found[printer.id] = printer);
      },
      onError: (Object _) {
        if (!mounted) return;
        _stopScan();
        setState(() {
          _ok = false;
          _message =
              'Bluetooth is off or not allowed. Turn it on and allow Bluetooth for this app in Settings, then try again.';
        });
      },
    );
    _stopTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted) return;
      _stopScan();
      setState(() {
        if (_found.isEmpty) {
          _ok = false;
          _message =
              'No printer found. Switch it on, keep it close, and make sure no computer is connected to it, then search again.';
        }
      });
    });
  }

  Future<void> _choose(BlePrinterInfo printer) async {
    _stopScan();
    await BlePrinter.save(printer);
    if (!mounted) return;
    setState(() {
      _printer = printer;
      _found.clear();
      _ok = true;
      _message = '${printer.name} chosen. Print a test receipt to check it.';
    });
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _message = null;
    });
    final result = await EpsonPrinter.printTest();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _ok = result.ok;
      _message = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final scanning = _scan != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bluetooth printer on this device',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: WpTokens.space1),
        Text(
          _printer == null
              ? 'No printer chosen yet. The NETUM printer shows up as "Printer001".'
              : 'Printing to ${_printer!.name}.',
          style: text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space3),
        Wrap(
          spacing: WpTokens.space2,
          runSpacing: WpTokens.space2,
          children: [
            WpButton(
              key: const ValueKey('find-printers'),
              label: scanning ? 'Searching…' : 'Find Bluetooth printers',
              icon: Icons.bluetooth_searching,
              onPressed: scanning ? null : _startScan,
            ),
            if (_printer != null)
              WpButton(
                label: _testing ? 'Printing…' : 'Print a test receipt',
                icon: Icons.print_outlined,
                variant: WpButtonVariant.secondary,
                onPressed: _testing ? null : _test,
              ),
            if (_printer != null)
              WpButton(
                label: 'Forget printer',
                variant: WpButtonVariant.ghost,
                onPressed: () async {
                  await BlePrinter.forget();
                  if (mounted) setState(() => _printer = null);
                },
              ),
          ],
        ),
        if (_found.isNotEmpty) ...[
          const SizedBox(height: WpTokens.space3),
          for (final printer in _found.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.print_outlined),
              title: Text(printer.name),
              subtitle: const Text('Tap to print to this printer'),
              onTap: () => _choose(printer),
            ),
        ],
        if (_message != null) ...[
          const SizedBox(height: WpTokens.space2),
          Text(
            _message!,
            style: text.bodyMedium?.copyWith(
              color: _ok ? colors.success : colors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
