import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';

final paymentSandboxProvider = StateProvider<bool>((ref) => false);

class PaymentSandbox {
  static bool memory = false;

  static String reference() =>
      'sandbox-${DateTime.now().millisecondsSinceEpoch}';

  static Future<bool> load() async {
    if (AppConfig.useSupabase) {
      try {
        final row = await Supabase.instance.client
            .from('venue_settings')
            .select('sumup_sandbox')
            .eq('id', 'khukuri')
            .maybeSingle();
        memory = row?['sumup_sandbox'] == true;
      } catch (_) {
        // The column is optional until the sandbox SQL has been run.
      }
    }
    return memory;
  }

  /// Returns an error message, or null when the switch is kept.
  static Future<String?> save(bool on) async {
    memory = on;
    if (!AppConfig.useSupabase) return null;
    try {
      await Supabase.instance.client
          .from('venue_settings')
          .update({'sumup_sandbox': on})
          .eq('id', 'khukuri');
      return null;
    } catch (_) {
      return 'Saved on this phone. Run the sandbox SQL in Supabase so the other phones use it too.';
    }
  }
}
