import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/supabase_sync.dart';
import 'package:waiter_pos/models/staff.dart';
import 'package:waiter_pos/printing/ble_printer.dart';

/// Keeps staff signed in across app restarts until they have been idle for
/// [idleLimit].
class SessionStore {
  static const idleLimit = Duration(hours: 1);

  static const _staffKey = 'session_staff_id';
  static const _activeKey = 'session_last_active';

  static DateTime _lastActive = DateTime.now();
  static DateTime _lastSaved = DateTime.fromMillisecondsSinceEpoch(0);

  static bool get idleTooLong =>
      DateTime.now().difference(_lastActive) > idleLimit;

  static Future<void> remember(String staffId) async {
    _lastActive = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_staffKey, staffId);
      await prefs.setInt(_activeKey, _lastActive.millisecondsSinceEpoch);
      _lastSaved = _lastActive;
    } catch (_) {
      // Without storage the session simply ends when the app closes.
    }
  }

  /// Called on every tap; written to storage at most every 30 seconds.
  static void touch() {
    _lastActive = DateTime.now();
    if (_lastActive.difference(_lastSaved) < const Duration(seconds: 30)) {
      return;
    }
    _lastSaved = _lastActive;
    SharedPreferences.getInstance()
        .then(
          (prefs) =>
              prefs.setInt(_activeKey, _lastActive.millisecondsSinceEpoch),
        )
        .catchError((Object _) => false);
  }

  /// The staff id to sign back in, if they were active within the last hour.
  static Future<String?> restorable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_staffKey);
      final active = prefs.getInt(_activeKey);
      if (id == null || active == null) return null;
      final last = DateTime.fromMillisecondsSinceEpoch(active);
      if (DateTime.now().difference(last) > idleLimit) {
        await clear();
        return null;
      }
      _lastActive = DateTime.now();
      return id;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_staffKey);
      await prefs.remove(_activeKey);
    } catch (_) {}
  }
}

/// Loads the live floor for a signed-in Supabase user and starts syncing.
Future<Staff> openVenue(WidgetRef ref, Staff staff) async {
  final client = Supabase.instance.client;
  final snapshot = await fetchVenue(client);
  final repo = ref.read(seedRepositoryProvider);
  repo.replaceSnapshot(snapshot);
  final remote = SupabaseVenueSync(client)..markSynced(snapshot);
  repo.sync = remote;
  remote.listen(
    (next, revision) => repo.replaceSnapshot(next, ifRevision: revision),
    () => repo.revision,
    () => repo.snapshot,
  );
  final signedIn = snapshot.staffById(staff.id) ?? staff;
  ref.read(sessionProvider.notifier).state = signedIn;
  await SessionStore.remember(signedIn.id);
  BlePrinter.warmUp();
  return signedIn;
}

/// Signs back in after an app restart if the Supabase login is still valid
/// and the last activity was within the hour.
Future<Staff?> resumeSession(WidgetRef ref) async {
  if (!AppConfig.useSupabase) return null;
  final client = Supabase.instance.client;
  if (client.auth.currentSession == null) return null;
  final staffId = await SessionStore.restorable();
  if (staffId == null) return null;
  try {
    final directory = await fetchStaffDirectory(client);
    final staff = directory.where((member) => member.id == staffId).firstOrNull;
    if (staff == null) return null;
    return await openVenue(ref, staff);
  } catch (_) {
    return null;
  }
}

Future<void> signOut(WidgetRef ref) async {
  final repo = ref.read(seedRepositoryProvider);
  final sync = repo.sync;
  repo.sync = null;
  ref.read(sessionProvider.notifier).state = null;
  await SessionStore.clear();
  if (sync is SupabaseVenueSync) {
    await sync.stop();
  }
  if (AppConfig.useSupabase) {
    await Supabase.instance.client.auth.signOut();
  }
}
