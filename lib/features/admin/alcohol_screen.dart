import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/features/admin/barcode_scan_screen.dart';
import 'package:waiter_pos/features/admin/epson_printer_card.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_chip.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';
import 'package:waiter_pos/widgets/wp_text_field.dart';

class AlcoholStockScreen extends ConsumerStatefulWidget {
  const AlcoholStockScreen({super.key});

  @override
  ConsumerState<AlcoholStockScreen> createState() => _AlcoholStockScreenState();
}

class _AlcoholStockScreenState extends ConsumerState<AlcoholStockScreen> {
  final _barcode = TextEditingController();
  final _name = TextEditingController();
  final _bottles = TextEditingController();
  final _litres = TextEditingController();
  var _lowOnly = false;
  var _endOfDay = false;
  String? _error;

  @override
  void dispose() {
    _barcode.dispose();
    _name.dispose();
    _bottles.dispose();
    _litres.dispose();
    super.dispose();
  }

  void _applyBarcode(String raw) {
    final code = normalizeBarcode(raw);
    final menu = ref.read(venueProvider).menu;
    for (final item in menu) {
      if (item.stockBarcode == code) {
        _name.text = item.name;
        break;
      }
    }
    setState(() => _error = null);
  }

  void _useSample(BottleCatalogEntry entry) {
    _barcode.text = entry.barcode;
    _name.text = entry.name;
    setState(() => _error = null);
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScanScreen()),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    _barcode.text = normalizeBarcode(code);
    _applyBarcode(code);
  }

  BottleMath? get _preview {
    final bottles = parseBottles(_bottles.text);
    final millilitres = parseLitresToMillilitres(_litres.text);
    if (bottles == null || millilitres == null) return null;
    return BottleMath(bottles: bottles, totalMillilitres: millilitres);
  }

  void _save() {
    final barcode = normalizeBarcode(_barcode.text);
    final name = _name.text.trim();
    final bottles = parseBottles(_bottles.text);
    final millilitres = parseLitresToMillilitres(_litres.text);
    if (barcode.isEmpty) {
      setState(() => _error = 'Scan or type a barcode.');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Enter the bottle name.');
      return;
    }
    if (bottles == null) {
      setState(() => _error = 'Enter how many bottles, as a whole number.');
      return;
    }
    if (millilitres == null) {
      setState(() => _error = 'Enter how many litres are in this delivery.');
      return;
    }
    ref
        .read(seedRepositoryProvider)
        .receiveAlcohol(
          name: name,
          barcode: barcode,
          bottles: bottles,
          totalMillilitres: millilitres,
        );
    _bottles.clear();
    _litres.clear();
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final venue = ref.watch(venueProvider);
    final alcohol = venue.alcohol;
    final visible = _lowOnly
        ? alcohol.where((item) => item.isLow).toList()
        : alcohol;
    final preview = _preview;
    final previewMeasures = measuresForBarcode(venue.menu, _barcode.text);
    final day = endOfDaySheets(alcohol, venue.movements);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        WpTokens.space4,
        WpTokens.space5,
        WpTokens.space4,
        WpTokens.space8,
      ),
      children: [
        Text(
          'Alcohol stock',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: WpTokens.space2),
        Text(
          'Scan a bottle, then enter how many bottles and how many litres you bought. A glass on the floor comes off what is on hand. End of day shows what was sold and what is left in the store.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space5),
        const EpsonPrinterCard(),
        const SizedBox(height: WpTokens.space5),
        WpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Receive a delivery',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: WpTokens.space2),
              Text(
                'Pick a bottle, or scan the barcode.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: WpTokens.space3),
              Wrap(
                spacing: WpTokens.space2,
                runSpacing: WpTokens.space2,
                children: [
                  for (final entry in sampleBottles)
                    WpChip(label: entry.name, onTap: () => _useSample(entry)),
                ],
              ),
              const SizedBox(height: WpTokens.space4),
              WpTextField(
                label: 'Barcode',
                hint: 'Scan or type',
                controller: _barcode,
                fieldKey: const ValueKey('alcohol-barcode'),
                keyboardType: TextInputType.text,
                onChanged: _applyBarcode,
              ),
              const SizedBox(height: WpTokens.space3),
              WpButton(
                label: 'Scan bottle',
                icon: Icons.qr_code_scanner,
                variant: WpButtonVariant.secondary,
                expand: true,
                onPressed: _scan,
              ),
              const SizedBox(height: WpTokens.space3),
              WpTextField(
                label: 'Bottle name',
                hint: "Jack Daniel's",
                controller: _name,
                fieldKey: const ValueKey('alcohol-name'),
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: WpTokens.space3),
              WpTextField(
                label: 'Bottles',
                hint: '3',
                controller: _bottles,
                fieldKey: const ValueKey('alcohol-bottles'),
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: WpTokens.space3),
              WpTextField(
                label: 'Litres in this delivery',
                hint: '3',
                controller: _litres,
                fieldKey: const ValueKey('alcohol-litres'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
              if (preview != null) ...[
                const SizedBox(height: WpTokens.space4),
                _CalcBlock(lines: describeDelivery(preview, previewMeasures)),
              ],
              if (_error != null) ...[
                const SizedBox(height: WpTokens.space3),
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: WpTokens.space4),
              WpButton(label: 'Add to stock', expand: true, onPressed: _save),
            ],
          ),
        ),
        const SizedBox(height: WpTokens.space5),
        Row(
          children: [
            WpChip(
              label: 'Store stock',
              selected: !_endOfDay,
              onTap: () => setState(() => _endOfDay = false),
            ),
            const SizedBox(width: WpTokens.space2),
            WpChip(
              key: const ValueKey('end-of-day'),
              label: 'End of day',
              selected: _endOfDay,
              onTap: () => setState(() => _endOfDay = true),
            ),
            const Spacer(),
            if (!_endOfDay)
              WpChip(
                label: 'Low stock',
                selected: _lowOnly,
                onTap: () => setState(() => _lowOnly = !_lowOnly),
              ),
          ],
        ),
        const SizedBox(height: WpTokens.space3),
        if (_endOfDay && day.isEmpty)
          const WpEmptyState(
            icon: Icons.nightlight_outlined,
            title: 'Nothing sold yet',
            body:
                'Receive a delivery, then sell a glass from the floor. What is left in the store shows up here.',
          )
        else if (_endOfDay)
          for (final sheet in day) ...[
            _DayCard(sheet: sheet),
            const SizedBox(height: WpTokens.space3),
          ]
        else if (visible.isEmpty)
          const WpEmptyState(
            icon: Icons.liquor_outlined,
            title: 'Nothing to show',
            body: 'Receive a delivery, or turn off the low-stock filter.',
          )
        else
          for (final item in visible) ...[
            _StockCard(
              stock: item,
              measures: measuresForBarcode(venue.menu, item.barcode),
            ),
            const SizedBox(height: WpTokens.space3),
          ],
      ],
    );
  }
}

class _CalcBlock extends StatelessWidget {
  const _CalcBlock({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceOverlay,
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(WpTokens.space3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  line,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.sheet});

  final DaySheet sheet;

  @override
  Widget build(BuildContext context) {
    return WpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sheet.name,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space3),
          for (final line in sheet.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(line, style: Theme.of(context).textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.stock, required this.measures});

  final AlcoholStock stock;
  final List<ServeMeasure> measures;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return WpCard(
      accented: stock.isLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stock.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (stock.isLow)
                Text(
                  'Low',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: WpTokens.space1),
          Text(
            stock.barcode,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: WpTokens.space3),
          for (final line in stockSummary(stock, measures))
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(line, style: Theme.of(context).textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}
