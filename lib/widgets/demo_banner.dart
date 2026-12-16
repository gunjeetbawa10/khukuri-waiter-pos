import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/payment_sandbox.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

class DemoBanner extends ConsumerStatefulWidget {
  const DemoBanner({super.key});

  @override
  ConsumerState<DemoBanner> createState() => _DemoBannerState();
}

class _DemoBannerState extends ConsumerState<DemoBanner> {
  @override
  void initState() {
    super.initState();
    PaymentSandbox.load().then((on) {
      if (!mounted) return;
      if (ref.read(paymentSandboxProvider) == on) return;
      ref.read(paymentSandboxProvider.notifier).state = on;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final sandbox = ref.watch(paymentSandboxProvider);
    if (AppConfig.useSupabase && !sandbox) return const SizedBox.shrink();
    final message = sandbox
        ? 'Sandbox is on. Test payments are not charged. The table is still marked paid.'
        : AppConfig.useSupabase
        ? 'Card payments go through the SumUp reader. Menu, floor, and stock are saved in Supabase.'
        : 'Demo mode — no live payments, data resets on restart.';
    return Material(
      color: colors.warning,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WpTokens.space4,
            vertical: WpTokens.space2,
          ),
          child: Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 18,
                color: colors.primaryForeground,
              ),
              const SizedBox(width: WpTokens.space2),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.primaryForeground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
