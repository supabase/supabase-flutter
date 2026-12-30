import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late SupabaseClient supabase;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    supabase = testSupabaseClient(httpClient: httpClient);
    addTearDown(supabase.dispose);
  });

  group('stubTable', () {
    test('answers a select with the stubbed rows', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'task': 'Ship it', 'status': false},
        ],
      );

      final todos = await supabase.from('todos').select();

      expect(todos, hasLength(1));
      expect(todos.single['task'], 'Ship it');
    });

    test('answers a table whose name the client percent-encodes', () async {
      httpClient.stubTable(
        'my table/2026',
        rows: [
          {'id': 1},
        ],
      );

      final rows = await supabase.from('my table/2026').select();

      expect(rows, [
        {'id': 1},
      ]);
      expect(httpClient.requestsTo('/rest/v1/my table/2026'), hasLength(1));
    });

    test('a path that is not UTF-8 is matched as sent', () async {
      httpClient
        ..stubEdgeFunction('%FF', body: {'ok': true})
        ..stub({}, path: '/rest/v1/todos');

      final response = await supabase.functions.invoke('%FF');

      expect(response.data, {'ok': true});
    });

    test('records the payload an insert sent', () async {
      httpClient.stubTable('todos', method: HttpMethod.post, statusCode: 201);

      await supabase.from('todos').insert({'task': 'Write tests'});

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/rest/v1/todos');
      expect(request.jsonBody, {'task': 'Write tests'});
    });

    test('answers a failure status with a PostgrestApiException', () async {
      httpClient.stubTable(
        'todos',
        rows: {'message': 'permission denied', 'code': '42501'},
        statusCode: 403,
      );

      await expectLater(
        () => supabase.from('todos').select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (exception) => exception.errorCode,
            'errorCode',
            '42501',
          ),
        ),
      );
    });
  });

  group('stub matching', () {
    test('the latest matching stub wins', () async {
      httpClient.stubTable('todos', rows: []);
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
      );

      final todos = await supabase.from('todos').select();

      expect(todos, hasLength(1));
    });

    test('a used-up stub falls back to the one registered before', () async {
      httpClient.stubTable('todos', rows: []);
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
        times: 1,
      );

      final first = await supabase.from('todos').select();
      final second = await supabase.from('todos').select();

      expect(first, hasLength(1));
      expect(second, isEmpty);
    });

    test('an unmatched request throws naming the registered stubs', () async {
      httpClient.stubTable('todos', rows: []);

      final reported = await _reportedErrors(
        () => expectLater(
          () => httpClient.get(Uri.parse('http://localhost:54321/rest/v1/x')),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              allOf(contains('/rest/v1/x'), contains('/rest/v1/todos')),
            ),
          ),
        ),
      );

      expect(reported, [isA<StateError>()]);
    });

    test('a stub for one method does not answer another', () async {
      httpClient.stubTable('todos', method: HttpMethod.post, statusCode: 201);

      await supabase.from('todos').insert({'task': 'Write tests'});

      final reported = await _reportedErrors(
        () => expectLater(
          () => supabase.from('todos').select(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              allOf(contains('No stub matches GET'), contains('POST /rest/v1')),
            ),
          ),
        ),
      );

      expect(reported, [isA<StateError>()]);
    });

    test('reporting an unmatched request can be turned off', () async {
      final quiet = MockSupabaseHttpClient(reportUnmatchedRequests: false);

      final reported = await _reportedErrors(
        () => expectLater(
          () => quiet.get(Uri.parse('http://localhost:54321/rest/v1/x')),
          throwsStateError,
        ),
      );

      expect(reported, isEmpty);
    });

    test('an unmatched request fails the test even when wrapped', () async {
      final reported = await _reportedErrors(
        () => expectLater(
          () => supabase.functions.invoke('missing'),
          throwsA(isA<SupabaseTransportException>()),
        ),
      );

      expect(reported, [
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('/functions/v1/missing'),
        ),
      ]);
    });

    test(
      'an unmatched auth request fails the test even when wrapped',
      () async {
        final reported = await _reportedErrors(
          () => expectLater(
            () => supabase.auth.signInWithPassword(
              email: 'someone@example.com',
              password: 'password',
            ),
            throwsA(isA<SupabaseTransportException>()),
          ),
        );

        expect(reported, [isA<StateError>()]);
      },
    );

    test('a null body produces an empty response', () async {
      httpClient.stub(null, statusCode: 204);

      final response = await httpClient.get(
        Uri.parse('http://localhost:54321/anything'),
      );

      expect(response.statusCode, 204);
      expect(response.body, isEmpty);
    });
  });

  group('endpoint shorthands', () {
    test('stubRpc answers a function call', () async {
      httpClient.stubRpc('add_them', body: 3);

      final result = await supabase.rpc('add_them', params: {'a': 1, 'b': 2});

      expect(result, 3);
      expect(httpClient.requests.single.url.path, '/rest/v1/rpc/add_them');
    });

    test('stubEdgeFunction answers an invocation', () async {
      httpClient.stubEdgeFunction('hello', body: {'message': 'hi'});

      final response = await supabase.functions.invoke('hello');

      expect(response.data, {'message': 'hi'});
      expect(httpClient.requests.single.url.path, '/functions/v1/hello');
    });

    test('stubSignIn lets a password sign-in produce a session', () async {
      httpClient.stubSignIn();

      final session = await supabase.auth.signInWithPassword(
        email: 'fake1@email.com',
        password: 'password',
      );

      expect(session.user.id, testUserId);
      expect(supabase.auth.currentUser?.id, testUserId);
    });

    test('stubSignIn carries a custom user through to the session', () async {
      httpClient.stubSignIn(user: testUserJson(id: 'custom-id'));

      await supabase.auth.signInWithPassword(
        email: 'fake1@email.com',
        password: 'password',
      );

      expect(supabase.auth.currentUser?.id, 'custom-id');
    });
  });

  group('PostgREST shaping', () {
    test('single returns the only row of a one-row list', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'task': 'Ship it'},
        ],
      );

      final todo = await supabase.from('todos').select().eq('id', 1).single();

      expect(todo, {'id': 1, 'task': 'Ship it'});
    });

    test('single passes a stubbed object through untouched', () async {
      httpClient.stubTable('todos', rows: {'id': 1, 'task': 'Ship it'});

      final todo = await supabase.from('todos').select().single();

      expect(todo, {'id': 1, 'task': 'Ship it'});
    });

    test('single fails with PGRST116 when no row matches', () async {
      httpClient.stubTable('todos', rows: []);

      await expectLater(
        () => supabase.from('todos').select().single(),
        throwsA(
          isA<PostgrestApiException>()
              .having(
                (exception) => exception.errorCode,
                'errorCode',
                'PGRST116',
              )
              .having((exception) => exception.statusCode, 'statusCode', 406),
        ),
      );
    });

    test('single fails with PGRST116 when several rows match', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
          {'id': 2},
        ],
      );

      await expectLater(
        () => supabase.from('todos').select().single(),
        throwsA(
          isA<PostgrestApiException>().having(
            (exception) => exception.errorCode,
            'errorCode',
            'PGRST116',
          ),
        ),
      );
    });

    test('single after an insert returns the inserted row', () async {
      httpClient.stubTable(
        'todos',
        method: HttpMethod.post,
        statusCode: 201,
        rows: [
          {'id': 1, 'task': 'Write tests'},
        ],
      );

      final todo = await supabase
          .from('todos')
          .insert({'task': 'Write tests'})
          .select()
          .single();

      expect(todo, {'id': 1, 'task': 'Write tests'});
    });

    test('maybeSingle resolves to null for no rows', () async {
      httpClient.stubTable('todos', rows: []);

      final todo = await supabase.from('todos').select().maybeSingle();

      expect(todo, isNull);
    });

    test('an error body is not shaped for single', () async {
      httpClient.stubTable(
        'todos',
        rows: {'message': 'permission denied', 'code': '42501'},
        statusCode: 403,
      );

      await expectLater(
        () => supabase.from('todos').select().single(),
        throwsA(
          isA<PostgrestApiException>().having(
            (exception) => exception.errorCode,
            'errorCode',
            '42501',
          ),
        ),
      );
    });

    test('count defaults to the number of stubbed rows', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
          {'id': 2},
        ],
      );

      final response = await supabase
          .from('todos')
          .select()
          .count(CountOption.exact);

      expect(response.data, hasLength(2));
      expect(response.count, 2);
    });

    test('an explicit count overrides the number of rows', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
        count: 42,
      );

      final response = await supabase
          .from('todos')
          .select()
          .limit(1)
          .count(CountOption.exact);

      expect(response.data, hasLength(1));
      expect(response.count, 42);
    });

    test('a head count carries no body', () async {
      httpClient.stubTable('todos', rows: [], count: 7);

      final count = await supabase.from('todos').count();

      expect(count, 7);
      expect(httpClient.requests.single.method, 'HEAD');
    });

    test('single combined with count', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
      );

      final response = await supabase
          .from('todos')
          .select()
          .single()
          .count(CountOption.exact);

      expect(response.data, {'id': 1});
      expect(response.count, 1);
    });

    test('no content-range is sent unless a count was asked for', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
      );

      final response = await httpClient.get(
        Uri.parse('http://localhost:54321/rest/v1/todos'),
      );

      expect(response.headers, isNot(contains('content-range')));
    });

    test('stubRpc shapes a single result', () async {
      httpClient.stubRpc(
        'current_profile',
        body: [
          {'id': 'user-1'},
        ],
      );

      final profile = await supabase.rpc('current_profile').select().single();

      expect(profile, {'id': 'user-1'});
    });
  });

  group('stubHandler', () {
    test('preserves the redirect and connection flags', () async {
      httpClient.stubHandler(
        (_) => http.Response(
          '',
          302,
          headers: {'location': '/next'},
          isRedirect: true,
          persistentConnection: false,
        ),
      );

      final response = await httpClient.get(Uri.parse('https://example.com'));

      expect(response.isRedirect, isTrue);
      expect(response.persistentConnection, isFalse);
    });

    test('builds the response from the request body', () async {
      httpClient.stubHandler((request) {
        final params = request.jsonBody as Map<String, dynamic>;
        return jsonResponse(params['a'] + params['b']);
      }, path: '/rest/v1/rpc/add_them');

      final result = await supabase.rpc('add_them', params: {'a': 1, 'b': 2});

      expect(result, 3);
    });

    test('sees the method and query of an edge function invocation', () async {
      httpClient.stubHandler((request) {
        return jsonResponse({
          'method': request.method,
          'city': request.url.queryParameters['city'],
        });
      }, path: '/functions/v1/where');

      final response = await supabase.functions.invoke(
        'where',
        method: HttpMethod.patch,
        queryParameters: {'city': 'Springfield'},
      );

      expect(response.data, {'method': 'PATCH', 'city': 'Springfield'});
    });

    test('chooses the status code per request', () async {
      httpClient.stubHandler(
        (request) {
          final row = request.jsonBody as Map<String, dynamic>;
          if (row['email'] == 'taken@example.com') {
            return jsonResponse(
              {'message': 'duplicate key value', 'code': '23505'},
              statusCode: 409,
            );
          }
          return jsonResponse([row], statusCode: 201);
        },
        method: HttpMethod.post,
        path: '/rest/v1/users',
      );

      await supabase.from('users').insert({'email': 'free@example.com'});

      await expectLater(
        () => supabase.from('users').insert({'email': 'taken@example.com'}),
        throwsA(
          isA<PostgrestApiException>().having(
            (exception) => exception.errorCode,
            'errorCode',
            '23505',
          ),
        ),
      );
    });

    test('may answer asynchronously with any response', () async {
      httpClient.stubHandler(
        (request) async => http.Response('plain text', 200),
        path: '/functions/v1/text',
      );

      final response = await supabase.functions.invoke('text');

      expect(response.data, 'plain text');
    });

    test('encodes non-ASCII JSON as UTF-8', () async {
      httpClient.stubHandler(
        (request) => jsonResponse({'greeting': 'こんにちは 👋'}),
        path: '/functions/v1/hello',
      );

      final response = await supabase.functions.invoke('hello');

      expect(response.data, {'greeting': 'こんにちは 👋'});
    });
  });

  group('response headers', () {
    test('decodes bytes served as JSON', () async {
      httpClient.stub(
        utf8.encode('{"ready":true}'),
        headers: {'Content-Type': 'application/json'},
      );

      final response = await supabase.functions.invoke('health');

      expect(response.data, {'ready': true});
    });

    test('lowercases names and replaces the default content type', () async {
      const headers = {
        'Content-Type': 'application/problem+json',
        'X-Request-Id': 'abc',
      };
      httpClient.stubText('{}', headers: headers);

      for (final response in [
        await httpClient.get(Uri.parse('https://example.com')),
        jsonStreamedResponse({}, headers: headers),
        jsonResponse({}, headers: headers),
      ]) {
        expect(response.headers, {
          'content-type': 'application/problem+json',
          'x-request-id': 'abc',
        });
      }
    });
  });

  group('stubError', () {
    Matcher offline() =>
        throwsA(isTransportFailure(isA<http.ClientException>()));

    test('throws the error instead of answering the request', () async {
      httpClient.stubError(http.ClientException('Offline'));

      await expectLater(() => supabase.from('todos').select(), offline());
    });

    test('times limits the failure to the first requests', () async {
      httpClient
        ..stubTable('todos', rows: [])
        ..stubError(http.ClientException('Offline'), times: 2);

      await expectLater(() => supabase.from('todos').select(), offline());
      await expectLater(() => supabase.from('todos').select(), offline());
      expect(await supabase.from('todos').select(), isEmpty);
    });

    test('a client with retries rides out the failures', () async {
      final retrying = testSupabaseClient(
        httpClient: httpClient,
        autoRetry: true,
      );
      addTearDown(retrying.dispose);
      httpClient
        ..stubTable('todos', rows: [])
        ..stubError(http.ClientException('Offline'), times: 2);

      expect(
        await withoutRetryDelays(() => retrying.from('todos').select()),
        isEmpty,
      );
      expect(httpClient.requests, hasLength(3));
    });

    test('path narrows the failure to one endpoint', () async {
      httpClient
        ..stubTable('todos', rows: [])
        ..stubError(http.ClientException('Offline'), path: '/rest/v1/profiles');

      expect(await supabase.from('todos').select(), isEmpty);
      await expectLater(() => supabase.from('profiles').select(), offline());
    });
  });

  group('stubStall', () {
    test('leaves the request unanswered until it times out', () async {
      httpClient.stubStall();
      final stalling = SupabaseClient(
        'http://localhost:54321',
        'apikey',
        httpClient: httpClient,
        authOptions: AuthClientOptions(
          asyncStorage: MemoryAuthAsyncStorage(),
        ),
        postgrestOptions: const PostgrestClientOptions(
          requestTimeout: Duration(milliseconds: 50),
          autoRetry: false,
        ),
      );
      addTearDown(stalling.dispose);

      await expectLater(
        () => stalling.from('todos').select(),
        throwsA(isTransportFailure(isA<TimeoutException>())),
      );
      expect(httpClient.requests, hasLength(1));
    });
  });

  group('stubStatuses', () {
    test('answers with one status per request', () async {
      httpClient.stubStatuses([503, 503, 200], body: []);
      final url = Uri.parse('http://localhost:54321/rest/v1/todos');

      final statuses = [
        for (var request = 0; request < 4; request++)
          (await httpClient.get(url)).statusCode,
      ];

      expect(statuses, [503, 503, 200, 200]);
    });

    test('rejects an empty list of statuses', () {
      expect(() => httpClient.stubStatuses([]), throwsArgumentError);
    });
  });

  group('stubText', () {
    test('answers with the body verbatim under its reason phrase', () async {
      httpClient.stubText(
        '<html><body>502 Bad Gateway</body></html>',
        statusCode: 502,
        reasonPhrase: 'Bad Gateway',
      );

      final response = await httpClient.get(
        Uri.parse('http://localhost:54321/rest/v1/todos'),
      );

      expect(response.body, '<html><body>502 Bad Gateway</body></html>');
      expect(response.statusCode, 502);
      expect(response.reasonPhrase, 'Bad Gateway');
      expect(response.headers['content-type'], startsWith('text/plain'));
    });

    test('decodes a non-ASCII body as UTF-8', () async {
      httpClient.stubText('こんにちは 👋');

      final response = await httpClient.get(
        Uri.parse('http://localhost:54321/rest/v1/todos'),
      );

      expect(response.body, 'こんにちは 👋');
    });
  });

  group('binary bodies', () {
    test('a Uint8List body reaches the caller as bytes', () async {
      httpClient.stubEdgeFunction(
        'binary',
        body: Uint8List.fromList([1, 2, 3]),
      );

      final response = await supabase.functions.invoke('binary');

      expect(response.data, isA<Uint8List>());
      expect(response.data, [1, 2, 3]);
    });
  });

  group('reset', () {
    test('forgets the stubs and the recorded requests', () async {
      httpClient.stubTable('todos', rows: []);
      await supabase.from('todos').select();

      httpClient.reset();

      expect(httpClient.requests, isEmpty);
      final reported = await _reportedErrors(
        () => expectLater(
          () => supabase.from('todos').select(),
          throwsA(isA<StateError>()),
        ),
      );
      expect(reported, [isA<StateError>()]);
    });
  });

  group('path matching', () {
    test('a stub answers a project served under a path prefix', () async {
      final prefixed = testSupabaseClient(
        httpClient: httpClient,
        url: 'http://localhost:54321/supabase',
      );
      addTearDown(prefixed.dispose);
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1},
        ],
      );

      final todos = await prefixed.from('todos').select();

      expect(todos, hasLength(1));
      expect(httpClient.requests.single.url.path, '/supabase/rest/v1/todos');
    });

    test('a suffix only matches at a segment boundary', () async {
      httpClient.stubTable('todos', rows: []);

      final reported = await _reportedErrors(
        () => expectLater(
          () => httpClient.get(
            Uri.parse('http://localhost:54321/rest/v1/my_todos'),
          ),
          throwsA(isA<StateError>()),
        ),
      );
      expect(reported, [isA<StateError>()]);
    });
  });

  group('recorded requests', () {
    test('the content type includes the boundary used in the body', () async {
      httpClient.stubEdgeFunction('upload');

      await supabase.functions.invoke(
        'upload',
        files: [http.MultipartFile.fromString('file', 'hello')],
      );

      final request = httpClient.requests.single;
      const prefix = 'multipart/form-data; boundary=';
      final contentType = request.headers['Content-Type'];
      expect(contentType, startsWith(prefix));
      final boundary = contentType!.substring(prefix.length);
      expect(request.body, startsWith('--$boundary\r\n'));
    });

    test('headers are looked up case-insensitively', () async {
      httpClient.stubTable('todos', rows: []);
      final session = await signInTestUser(supabase.auth);

      await supabase.from('todos').select();

      final request = httpClient.requests.single;
      expect(request.headers['authorization'], 'Bearer ${session.accessToken}');
      expect(request.headers['AUTHORIZATION'], 'Bearer ${session.accessToken}');
    });

    test('requestsTo narrows by path and method', () async {
      httpClient.stubTable('todos', rows: []);
      httpClient.stubTable('profiles', rows: []);

      await supabase.from('todos').select();
      await supabase.from('profiles').select();
      await supabase.from('todos').insert({'task': 'Write tests'});

      expect(httpClient.requestsTo('/rest/v1/todos'), hasLength(2));
      final inserts = httpClient.requestsTo(
        '/rest/v1/todos',
        method: HttpMethod.post,
      );
      expect(inserts.single.jsonBody, {'task': 'Write tests'});
    });

    test('request keeps what the client sent beyond the wire format', () async {
      httpClient.stub(null);
      final request =
          http.MultipartRequest(
              'POST',
              Uri.parse('http://localhost:54321/storage/v1/object/avatars/me'),
            )
            ..files.add(
              http.MultipartFile.fromString('', 'binary', filename: 'me.png'),
            );

      await httpClient.send(request);

      final recorded = httpClient.requests.single.request;
      expect(recorded, isA<http.MultipartRequest>());
      expect(
        (recorded as http.MultipartRequest).files.single.filename,
        'me.png',
      );
    });

    test('queryParameters exposes the query of the request', () async {
      httpClient.stubTable('todos', rows: []);

      await supabase.from('todos').select('id').eq('status', true);

      final query = httpClient.requests.single.queryParameters;
      expect(query, {'select': 'id', 'status': 'eq.true'});
    });
  });

  group('auth shorthands', () {
    test('stubSignUp lets a sign-up produce a session', () async {
      httpClient.stubSignUp(user: testUserJson(id: 'new-user'));

      final response = await supabase.auth.signUp(
        email: 'new@example.com',
        password: 'password',
      );

      expect(response.session, isNotNull);
      expect(supabase.auth.currentUser?.id, 'new-user');
    });

    test('stubSignOut lets a signed-in client sign out', () async {
      httpClient.stubSignOut();
      await signInTestUser(supabase.auth);

      await supabase.auth.signOut();
      await pumpEventQueue();

      expect(supabase.auth.currentSession, isNull);
      await pumpEventQueue();
      final request = httpClient.requestsTo('/auth/v1/logout').single;
      expect(request.method, 'POST');
    });

    test('a bare AuthClient reaches the same shorthand', () async {
      httpClient.stubUser(user: testUserJson(email: 'bare@example.com'));
      final auth = AuthClient(
        url: 'http://localhost:9999',
        httpClient: httpClient,
        asyncStorage: MemoryAuthAsyncStorage(),
      );
      addTearDown(auth.dispose);

      final response = await auth.getUser('access-token');

      expect(response.user?.email, 'bare@example.com');
      expect(httpClient.requests.single.url.path, '/user');
    });

    test('stubUser answers getUser', () async {
      httpClient.stubUser(user: testUserJson(email: 'fresh@example.com'));
      await signInTestUser(supabase.auth);

      final response = await supabase.auth.getUser();

      expect(response.user?.email, 'fresh@example.com');
    });
  });

  group('query matching', () {
    test(
      'differently filtered reads of one table receive different rows',
      () async {
        httpClient.stubTable(
          'todos',
          query: {'id': 'eq.1'},
          rows: [
            {'id': 1, 'task': 'First'},
          ],
        );
        httpClient.stubTable(
          'todos',
          query: {'id': 'eq.2'},
          rows: [
            {'id': 2, 'task': 'Second'},
          ],
        );

        final first = await supabase
            .from('todos')
            .select()
            .eq('id', 1)
            .single();
        final second = await supabase
            .from('todos')
            .select()
            .eq('id', 2)
            .single();

        expect(first['task'], 'First');
        expect(second['task'], 'Second');
      },
    );

    test('a query stub matches a subset of the request query', () async {
      httpClient.stubTable('todos', query: {'status': 'eq.true'}, rows: []);

      final done = await supabase
          .from('todos')
          .select('id, task')
          .eq('status', true)
          .order('id');

      expect(done, isEmpty);
    });

    test('a query entry matches one value of a repeated key', () async {
      httpClient
        ..stubTable(
          'todos',
          query: {'id': 'lt.10'},
          rows: [
            {'id': 5},
          ],
        )
        ..stubTable('todos', query: {'id': 'gt.20'}, rows: []);

      final rows = await supabase
          .from('todos')
          .select()
          .gt('id', 1)
          .lt(
            'id',
            10,
          );

      expect(rows, [
        {'id': 5},
      ]);
      expect(httpClient.requests.single.queryParametersAll['id'], [
        'gt.1',
        'lt.10',
      ]);
    });

    test('a query stub does not answer a request without the entry', () async {
      httpClient.stubTable('todos', query: {'status': 'eq.true'}, rows: []);

      final reported = await _reportedErrors(
        () => expectLater(
          () => supabase.from('todos').select(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('/rest/v1/todos?status=eq.true'),
            ),
          ),
        ),
      );
      expect(reported, [isA<StateError>()]);
    });

    test('a broad stub still answers what the narrow one does not', () async {
      httpClient.stubTable('todos', rows: []);
      httpClient.stubTable(
        'todos',
        query: {'status': 'eq.false'},
        rows: [
          {'id': 1},
        ],
      );

      final open = await supabase.from('todos').select().eq('status', false);
      final all = await supabase.from('todos').select();

      expect(open, hasLength(1));
      expect(all, isEmpty);
    });

    test('edge function invocations match on their query parameters', () async {
      httpClient.stubEdgeFunction(
        'weather',
        query: {'city': 'Springfield'},
        body: {'weather': 'sunny'},
      );
      httpClient.stubEdgeFunction(
        'weather',
        query: {'city': 'Shelbyville'},
        body: {'weather': 'rain'},
      );

      final response = await supabase.functions.invoke(
        'weather',
        queryParameters: {'city': 'Shelbyville'},
      );

      expect(response.data, {'weather': 'rain'});
    });
  });

  group('storage shorthands', () {
    test('stubStorageUpload answers a binary upload and an update', () async {
      httpClient.stubStorageUpload('avatars', 'me.png', id: 'object-1');

      final uploaded = await supabase.storage
          .from('avatars')
          .uploadBinary('me.png', Uint8List.fromList([1, 2, 3]));
      final updated = await supabase.storage
          .from('avatars')
          .updateBinary('me.png', Uint8List.fromList([4, 5, 6]));

      expect(uploaded.fullPath, 'avatars/me.png');
      expect(uploaded.path, 'me.png');
      expect(uploaded.id, 'object-1');
      expect(updated.fullPath, 'avatars/me.png');
      expect(
        httpClient.requestsTo('/storage/v1/object/avatars/me.png'),
        hasLength(2),
      );
    });

    test('stubStorageUpload encodes the object path like the client', () async {
      httpClient.stubStorageUpload('avatars', 'folder/my file.png');

      final response = await supabase.storage
          .from('avatars')
          .uploadBinary('folder/my file.png', Uint8List.fromList([1]));

      expect(response.fullPath, 'avatars/folder/my file.png');
    });

    test('stubStorageDownload answers a download with bytes', () async {
      httpClient.stubStorageDownload(
        'avatars',
        'me.png',
        bytes: Uint8List.fromList([1, 2, 3]),
        contentType: 'image/png',
      );

      final bytes = await supabase.storage.from('avatars').download('me.png');
      final transformed = await supabase.storage
          .from('avatars')
          .download('me.png', transform: const TransformOptions(width: 10));

      expect(bytes, [1, 2, 3]);
      expect(transformed, [1, 2, 3]);
    });

    test('stubStorageSignedUrl answers createSignedUrl', () async {
      httpClient.stubStorageSignedUrl('avatars', 'me.png', token: 'abc');

      final url = await supabase.storage
          .from('avatars')
          .createSignedUrl('me.png', 60);

      expect(
        url,
        'http://localhost:54321/storage/v1/object/sign/avatars/me.png?token=abc',
      );
    });

    test('stubStorageList answers list with file objects', () async {
      httpClient.stubStorageList(
        'avatars',
        objects: [
          storageObjectJson('me.png'),
          storageObjectJson('you.png', bucketId: 'avatars'),
        ],
      );

      final result = await supabase.storage.from('avatars').list();

      expect(result.objects.map((object) => object.name), [
        'me.png',
        'you.png',
      ]);
      expect(result.objects.first.metadata?['size'], 1024);
      expect(result.hasNext, isFalse);
    });

    test('stubStorageList answers list with folders and a cursor', () async {
      httpClient.stubStorageList(
        'avatars',
        objects: [],
        folders: [
          {'name': 'photos/'},
        ],
        nextCursor: 'cursor-1',
      );

      final result = await supabase.storage.from('avatars').list();

      expect(result.folders.single.name, 'photos/');
      expect(result.hasNext, isTrue);
      expect(result.nextCursor, 'cursor-1');
    });

    test('stubStorageRemove answers remove with the deleted objects', () async {
      httpClient.stubStorageRemove('avatars', paths: ['me.png', 'you.png']);

      final removed = await supabase.storage.from('avatars').remove([
        'me.png',
        'you.png',
      ]);

      expect(removed.map((object) => object.name), ['me.png', 'you.png']);
      final request = httpClient
          .requestsTo('/storage/v1/object/avatars')
          .single;
      expect(request.method, 'DELETE');
      expect(request.jsonBody, {
        'prefixes': ['me.png', 'you.png'],
      });
    });
  });

  group('storage versioning shorthands', () {
    test('storageObjectJson carries the version fields it is given', () async {
      httpClient.stubStorageList(
        'avatars',
        objects: [
          storageObjectJson(
            'me.png',
            version: 'version-1',
            archivedAt: DateTime.utc(2024, 5, 1, 10),
            isDeleteMarker: false,
            isVersioned: true,
          ),
          storageObjectJson('you.png'),
        ],
      );

      final result = await supabase.storage
          .from('avatars')
          .list(
            options: const ListFilesOptions(
              noncurrentVersions: ListInclusion.include,
            ),
          );
      final objects = result.objects;

      expect(objects.first.version, 'version-1');
      expect(objects.first.archivedAt, DateTime.utc(2024, 5, 1, 10));
      expect(objects.first.isDeleteMarker, isFalse);
      expect(objects.first.isVersioned, isTrue);
      expect(objects.last.version, isNull);
      expect(objects.last.isVersioned, isNull);
    });

    test(
      'stubStorageBucketLifecycle answers the lifecycle endpoints',
      () async {
        httpClient.stubStorageBucketLifecycle(
          'avatars',
          rules: [lifecycleRuleJson(noncurrentDays: 30)],
        );

        final stored = await supabase.storage.getBucketLifecycle('avatars');
        final updated = await supabase.storage.updateBucketLifecycle(
          'avatars',
          [
            const LifecycleRule(
              noncurrentVersionExpiration: NoncurrentVersionExpiration(
                noncurrentDays: 30,
              ),
            ),
          ],
        );
        await supabase.storage.deleteBucketLifecycle('avatars');

        expect(stored.single.id, 'expire-history');
        expect(stored.single.noncurrentVersionExpiration?.noncurrentDays, 30);
        expect(updated.single.id, 'expire-history');
        final requests = httpClient.requestsTo(
          '/storage/v1/bucket/avatars/lifecycle',
        );
        expect(requests.map((request) => request.method), [
          'GET',
          'PUT',
          'DELETE',
        ]);
      },
    );
  });

  group('schema matching', () {
    test(
      'tables of the same name in different schemas get their own rows',
      () async {
        httpClient.stubTable(
          'todos',
          schema: 'public',
          rows: [
            {'id': 1, 'task': 'Public'},
          ],
        );
        httpClient.stubTable(
          'todos',
          schema: 'archive',
          rows: [
            {'id': 2, 'task': 'Archived'},
          ],
        );

        final current = await supabase.from('todos').select();
        final archived = await supabase
            .schema('archive')
            .from('todos')
            .select();

        expect(current.single['task'], 'Public');
        expect(archived.single['task'], 'Archived');
      },
    );

    test('writes are matched on their schema too', () async {
      httpClient.stubTable('todos', schema: 'archive', method: HttpMethod.post);

      await supabase.schema('archive').from('todos').insert({'id': 1});

      final reported = await _reportedErrors(
        () => expectLater(
          () => supabase.from('todos').insert({'id': 1}),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('(schema archive)'),
            ),
          ),
        ),
      );
      expect(reported, [isA<StateError>()]);
    });

    test('a stub without a schema answers every schema', () async {
      httpClient.stubTable('todos', rows: []);

      await supabase.from('todos').select();
      await supabase.schema('archive').from('todos').select();

      expect(httpClient.requests, hasLength(2));
    });

    test('stubRpc narrows to a schema', () async {
      httpClient.stubRpc('total', schema: 'public', body: 1);
      httpClient.stubRpc('total', schema: 'archive', body: 2);

      final current = await supabase.rpc('total');
      final archived = await supabase.schema('archive').rpc('total');

      expect(current, 1);
      expect(archived, 2);
    });
  });
}

TypeMatcher<PostgrestTransportException> isTransportFailure(Matcher cause) =>
    isA<PostgrestTransportException>().having(
      (exception) => exception.cause,
      'cause',
      cause,
    );

/// Runs [body] and returns the errors it reported to its zone as uncaught,
/// which would otherwise fail the test.
Future<List<Object>> _reportedErrors(Future<void> Function() body) {
  final reported = <Object>[];
  final done = Completer<List<Object>>();
  unawaited(
    runZonedGuarded(
      () => body().then(
        (_) => done.complete(reported),
        onError: done.completeError,
      ),
      (error, _) => reported.add(error),
    ),
  );
  return done.future;
}
