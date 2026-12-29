import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_auth/src/auth_constants.dart';
import 'package:supabase_auth/src/helper.dart';
import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:http/http.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

import 'utils.dart';

/// Records the code verifier each `/token` exchange submits and answers with a
/// session, so a test can assert which flow's verifier was used.
class PKCETokenMockClient extends BaseClient {
  final submittedCodeVerifiers = <String>[];

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    if (request is Request &&
        request.url.queryParameters['grant_type'] == 'pkce') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      submittedCodeVerifiers.add(body['code_verifier'] as String);
    }

    return StreamedResponse(
      Stream.value(
        utf8.encode(
          jsonEncode({
            'access_token': 'my-access-token',
            'token_type': 'bearer',
            'expires_in': 3600,
            'refresh_token': 'my-refresh-token',
            'user': {
              'id': userId1,
              'aud': '',
              'role': '',
              'email': email1,
              'app_metadata': <String, dynamic>{},
              'user_metadata': <String, dynamic>{},
              'created_at': '2023-04-01T09:38:59.784028Z',
              'updated_at': '2023-04-01T09:38:59.908816Z',
            },
          }),
        ),
      ),
      200,
      request: request,
    );
  }
}

/// Records the `redirect_to` of the last request, which the auth server takes
/// as a query parameter.
class RedirectRecordingMockClient extends BaseClient {
  String? lastRedirectTo;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    lastRedirectTo = request.url.queryParameters['redirect_to'];
    return StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(<String, dynamic>{}))),
      200,
      request: request,
    );
  }
}

/// Delays every operation so overlapping calls into [PKCEVerifierStore] are
/// forced to interleave rather than happening to complete in call order.
class SlowAsyncStorage extends AuthAsyncStorage {
  final _items = <String, String>{};

  Future<void> get _delay => Future.delayed(Duration.zero);

  @override
  Future<String?> getItem(String key) async {
    await _delay;
    return _items[key];
  }

  @override
  Future<void> setItem(String key, String value) async {
    await _delay;
    _items[key] = value;
  }

  @override
  Future<void> removeItem(String key) async {
    await _delay;
    _items.remove(key);
  }
}

