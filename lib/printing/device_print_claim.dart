import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Tells the bar computer, which may also be watching for new bills, that this
/// iPad is printing the receipt. The channel has to be joined first: a broadcast
/// sent before that never arrives, and the bar computer prints a second copy.
class DevicePrintClaim {
  static RealtimeChannel? _channel;
  static Future<void>? _joined;

  static Future<void> tell(
    String orderId,
    String kind, {
    bool failed = false,
  }) async {
    try {
      final client = Supabase.instance.client;
      final channel = _channel ??= client.channel(
        'receipt-printer',
        opts: const RealtimeChannelConfig(self: true),
      );
      _joined ??= _join(channel);
      await _joined!.timeout(const Duration(seconds: 4));
      await channel.sendBroadcastMessage(
        event: failed ? 'device-print-failed' : 'device-printed',
        payload: {'orderId': orderId, 'kind': kind},
      );
    } catch (_) {
      _joined = null;
      // The database claim still stops a second copy once receipt-details.sql is applied.
    }
  }

  static Future<void> _join(RealtimeChannel channel) {
    final ready = Completer<void>();
    channel.subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed && !ready.isCompleted) {
        ready.complete();
      } else if ((status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) &&
          !ready.isCompleted) {
        ready.completeError(StateError('The printer channel did not open.'));
      }
    });
    return ready.future;
  }
}
