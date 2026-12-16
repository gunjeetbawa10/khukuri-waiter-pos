import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';

class PrinterEndpoint {
  const PrinterEndpoint(this.host, this.port);

  final String host;
  final int port;

  String get stored => port == 9100 ? host : '$host:$port';
}

class PrinterAddress {
  static String memory = const String.fromEnvironment('EPSON_PRINTER_HOST');

  static PrinterEndpoint? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains(' ')) return null;
    final parts = trimmed.split(':');
    if (parts.length == 1) {
      if (parts.single.isEmpty) return null;
      return PrinterEndpoint(parts.single, 9100);
    }
    if (parts.length != 2) return null;
    final port = int.tryParse(parts[1]);
    if (parts[0].isEmpty || port == null || port < 1 || port > 65535)
      return null;
    return PrinterEndpoint(parts[0], port);
  }

  static Future<String> load() async {
    if (AppConfig.useSupabase) {
      try {
        final row = await Supabase.instance.client
            .from('venue_settings')
            .select('printer_host')
            .eq('id', 'khukuri')
            .maybeSingle();
        final remote = (row?['printer_host'] as String?)?.trim() ?? '';
        if (remote.isNotEmpty) {
          memory = remote;
          return remote;
        }
      } catch (_) {
        // The printer row is optional until the SQL has been run.
      }
    }
    return memory.trim();
  }

  /// Returns an error message, or null when the address is kept.
  static Future<String?> save(String raw) async {
    final endpoint = parse(raw);
    if (endpoint == null) {
      return 'Enter the printer IP address, for example 192.168.0.50.';
    }
    memory = endpoint.stored;
    if (!AppConfig.useSupabase) return null;
    try {
      await Supabase.instance.client
          .from('venue_settings')
          .update({'printer_host': endpoint.stored})
          .eq('id', 'khukuri');
      return null;
    } catch (_) {
      return 'Saved on this phone. Run the printer SQL in Supabase so the other phones can use it.';
    }
  }
}
