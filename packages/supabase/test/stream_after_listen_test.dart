import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late SupabaseClient supabase;

  setUp(() {
    final httpClient = MockSupabaseHttpClient()..stubTable('todos', rows: []);
    supabase = testSupabaseClient(
      httpClient: httpClient,
      realtimeTransport: MockRealtimeTransport().call,
    );
  });

  tearDown(() async {
    await supabase.removeAllChannels();
    await supabase.dispose();
  });

  test('order, limit and filters throw while the stream is listened to', () {
    final stream = supabase.from('todos').stream(primaryKey: ['id']);
    final subscription = stream.listen(null);
    addTearDown(subscription.cancel);

    expect(() => stream.order('priority'), throwsStateError);
    expect(() => stream.limit(1), throwsStateError);
    expect(() => stream.eq('id', 1), throwsStateError);
    expect(
      () => stream.not('id', PostgresChangeFilterType.eq, 1),
      throwsStateError,
    );
  });

  test('order, limit and filters can be set again after a cancel', () async {
    final stream = supabase.from('todos').stream(primaryKey: ['id']);
    await stream.listen(null).cancel();

    expect(stream.order('priority').limit(1), same(stream));
    expect(stream.eq('id', 1), same(stream));
  });
}
