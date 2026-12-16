import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';

bool? _ready;

/// Split cash + card bills need supabase/mixed-payments.sql; without it the
/// split would be saved as plain cash and the takings would be wrong.
Future<bool> splitPaymentsReady() async {
  if (!AppConfig.useSupabase) return true;
  if (_ready == true) return true;
  try {
    await Supabase.instance.client.from('orders').select('card_pence').limit(1);
    _ready = true;
  } on PostgrestException catch (error) {
    _ready = !error.message.contains('card_pence');
  } catch (_) {
    // Offline: let it through; the sync keeps the bill paid either way.
    return true;
  }
  return _ready!;
}
