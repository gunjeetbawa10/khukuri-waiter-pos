import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';

/// True when this iPad should print. False when the bar computer, or another
/// iPad, already claimed this bill. Null when the database claim is not installed.
Future<bool?> claimSlip({
  required String orderId,
  required String kind,
  required String key,
  required String printedBy,
  bool force = false,
}) async {
  if (!AppConfig.useSupabase) return true;
  try {
    final data = await Supabase.instance.client.rpc<dynamic>(
      'claim_print',
      params: {
        'p_order_id': orderId,
        'p_kind': kind,
        'p_key': key,
        'p_name': printedBy,
        'p_force': force,
      },
    );
    return data == true;
  } on PostgrestException catch (error) {
    if (error.code == 'PGRST202' || error.message.contains('claim_print')) {
      return null;
    }
    return null;
  } catch (_) {
    return null;
  }
}

Future<void> releaseSlip({
  required String orderId,
  required String kind,
  required String key,
}) async {
  if (!AppConfig.useSupabase) return;
  try {
    await Supabase.instance.client.rpc<dynamic>(
      'release_print',
      params: {'p_order_id': orderId, 'p_kind': kind, 'p_key': key},
    );
  } catch (_) {
    // The next tap can print if this release did not land.
  }
}
