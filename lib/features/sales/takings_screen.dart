import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/takings.dart';
import 'package:waiter_pos/printing/epson_printer.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_chip.dart';

/// Today's, this week's and this month's cash and card, for the tally.
class TakingsScreen extends ConsumerStatefulWidget {
  const TakingsScreen({super.key});

  @override
  ConsumerState<TakingsScreen> createState() => _TakingsScreenState();
}

class _TakingsScreenState extends ConsumerState<TakingsScreen> {
  var _period = TakingsPeriod.today;
  Takings? _takings;
  String? _error;
  bool _loading = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final period = _period;
      final takings = AppConfig.useSupabase
          ? await fetchTakings(Supabase.instance.client, period)
          : takingsFromOrders(
              ref.read(seedRepositoryProvider).snapshot.orders,
              period,
            );
      if (!mounted || period != _period) return;
      setState(() => _takings = takings);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not load the takings. $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _print() async {
    final takings = _takings;
    if (takings == null) return;
    setState(() => _printing = true);
    final result = await EpsonPrinter.printTakings(takings);
    if (!mounted) return;
    setState(() => _printing = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result.message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final takings = _takings;

    return ListView(
      padding: const EdgeInsets.all(WpTokens.space5),
      children: [
        Text(
          'Takings',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: WpTokens.space2),
        Text(
          'Paid bills split into cash and card. Print it at the end of the day to tally the till and the SumUp machine.',
          style: text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space4),
        Wrap(
          spacing: WpTokens.space2,
          runSpacing: WpTokens.space2,
          children: [
            for (final (period, label) in const [
              (TakingsPeriod.today, 'Today'),
              (TakingsPeriod.week, 'This week'),
              (TakingsPeriod.month, 'This month'),
            ])
              WpChip(
                label: label,
                selected: _period == period,
                onTap: () {
                  if (_period == period) return;
                  setState(() {
                    _period = period;
                    _takings = null;
                  });
                  _load();
                },
              ),
          ],
        ),
        const SizedBox(height: WpTokens.space4),
        if (_error != null)
          Text(
            _error!,
            style: text.bodyMedium?.copyWith(
              color: colors.danger,
              fontWeight: FontWeight.w600,
            ),
          )
        else if (takings == null)
          const Padding(
            padding: EdgeInsets.all(WpTokens.space5),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          Text(
            takings.label,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space3),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final sales = [
                _Stat(
                  label: 'Sales (drinks)',
                  value: formatPence(takings.totalPence),
                  detail:
                      '${takings.bills} ${takings.bills == 1 ? 'bill' : 'bills'}',
                ),
                _Stat(
                  label: 'Cash sales',
                  value: formatPence(takings.cashPence),
                  detail:
                      '${takings.cashBills} ${takings.cashBills == 1 ? 'bill' : 'bills'}',
                ),
                _Stat(
                  label: 'Card sales',
                  value: formatPence(takings.cardPence),
                  detail:
                      '${takings.cardBills} ${takings.cardBills == 1 ? 'bill' : 'bills'}',
                ),
              ];
              final money = [
                _Stat(
                  label: 'Tips',
                  value: formatPence(takings.tipsPence),
                  detail:
                      'Cash ${formatPence(takings.cashTipsPence)} · Card ${formatPence(takings.cardTipsPence)}',
                ),
                _Stat(
                  label: 'In the till (cash)',
                  value: formatPence(takings.cashInTillPence),
                  detail: 'Cash sales + cash tips',
                ),
                _Stat(
                  label: 'On SumUp (card)',
                  value: formatPence(takings.cardOnSumUpPence),
                  detail: 'Card sales + card tips',
                ),
              ];
              Widget row(List<Widget> cards) {
                if (!wide) {
                  return Column(
                    children: [
                      for (final card in cards) ...[
                        card,
                        const SizedBox(height: WpTokens.space3),
                      ],
                    ],
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: WpTokens.space3),
                  child: Row(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(width: WpTokens.space3),
                        Expanded(child: cards[i]),
                      ],
                    ],
                  ),
                );
              }

              return Column(children: [row(sales), row(money)]);
            },
          ),
          Text(
            'Total taken ${formatPence(takings.takenPence)} (sales + tips).',
            key: const ValueKey('takings-taken'),
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (takings.splitBills > 0) ...[
            const SizedBox(height: WpTokens.space2),
            Text(
              '${takings.splitBills} split ${takings.splitBills == 1 ? 'bill is' : 'bills are'} counted in both cash and card.',
              style: text.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
        ],
        const SizedBox(height: WpTokens.space5),
        Wrap(
          spacing: WpTokens.space2,
          runSpacing: WpTokens.space2,
          children: [
            WpButton(
              key: const ValueKey('print-takings'),
              label: _printing ? 'Printing…' : 'Print summary',
              icon: Icons.print_outlined,
              onPressed: takings == null || _printing ? null : _print,
            ),
            WpButton(
              label: _loading ? 'Refreshing…' : 'Refresh',
              icon: Icons.refresh,
              variant: WpButtonVariant.secondary,
              onPressed: _loading ? null : _load,
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    return WpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: WpTokens.space1),
          Text(
            value,
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            detail,
            style: text.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
