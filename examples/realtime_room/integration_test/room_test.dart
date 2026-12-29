import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:realtime_room_example/main.dart';
import 'package:realtime_room_example/room_repository.dart';
import 'package:realtime_room_example/supabase_schema.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

/// End-to-end test that drives the real app widgets against the local Supabase
/// stack, exercising all three realtime features through the UI: Postgres
/// Changes (a message round-tripping through the database), Presence (the
/// online roster) and Broadcast (the typing indicator).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
  });

  tearDownAll(() async {
    await Supabase.instance.dispose();
  });

  tearDown(() async {
    await Supabase.instance.client
        .table(Messages.table)
        .delete()
        .where(Messages.username.inFilter(['alice', 'bob']));
  });

  testWidgets('joins, chats and sees other users live', (tester) async {
    await tester.pumpWidget(const RealtimeRoomApp());

    await tester.enterText(find.byType(TextField), 'alice');
    await tester.tap(find.text('Join room'));
    await tester.pumpAndSettle();

    await _pumpUntilGone(tester, find.byType(CircularProgressIndicator));

    await _pumpUntil(tester, find.widgetWithText(Chip, 'alice'));

    await tester.enterText(
      find.widgetWithText(TextField, 'Message'),
      'hello from alice',
    );
    await tester.tap(find.byIcon(Icons.send));
    await _pumpUntil(tester, find.text('hello from alice'));

    final bobClient = SupabaseClient(
      supabaseUrl,
      supabasePublishableKey,
      authOptions: AuthClientOptions(asyncStorage: MemoryAuthAsyncStorage()),
    );
    addTearDown(bobClient.dispose);
    final bobRepository = RoomRepository(bobClient);
    final bob = bobRepository.joinRoom(username: 'bob');
    addTearDown(bob.dispose);
    await bob.subscribe();

    await _pumpUntil(tester, find.widgetWithText(Chip, 'bob'));

    await bob.sendTyping();
    await _pumpUntil(tester, find.textContaining('bob is typing'));

    await bobRepository.sendMessage(username: 'bob', content: 'hi alice');
    await _pumpUntil(tester, find.text('hi alice'));

    final aliceMessage = find.ancestor(
      of: find.text('hello from alice'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(
        of: aliceMessage,
        matching: find.byIcon(Icons.delete_outline),
      ),
    );
    await _pumpUntilGone(tester, find.text('hello from alice'));
  });
}

/// Pumps frames until [finder] matches at least one widget or [timeout]
/// elapses.
///
/// Realtime updates arrive asynchronously over the network, so the UI can't be
/// settled with `pumpAndSettle`; this polls the widget tree instead.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out waiting for: $finder');
}

/// The inverse of [_pumpUntil]: pumps until [finder] matches nothing.
Future<void> _pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) return;
  }
  fail('Timed out waiting for it to disappear: $finder');
}