void main() {
  const storageKey = 'sb-test-auth-token';
  const legacyKey = '$storageKey-code-verifier';
  const indexKey = '$storageKey-flows-code-verifier';

  String slotKey(String flowId) => '$storageKey-flow-$flowId-code-verifier';

  const legacyPrefixKey = '${AuthConstants.legacyStorageKey}-code-verifier';
  const legacyPrefixIndexKey =
      '${AuthConstants.legacyStorageKey}-flows-code-verifier';

  String legacyPrefixSlotKey(String flowId) =>
      '${AuthConstants.legacyStorageKey}-flow-$flowId-code-verifier';

  group('PKCEVerifierStore', () {
    late TestAsyncStorage storage;
    late PKCEVerifierStore store;

    setUp(() {
      storage = TestAsyncStorage();
      store = PKCEVerifierStore(storage, storageKey: storageKey);
    });

    test('reads the records of the prefix used before', () async {
      await storage.setItem(legacyPrefixIndexKey, '["flow-old"]');
      await storage.setItem(legacyPrefixSlotKey('flow-old'), 'verifier-old');

      expect(await store.newestVerifier(), 'verifier-old');
      expect(await store.verifierOf('flow-old'), 'verifier-old');
    });

    test('lists the pending flows newest first', () async {
      await storage.setItem(legacyPrefixKey, 'verifier-mirrored');
      await storage.setItem(legacyPrefixIndexKey, '["flow-old"]');
      await storage.setItem(legacyPrefixSlotKey('flow-old'), 'verifier-old');
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');
      await store.store(flowId: 'flow-two', verifier: 'verifier-two');

      final flows = await store.pending();

      expect(flows.map((flow) => flow.verifier), [
        'verifier-two',
        'verifier-one',
        'verifier-old',
        'verifier-mirrored',
      ]);
    });

    test('lists a verifier mirrored by an earlier version once', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');
      await storage.setItem(legacyKey, 'verifier-one');

      expect((await store.pending()).map((flow) => flow.verifier), [
        'verifier-one',
      ]);
    });

    test('no longer mirrors the newest flow under the legacy key', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');

      expect(await storage.getItem(legacyKey), isNull);
    });

    test('stores the purpose and start time of a flow', () async {
      final startedAt = DateTime.utc(2026, 12, 7, 12);
      await withClock(
        Clock.fixed(startedAt),
        () => store.store(
          flowId: 'flow-one',
          verifier: 'verifier-one',
          purpose: AuthRedirectType.passwordRecovery,
        ),
      );

      final flow = await withClock(
        Clock.fixed(startedAt),
        () => store.retrieve('flow-one'),
      );

      expect(flow?.verifier, 'verifier-one');
      expect(flow?.purpose, AuthRedirectType.passwordRecovery);
      expect(flow?.startedAt, startedAt);
    });

    test(
      'reads the purpose of a record written by an earlier version',
      () async {
        await storage.setItem(
          indexKey,
          '["flow-recovery","flow-change","flow-link","flow-sign-in"]',
        );
        await storage.setItem(
          slotKey('flow-recovery'),
          'verifier-recovery/passwordRecovery',
        );
        await storage.setItem(
          slotKey('flow-change'),
          'verifier-change/userUpdated',
        );
        await storage.setItem(
          slotKey('flow-link'),
          'verifier-link/link_identity',
        );
        await storage.setItem(slotKey('flow-sign-in'), 'verifier-sign-in');

        final flows = await store.pending();

        expect(flows.map((flow) => (flow.verifier, flow.purpose)), [
          ('verifier-sign-in', AuthRedirectType.signIn),
          ('verifier-link', AuthRedirectType.linkIdentity),
          ('verifier-change', AuthRedirectType.emailChange),
          ('verifier-recovery', AuthRedirectType.passwordRecovery),
        ]);
      },
    );

    test('expires a record written by an earlier version an hour after it '
        'was first read', () async {
      final firstRead = DateTime.utc(2026, 12, 7, 12);
      await storage.setItem(indexKey, '["flow-one"]');
      await storage.setItem(slotKey('flow-one'), 'verifier-one');
      await storage.setItem(legacyKey, 'verifier-mirrored');

      final flows = await withClock(Clock.fixed(firstRead), store.pending);
      expect(flows.map((flow) => flow.startedAt), [firstRead, firstRead]);

      expect(
        await withClock(
          Clock.fixed(firstRead.add(AuthConstants.pkceFlowLifetime)),
          store.pending,
        ),
        isEmpty,
      );
      expect(await storage.getItem(slotKey('flow-one')), isNull);
      expect(await storage.getItem(legacyKey), isNull);
    });

    test('removes a flow once it expired', () async {
      final startedAt = DateTime.utc(2026, 12, 7, 12);
      await withClock(
        Clock.fixed(startedAt),
        () => store.store(flowId: 'flow-one', verifier: 'verifier-one'),
      );

      final justBefore = startedAt
          .add(AuthConstants.pkceFlowLifetime)
          .subtract(const Duration(seconds: 1));
      expect(
        await withClock(
          Clock.fixed(justBefore),
          () => store.verifierOf('flow-one'),
        ),
        'verifier-one',
      );
      expect(
        await withClock(
          Clock.fixed(startedAt.add(AuthConstants.pkceFlowLifetime)),
          store.pending,
        ),
        isEmpty,
      );
      expect(await storage.getItem(slotKey('flow-one')), isNull);
      expect(await storage.getItem(indexKey), isNull);
    });

    test(
      'removing a flow from the prefix used before clears its mirror',
      () async {
        await storage.setItem(legacyPrefixKey, 'verifier-old');
        await storage.setItem(
          legacyPrefixIndexKey,
          '["flow-old","flow-other"]',
        );
        await storage.setItem(legacyPrefixSlotKey('flow-old'), 'verifier-old');
        await storage.setItem(
          legacyPrefixSlotKey('flow-other'),
          'verifier-other',
        );

        await store.remove((await store.retrieve('flow-old'))!);

        expect(await storage.getItem(legacyPrefixKey), isNull);
        expect(await storage.getItem(legacyPrefixSlotKey('flow-old')), isNull);
        expect(await store.verifierOf('flow-other'), 'verifier-other');
        expect(jsonDecode(await storage.getItem(legacyPrefixIndexKey) ?? ''), [
          'flow-other',
        ]);
      },
    );

    test('removing a mirrored verifier clears only the mirror', () async {
      await storage.setItem(legacyKey, 'verifier-mirrored');
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');

      await store.remove((await store.pending()).last);

      expect(await storage.getItem(legacyKey), isNull);
      expect(await store.verifierOf('flow-one'), 'verifier-one');
    });

    test('removeAll clears the keys of the prefix used before', () async {
      await storage.setItem(legacyPrefixKey, 'verifier-old');
      await storage.setItem(legacyPrefixIndexKey, '["flow-old"]');
      await storage.setItem(legacyPrefixSlotKey('flow-old'), 'verifier-old');

      await store.removeAll();

      expect(await storage.getItem(legacyPrefixKey), isNull);
      expect(await storage.getItem(legacyPrefixIndexKey), isNull);
      expect(await storage.getItem(legacyPrefixSlotKey('flow-old')), isNull);
    });

    test('keeps concurrent flows in slots of their own', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');
      await store.store(flowId: 'flow-two', verifier: 'verifier-two');

      expect(await store.verifierOf('flow-one'), 'verifier-one');
      expect(await store.verifierOf('flow-two'), 'verifier-two');
    });

    test('does not fall back to another flow for an unknown flow', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');

      expect(await store.retrieve('flow-unknown'), isNull);
    });

    test('evicts the oldest verifier past the concurrency limit', () async {
      final flowIds = List.generate(
        AuthConstants.pkceMaxConcurrentFlows + 2,
        (index) => 'flow-id-$index',
      );

      final evicted = <String>[];
      for (final flowId in flowIds) {
        evicted.addAll(
          await store.store(flowId: flowId, verifier: 'verifier-$flowId'),
        );
      }

      expect(evicted, [flowIds[0], flowIds[1]]);
      expect(await store.retrieve(flowIds[0]), isNull);
      expect(await store.retrieve(flowIds[1]), isNull);
      for (final flowId in flowIds.skip(2)) {
        expect(await store.verifierOf(flowId), 'verifier-$flowId');
      }
    });

    test(
      'evicting a flow clears the legacy key it is mirrored under',
      () async {
        await store.store(flowId: 'flow-id-0', verifier: 'verifier-0');
        await storage.setItem(legacyKey, 'verifier-0');
        await storage.setItem(legacyPrefixKey, 'verifier-unrelated');

        for (
          var index = 1;
          index <= AuthConstants.pkceMaxConcurrentFlows;
          index++
        ) {
          await store.store(
            flowId: 'flow-id-$index',
            verifier: 'verifier-$index',
          );
        }

        expect(await storage.getItem(legacyKey), isNull);
        expect(await storage.getItem(legacyPrefixKey), 'verifier-unrelated');
      },
    );

    test('storing a flow again does not consume another slot', () async {
      for (
        var attempt = 0;
        attempt < AuthConstants.pkceMaxConcurrentFlows;
        attempt++
      ) {
        await store.store(flowId: 'flow-one', verifier: 'verifier-$attempt');
      }
      final evicted = await store.store(
        flowId: 'flow-two',
        verifier: 'verifier-two',
      );

      expect(evicted, isEmpty);
      expect(await store.retrieve('flow-one'), isNotNull);
    });

    test('removing a flow leaves the other pending flows alone', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');
      await store.store(flowId: 'flow-two', verifier: 'verifier-two');

      await store.remove((await store.retrieve('flow-one'))!);

      expect(await store.retrieve('flow-one'), isNull);
      expect(await store.verifierOf('flow-two'), 'verifier-two');
      expect(jsonDecode(await storage.getItem(indexKey) ?? ''), [
        'flow-two',
      ]);
    });

    test('removing the last flow drops the index', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');

      await store.remove((await store.retrieve('flow-one'))!);

      expect(await storage.getItem(slotKey('flow-one')), isNull);
      expect(await storage.getItem(indexKey), isNull);
    });

    test('removeAll clears every pending verifier and the index', () async {
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');
      await store.store(flowId: 'flow-two', verifier: 'verifier-two');

      await store.removeAll();

      expect(await storage.getItem(slotKey('flow-one')), isNull);
      expect(await storage.getItem(slotKey('flow-two')), isNull);
      expect(await storage.getItem(indexKey), isNull);
      expect(await storage.getItem(legacyKey), isNull);
    });

    test('ignores an index that is not a list of flow ids', () async {
      await storage.setItem(indexKey, 'not json at all');
      await store.store(flowId: 'flow-one', verifier: 'verifier-one');

      expect(await store.verifierOf('flow-one'), 'verifier-one');
      expect(jsonDecode(await storage.getItem(indexKey) ?? ''), [
        'flow-one',
      ]);
    });

    test('drops index entries that are not shaped like a flow id', () async {
      await storage.setItem(
        indexKey,
        jsonEncode(['../escape', 7, 'flow-one']),
      );

      await store.removeAll();

      expect(await storage.getItem(slotKey('flow-one')), isNull);
    });

    test('rejects a flow id it could never evict again', () async {
      await expectLater(
        store.store(flowId: '../escape', verifier: 'my-verifier'),
        throwsA(isA<ArgumentError>()),
      );

      expect(await storage.getItem(indexKey), isNull);
      expect(await storage.getItem(legacyKey), isNull);
      expect(await storage.getItem(slotKey('../escape')), isNull);
    });

    test('keeps every concurrently started flow in the index', () async {
      final slowStorage = SlowAsyncStorage();
      final slowStore = PKCEVerifierStore(slowStorage, storageKey: storageKey);

      await Future.wait([
        slowStore.store(flowId: 'flow-one', verifier: 'verifier-one'),
        slowStore.store(flowId: 'flow-two', verifier: 'verifier-two'),
      ]);

      expect(jsonDecode(await slowStorage.getItem(indexKey) ?? ''), [
        'flow-one',
        'flow-two',
      ]);

      await slowStore.removeAll();
      expect(await slowStorage.getItem(slotKey('flow-one')), isNull);
      expect(await slowStorage.getItem(slotKey('flow-two')), isNull);
    });

    group('validateFlowId', () {
      test('accepts a generated flow id', () {
        final flowId = PKCEVerifierStore.generateFlowId();

        expect(PKCEVerifierStore.validateFlowId(flowId), flowId);
      });

      test('rejects ids that could escape the storage key', () {
        expect(PKCEVerifierStore.validateFlowId(null), isNull);
        expect(PKCEVerifierStore.validateFlowId(''), isNull);
        expect(PKCEVerifierStore.validateFlowId('short'), isNull);
        expect(PKCEVerifierStore.validateFlowId('../../escape'), isNull);
        expect(PKCEVerifierStore.validateFlowId('has.a.dot.in.it'), isNull);
        expect(PKCEVerifierStore.validateFlowId('a' * 65), isNull);
      });
    });

    group('generateFlowId', () {
      test('generates distinct ids', () {
        final flowIds = List.generate(
          100,
          (_) => PKCEVerifierStore.generateFlowId(),
        );

        expect(flowIds.toSet(), hasLength(flowIds.length));
      });
    });
  });

  group('appendPKCEFlowIdToRedirect', () {
    test('appends to a URL without a query', () {
      expect(
        appendPKCEFlowIdToRedirect('https://example.com/callback', 'flow-one'),
        'https://example.com/callback?sb_flow_id=flow-one',
      );
    });

    test('appends to a URL that already has a query', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback?next=%2Fhome',
          'flow-one',
        ),
        'https://example.com/callback?next=%2Fhome&sb_flow_id=flow-one',
      );
    });

    test('replaces a flow id that is already there', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback?sb_flow_id=stale&next=%2Fhome',
          'flow-one',
        ),
        'https://example.com/callback?next=%2Fhome&sb_flow_id=flow-one',
      );
    });

    test('drops a valueless flow id that is already there', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback?sb_flow_id',
          'flow-one',
        ),
        'https://example.com/callback?sb_flow_id=flow-one',
      );
    });

    test('keeps a parameter whose name only shares the prefix', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback?sb_flow_idx=1',
          'flow-one',
        ),
        'https://example.com/callback?sb_flow_idx=1&sb_flow_id=flow-one',
      );
    });

    test('drops a flow id that is already in the fragment', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback#sb_flow_id=stale&next=%2Fhome',
          'flow-one',
        ),
        'https://example.com/callback?sb_flow_id=flow-one#next=%2Fhome',
      );
    });

    test('drops a fragment that held nothing but a flow id', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback#sb_flow_id=stale',
          'flow-one',
        ),
        'https://example.com/callback?sb_flow_id=flow-one',
      );
    });

    test('keeps the fragment at the end of the URL', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'https://example.com/callback?next=%2Fhome#section',
          'flow-one',
        ),
        'https://example.com/callback?next=%2Fhome&sb_flow_id=flow-one#section',
      );
    });

    test('leaves a custom deep link scheme untouched', () {
      expect(
        appendPKCEFlowIdToRedirect(
          'io.supabase.flutter://callback',
          'flow-one',
        ),
        'io.supabase.flutter://callback?sb_flow_id=flow-one',
      );
    });
  });

  group('concurrent PKCE flows', () {
    late TestAsyncStorage storage;
    late PKCETokenMockClient mockClient;
    late AuthClient client;

    setUp(() {
      storage = TestAsyncStorage();
      mockClient = PKCETokenMockClient();
      client = AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: storage,
      );
    });

    test('getOAuthSignInUrl returns the id of the flow it started', () async {
      final response = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );

      expect(PKCEVerifierStore.validateFlowId(response.flowId), isNotNull);
    });

    test('getOAuthSignInUrl returns no flow id on the implicit flow', () async {
      final implicitClient = AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: storage,
        flowType: AuthFlowType.implicit,
      );

      final response = await implicitClient.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );

      expect(response.flowId, isNull);
    });

    test('a later flow does not overwrite an earlier flow verifier', () async {
      final first = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      final second = await client.getOAuthSignInUrl(
        provider: OAuthProvider.github,
      );

      final store = PKCEVerifierStore(storage, storageKey: client.storageKey);
      final firstVerifier = await store.verifierOf(first.flowId);
      final secondVerifier = await store.verifierOf(second.flowId);

      expect(firstVerifier, isNotNull);
      expect(secondVerifier, isNotNull);
      expect(firstVerifier, isNot(secondVerifier));
    });

    test('exchanging with a flow id uses that flow verifier', () async {
      final first = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);

      final expectedVerifier = await PKCEVerifierStore(
        storage,
        storageKey: client.storageKey,
      ).verifierOf(first.flowId);

      await client.exchangeCodeForSession(
        'my-auth-code',
        flowId: first.flowId,
      );

      expect(mockClient.submittedCodeVerifiers, [expectedVerifier]);
    });

    test('exchanging without a flow id uses the most recent flow', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);
      final second = await client.getOAuthSignInUrl(
        provider: OAuthProvider.github,
      );

      final expectedVerifier = await PKCEVerifierStore(
        storage,
        storageKey: client.storageKey,
      ).verifierOf(second.flowId);

      await client.exchangeCodeForSession('my-auth-code');

      expect(mockClient.submittedCodeVerifiers, [expectedVerifier]);
      expect(
        await PKCEVerifierStore(
          storage,
          storageKey: client.storageKey,
        ).verifierOf(second.flowId),
        isNull,
      );
    });

    test('exchanging one flow leaves the other one exchangeable', () async {
      final first = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      final second = await client.getOAuthSignInUrl(
        provider: OAuthProvider.github,
      );

      final store = PKCEVerifierStore(storage, storageKey: client.storageKey);
      final firstVerifier = await store.verifierOf(first.flowId);
      final secondVerifier = await store.verifierOf(second.flowId);

      await client.exchangeCodeForSession(
        'first-auth-code',
        flowId: first.flowId,
      );
      await client.exchangeCodeForSession(
        'second-auth-code',
        flowId: second.flowId,
      );

      expect(mockClient.submittedCodeVerifiers, [
        firstVerifier,
        secondVerifier,
      ]);
    });

    test('exchanging with an unknown flow id throws', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);

      await expectLater(
        client.exchangeCodeForSession(
          'my-auth-code',
          flowId: PKCEVerifierStore.generateFlowId(),
        ),
        throwsA(isA<AuthException>()),
      );
      expect(mockClient.submittedCodeVerifiers, isEmpty);
    });

    test('exchanging with a malformed flow id reports the flow id', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);

      await expectLater(
        client.exchangeCodeForSession('my-auth-code', flowId: '../escape'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'PKCE flow id is not a valid flow id: ../escape',
          ),
        ),
      );
      expect(mockClient.submittedCodeVerifiers, isEmpty);
    });

    test('exchanging with an overlong flow id bounds the message', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);

      await expectLater(
        client.exchangeCodeForSession('my-auth-code', flowId: 'a' * 500),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message.length,
            'message length',
            lessThan(128),
          ),
        ),
      );
      expect(mockClient.submittedCodeVerifiers, isEmpty);
    });

    test('exchanging an already exchanged flow throws', () async {
      final response = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );

      await client.exchangeCodeForSession(
        'my-auth-code',
        flowId: response.flowId,
      );

      await expectLater(
        client.exchangeCodeForSession(
          'my-auth-code',
          flowId: response.flowId,
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('getSessionFromUrl picks the flow the callback belongs to', () async {
      final first = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);

      final expectedVerifier = await PKCEVerifierStore(
        storage,
        storageKey: client.storageKey,
      ).verifierOf(first.flowId);

      await client.getSessionFromUrl(
        Uri.parse(
          'io.supabase.flutter://callback?code=my-auth-code'
          '&sb_flow_id=${first.flowId}',
        ),
      );

      expect(mockClient.submittedCodeVerifiers, [expectedVerifier]);
    });

    test('signOut clears every pending verifier', () async {
      final first = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      final second = await client.getOAuthSignInUrl(
        provider: OAuthProvider.github,
      );

      await client.signOut();

      final store = PKCEVerifierStore(storage, storageKey: client.storageKey);
      expect(await store.verifierOf(first.flowId), isNull);
      expect(await store.verifierOf(second.flowId), isNull);
      expect(await store.newestVerifier(), isNull);
    });
  });

  group('appendPkceFlowIdToRedirects', () {
    late RedirectRecordingMockClient mockClient;

    setUp(() {
      mockClient = RedirectRecordingMockClient();
    });

    AuthClient buildClient({required bool appendPkceFlowIdToRedirects}) {
      return AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: TestAsyncStorage(),
        appendPkceFlowIdToRedirects: appendPkceFlowIdToRedirects,
      );
    }

    test('is not appended by default', () async {
      await buildClient(
        appendPkceFlowIdToRedirects: false,
      ).signInWithOtp(email: email1, emailRedirectTo: 'myapp://callback');

      expect(mockClient.lastRedirectTo, 'myapp://callback');
    });

    test('is appended to the redirect of an email OTP', () async {
      await buildClient(
        appendPkceFlowIdToRedirects: true,
      ).signInWithOtp(email: email1, emailRedirectTo: 'myapp://callback');

      final redirectTo = Uri.parse(mockClient.lastRedirectTo!);
      expect(
        PKCEVerifierStore.validateFlowId(
          redirectTo.queryParameters[pkceFlowIdParam],
        ),
        isNotNull,
      );
    });

    test('is appended to the redirect of a password recovery', () async {
      await buildClient(
        appendPkceFlowIdToRedirects: true,
      ).resetPasswordForEmail(email1, redirectTo: 'myapp://callback');

      expect(
        mockClient.lastRedirectTo,
        contains('$pkceFlowIdParam='),
      );
    });

    test('is appended to the redirect handed to the OAuth provider', () async {
      final response =
          await buildClient(
            appendPkceFlowIdToRedirects: true,
          ).getOAuthSignInUrl(
            provider: OAuthProvider.google,
            redirectTo: 'myapp://callback',
          );

      final redirectTo = Uri.parse(
        response.url.queryParameters['redirect_to']!,
      );
      expect(
        redirectTo.queryParameters[pkceFlowIdParam],
        response.flowId,
      );
    });

    test('is not appended when there is no redirect URL', () async {
      await buildClient(
        appendPkceFlowIdToRedirects: true,
      ).signInWithOtp(email: email1);

      expect(mockClient.lastRedirectTo, isNull);
    });
  });

  group('a failed exchange', () {
    late MockSupabaseHttpClient httpClient;
    late TestAsyncStorage storage;
    late AuthClient client;

    setUp(() {
      httpClient = MockSupabaseHttpClient();
      storage = TestAsyncStorage();
      client = AuthClient(
        url: 'https://example.com',
        httpClient: httpClient,
        asyncStorage: storage,
      );
      addTearDown(client.dispose);
    });

    PKCEVerifierStore store() =>
        PKCEVerifierStore(storage, storageKey: client.storageKey);

    Future<String?> pendingVerifier(String? flowId) =>
        store().verifierOf(flowId);

    for (final (description, failToken, isKept) in [
      (
        'discards the flow the server rejected',
        (MockSupabaseHttpClient http) => http.stub(
          {'code': 'flow_state_expired', 'msg': 'Flow state expired'},
          path: '/token',
          statusCode: 400,
        ),
        false,
      ),
      (
        'keeps the flow after a request that got no answer',
        (MockSupabaseHttpClient http) =>
            http.stubError(ClientException('Offline'), path: '/token'),
        true,
      ),
      (
        'discards the flow whose verifier the server rejected',
        (MockSupabaseHttpClient http) => http.stub(
          {'code': 'bad_code_verifier', 'msg': 'Code verifier mismatch'},
          path: '/token',
          statusCode: 400,
        ),
        false,
      ),
      (
        'keeps the flow after a code the server does not know',
        (MockSupabaseHttpClient http) => http.stub(
          {'code': 'flow_state_not_found', 'msg': 'Flow not found'},
          path: '/token',
          statusCode: 404,
        ),
        true,
      ),
      (
        'keeps the flow after a rate limit',
        (MockSupabaseHttpClient http) => http.stub(
          {'code': 'over_request_rate_limit', 'msg': 'Rate limited'},
          path: '/token',
          statusCode: 429,
        ),
        true,
      ),
      (
        'keeps the flow after a server error',
        (MockSupabaseHttpClient http) => http.stub(
          {'msg': 'Service unavailable'},
          path: '/token',
          statusCode: 503,
        ),
        true,
      ),
    ]) {
      test('with a flow id $description', () async {
        final flow = await client.getOAuthSignInUrl(
          provider: OAuthProvider.google,
        );
        failToken(httpClient);

        await expectLater(
          client.exchangeCodeForSession('auth-code', flowId: flow.flowId),
          throwsA(isA<AuthException>()),
        );

        expect(
          await pendingVerifier(flow.flowId),
          isKept ? isNotNull : isNull,
        );
      });
    }

    test(
      'with a flow id keeps the older flows after a rejection',
      () async {
        final older = await client.getOAuthSignInUrl(
          provider: OAuthProvider.google,
        );
        final newer = await client.getOAuthSignInUrl(
          provider: OAuthProvider.google,
        );
        httpClient.stub(
          {'code': 'flow_state_expired', 'msg': 'Flow state expired'},
          path: '/token',
          statusCode: 400,
        );

        await expectLater(
          client.exchangeCodeForSession('auth-code', flowId: newer.flowId),
          throwsA(isA<AuthApiException>()),
        );

        expect(await store().newestVerifier(), isNotNull);
        expect(
          await store().newestVerifier(),
          await pendingVerifier(older.flowId),
        );
      },
    );

    test(
      'with a flow id removes a rejected flow of the prefix used before',
      () async {
        await storage.setItem(legacyPrefixKey, 'verifier-old');
        await storage.setItem(legacyPrefixSlotKey('flow-old'), 'verifier-old');
        httpClient.stub(
          {'code': 'flow_state_expired', 'msg': 'Flow state expired'},
          path: '/token',
          statusCode: 400,
        );

        await expectLater(
          client.exchangeCodeForSession('auth-code', flowId: 'flow-old'),
          throwsA(isA<AuthApiException>()),
        );

        expect(await storage.getItem(legacyPrefixSlotKey('flow-old')), isNull);
        expect(await storage.getItem(legacyPrefixKey), isNull);
      },
    );

    test(
      'with a flow id reports the rejection when the removal fails',
      () async {
        final failingClient = AuthClient(
          url: 'https://example.com',
          httpClient: httpClient,
          asyncStorage: _FailingRemoveStorage(),
        );
        addTearDown(failingClient.dispose);
        final flow = await failingClient.getOAuthSignInUrl(
          provider: OAuthProvider.google,
        );
        httpClient.stub(
          {'code': 'flow_state_expired', 'msg': 'Flow state expired'},
          path: '/token',
          statusCode: 400,
        );

        await expectLater(
          failingClient.exchangeCodeForSession(
            'auth-code',
            flowId: flow.flowId,
          ),
          throwsA(isA<AuthApiException>()),
        );
      },
    );

    for (final withFlowId in [true, false]) {
      test(
        '${withFlowId ? 'with' : 'without'} a flow id stores the session '
        'when removing the spent flow fails',
        () async {
          final failingClient = AuthClient(
            url: 'https://example.com',
            httpClient: httpClient,
            asyncStorage: _FailingRemoveStorage(),
          );
          addTearDown(failingClient.dispose);
          final flow = await failingClient.getOAuthSignInUrl(
            provider: OAuthProvider.google,
          );
          httpClient.stubSignIn();

          final response = await failingClient.exchangeCodeForSession(
            'auth-code',
            flowId: withFlowId ? flow.flowId : null,
          );

          expect(failingClient.currentSession, isNotNull);
          expect(
            failingClient.currentSession?.accessToken,
            response.session.accessToken,
          );
        },
      );
    }

    test('without a flow id keeps the flow the server rejected', () async {
      final flow = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      httpClient.stub(
        {'code': 'bad_code_verifier', 'msg': 'Code verifier mismatch'},
        path: '/token',
        statusCode: 400,
      );

      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(isA<AuthApiException>()),
      );

      expect(await pendingVerifier(flow.flowId), isNotNull);
    });
  });
}

class _FailingRemoveStorage extends MemoryAuthAsyncStorage {
  @override
  Future<void> removeItem(String key) =>
      Future.error(StateError('Storage is unavailable'));
}
