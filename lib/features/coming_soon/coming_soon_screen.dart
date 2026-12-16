import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';

class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(WpTokens.space5),
      children: [
        WpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: WpTokens.space2),
              Text(
                body,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: WpTokens.space5),
              WpButton(
                label: 'Back to Design System',
                onPressed: () => context.go('/gallery'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
