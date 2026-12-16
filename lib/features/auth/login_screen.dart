import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/session.dart';
import 'package:waiter_pos/data/supabase_sync.dart';
import 'package:waiter_pos/models/staff.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/brand_mark.dart';
import 'package:waiter_pos/widgets/demo_banner.dart';
import 'package:waiter_pos/widgets/wp_card.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  Staff? _selected;
  String _pin = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    resumeSession(ref).then((staff) {
      if (staff == null || !mounted) return;
      context.go(staff.isAdmin ? '/admin/stock' : '/floor');
    });
  }

  void _select(Staff staff) {
    setState(() {
      _selected = staff;
      _pin = '';
      _error = null;
    });
  }

  void _appendDigit(String digit) {
    if (_pin.length >= 4) return;
    final next = '$_pin$digit';
    setState(() {
      _pin = next;
      _error = null;
    });
    if (next.length == 4) {
      _submit(next);
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _submit(String pin) async {
    final staff = _selected;
    if (staff == null) return;
    if (AppConfig.useSupabase) {
      try {
        final client = Supabase.instance.client;
        await signInWithPin(client, staff, pin);
        await openVenue(ref, staff);
        if (!mounted) return;
        context.go(staff.isAdmin ? '/admin/stock' : '/floor');
      } on AuthException {
        if (!mounted) return;
        setState(() {
          _error = 'Wrong PIN for ${staff.name}.';
          _pin = '';
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _error = 'Could not open the floor. $error';
          _pin = '';
        });
      }
      return;
    }
    if (pin != staff.pin) {
      setState(() {
        _error = 'Wrong PIN for ${staff.name}.';
        _pin = '';
      });
      return;
    }
    ref.read(sessionProvider.notifier).state = staff;
    await SessionStore.remember(staff.id);
    if (!mounted) return;
    context.go(staff.isAdmin ? '/admin/stock' : '/floor');
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final directory = AppConfig.useSupabase
        ? ref.watch(staffDirectoryProvider)
        : null;
    final staff = directory != null
        ? directory.valueOrNull ?? const <Staff>[]
        : ref.watch(venueProvider).staff;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          const DemoBanner(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 840;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    WpTokens.space5,
                    WpTokens.space6,
                    WpTokens.space5,
                    WpTokens.space8,
                  ),
                  children: [
                    const BrandMark(),
                    const SizedBox(height: WpTokens.space6),
                    Text(
                      "Who's on shift?",
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700, height: 1.1),
                    ),
                    const SizedBox(height: WpTokens.space2),
                    Text(
                      directory?.isLoading == true
                          ? 'Loading the shift from the bar…'
                          : directory?.hasError == true
                          ? 'The staff list did not load. Check the Supabase URL and anon key, then restart the app.'
                          : 'Waiters share one login. Pick Manoj, then enter the PIN.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: WpTokens.space5),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _StaffList(
                              staff: staff,
                              selected: _selected,
                              onSelect: _select,
                            ),
                          ),
                          const SizedBox(width: WpTokens.space5),
                          SizedBox(
                            width: 360,
                            child: _PinPanel(
                              staff: _selected,
                              pin: _pin,
                              error: _error,
                              onDigit: _appendDigit,
                              onBackspace: _backspace,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _StaffList(
                        staff: staff,
                        selected: _selected,
                        onSelect: _select,
                      ),
                      const SizedBox(height: WpTokens.space5),
                      _PinPanel(
                        staff: _selected,
                        pin: _pin,
                        error: _error,
                        onDigit: _appendDigit,
                        onBackspace: _backspace,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffList extends StatelessWidget {
  const _StaffList({
    required this.staff,
    required this.selected,
    required this.onSelect,
  });

  final List<Staff> staff;
  final Staff? selected;
  final ValueChanged<Staff> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final member in staff) ...[
          _StaffCard(
            staff: member,
            selected: selected?.id == member.id,
            onTap: () => onSelect(member),
          ),
          const SizedBox(height: WpTokens.space3),
        ],
      ],
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.selected,
    required this.onTap,
  });

  final Staff staff;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return WpCard(
      accented: selected,
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: selected ? colors.primary : colors.surfaceOverlay,
            foregroundColor: selected
                ? colors.primaryForeground
                : colors.textPrimary,
            child: Text(
              staff.initials,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: WpTokens.space4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  staff.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  staff.role == StaffRole.admin ? 'Admin' : 'Waiter',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          Icon(
            selected ? Icons.check_circle : Icons.circle_outlined,
            color: selected ? colors.primary : colors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _PinPanel extends StatelessWidget {
  const _PinPanel({
    required this.staff,
    required this.pin,
    required this.error,
    required this.onDigit,
    required this.onBackspace,
  });

  final Staff? staff;
  final String pin;
  final String? error;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final enabled = staff != null;

    return WpCard(
      child: Column(
        children: [
          Text(
            staff == null ? 'Select a waiter' : staff!.name,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < pin.length
                        ? colors.primary
                        : colors.surfaceOverlay,
                    border: Border.all(color: colors.borderStrong),
                  ),
                ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: WpTokens.space3),
            Text(
              error!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: WpTokens.space5),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: WpTokens.space2,
            crossAxisSpacing: WpTokens.space2,
            childAspectRatio: 1.6,
            children: [
              for (final digit in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                _PinKey(
                  label: digit,
                  enabled: enabled,
                  onPressed: () => onDigit(digit),
                ),
              const SizedBox.shrink(),
              _PinKey(
                label: '0',
                enabled: enabled,
                onPressed: () => onDigit('0'),
              ),
              _PinKey(label: '⌫', enabled: enabled, onPressed: onBackspace),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Material(
      color: colors.surfaceOverlay,
      borderRadius: BorderRadius.circular(WpTokens.radiusMd),
      child: InkWell(
        key: ValueKey('pin-$label'),
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed();
              }
            : null,
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: enabled ? colors.textPrimary : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
