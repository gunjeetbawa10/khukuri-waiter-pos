import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/seed_repository.dart';
import 'package:waiter_pos/data/supabase_sync.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/models/venue_table.dart';

/// Opens a takeaway ticket and returns its table id. A free takeaway ticket
/// is reused; otherwise "Takeaway N" is created, the same way the dashboard
/// does it, so both stay in step.
Future<String> openTakeaway(SeedRepository repo) async {
  final free = repo.snapshot.tables
      .where((table) => table.isTakeaway && table.status == TableStatus.empty)
      .firstOrNull;
  if (free != null) return free.id;

  if (!AppConfig.useSupabase) {
    final count =
        repo.snapshot.tables.where((table) => table.isTakeaway).length + 1;
    final number = 9000 + count;
    final table = VenueTable(
      id: 'takeaway-$number',
      number: number,
      label: 'Takeaway $count',
      sortOrder: number,
      seats: 1,
      status: TableStatus.empty,
    );
    repo.adoptTable(table);
    return table.id;
  }

  final client = Supabase.instance.client;
  final rows = await client.from('venue_tables').select('*');
  final existing = rows
      .where(
        (row) =>
            '${row['id']}'.startsWith('takeaway-') &&
            row['status'] == 'empty' &&
            row['hidden'] != true,
      )
      .firstOrNull;
  if (existing != null) {
    repo.adoptTable(tableFromRow(existing));
    return '${existing['id']}';
  }

  final taken = {for (final row in rows) row['number']};
  var number = 9001;
  while (taken.contains(number)) {
    number += 1;
  }
  final count =
      rows.where((row) => '${row['id']}'.startsWith('takeaway-')).length + 1;
  try {
    final created = await client.from('venue_tables').insert({
      'id': 'takeaway-$number',
      'number': number,
      'label': 'Takeaway $count',
      'sort_order': number,
      'seats': 1,
      'status': 'empty',
      'waiter_id': null,
    }).select();
    if (created.isEmpty) throw StateError('refused');
    final table = tableFromRow(created.first);
    repo.adoptTable(table);
    return table.id;
  } on PostgrestException catch (error) {
    if (error.code == '23505') {
      throw StateError(
        'That takeaway was just opened on another device. Try again.',
      );
    }
    throw StateError(
      'The database refused the takeaway. Run supabase/staff-floor-menu.sql in the Supabase SQL editor.',
    );
  } on StateError {
    throw StateError(
      'The database refused the takeaway. Run supabase/staff-floor-menu.sql in the Supabase SQL editor.',
    );
  }
}
