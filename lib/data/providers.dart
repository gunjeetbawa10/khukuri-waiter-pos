import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/seed_repository.dart';
import 'package:waiter_pos/data/supabase_sync.dart';
import 'package:waiter_pos/data/venue_snapshot.dart';
import 'package:waiter_pos/models/staff.dart';

final seedRepositoryProvider = ChangeNotifierProvider<SeedRepository>((ref) {
  if (!AppConfig.useSupabase) return SeedRepository();
  return SeedRepository(
    snapshot: const VenueSnapshot(
      staff: [],
      tables: [],
      menu: [],
      orders: [],
      alcohol: [],
    ),
  );
});

final staffDirectoryProvider = FutureProvider<List<Staff>>((ref) async {
  if (!AppConfig.useSupabase) return ref.watch(venueProvider).staff;
  return fetchStaffDirectory(Supabase.instance.client);
});

final venueProvider = Provider<VenueSnapshot>((ref) {
  return ref.watch(seedRepositoryProvider).snapshot;
});

final sessionProvider = StateProvider<Staff?>((ref) => null);
