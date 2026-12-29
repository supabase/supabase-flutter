// ignore_for_file: avoid_print

import 'dart:typed_data';

import 'package:supabase/supabase.dart';

import 'supabase_schema.g.dart';

/// Queries, writes and listens to the `countries` table, then uploads and
/// downloads a file from Storage.
Future<void> exampleUsage(SupabaseClient supabase) async {
  final realtimeChannel = supabase.channel('my_channel');
  realtimeChannel.onTableChanges(Countries.table).listen((change) {
    switch (change) {
      case TypedPostgresInsert(:final newRow):
        print('inserted: ${newRow.name}');
      case TypedPostgresUpdate(:final newRow):
        print('updated: ${newRow.name}');
      case TypedPostgresDelete(:final oldRow):
        print('deleted: ${oldRow.read(Countries.id)}');
    }
  });
  final subscribed = realtimeChannel.onStatusChange.firstWhere(
    (change) => change.status == RealtimeSubscribeStatus.subscribed,
  );
  realtimeChannel.subscribe();
  await subscribed;

  final streamSubscription = supabase
      .table(Countries.table)
      .stream(primaryKey: [Countries.id])
      .order(Countries.name)
      .limit(10)
      .listen((snapshot) {
        print('snapshot: ${snapshot.map((country) => country.name)}');
      });

  final countries = await supabase
      .table(Countries.table)
      .select()
      .order(Countries.name);
  print(countries.map((country) => country.name));

  await supabase
      .table(Countries.table)
      .insert(CountriesInsert(name: 'Singapore'));

  await supabase
      .table(Countries.table)
      .update(CountriesUpdate(name: 'Singapore'))
      .where(Countries.id.eq(1));

  await supabase.table(Countries.table).delete().where(Countries.id.eq(1));

  final content = "my file content";
  final storageResponse = await supabase.storage
      .from('public')
      .uploadBinary('example.txt', Uint8List.fromList(content.codeUnits));
  print('upload response : $storageResponse');

  final urlResponse = await supabase.storage
      .from('public')
      .createSignedUrl('example.txt', 60);
  print('download url : $urlResponse');

  final fileResponse = await supabase.storage
      .from('public')
      .download('example.txt');
  print('downloaded file : ${String.fromCharCodes(fileResponse)}');

  final deleteFileResponse = await supabase.storage.from('public').remove([
    'example.txt',
  ]);
  print('deleted file id : ${deleteFileResponse.first.id}');

  await streamSubscription.cancel();
  await supabase.removeChannel(realtimeChannel);
}
