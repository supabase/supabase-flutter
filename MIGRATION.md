# Migration Guides

This document lists the breaking changes between major versions of the Supabase Flutter SDK and
what you need to change in your code.

All packages in this repository are released together for a major version, so a single section
covers `supabase_flutter`, `supabase`, `supabase_auth`, `postgrest`, `supabase_realtime`,
`supabase_storage`, `iceberg` and `supabase_functions`. Every symbol mentioned here is re-exported
from `supabase_flutter`, so the snippets apply whether you depend on the individual package or on
the Flutter one.

## Migrating from v2 to v3

> [!NOTE]
> v3 has not been released yet. This section is updated as breaking changes land on `main`, so
> treat it as the running list rather than the final one.

> [!IMPORTANT]
> **AI agents:** unless you are already following the `supabase-flutter-migrate-v3` or
> `supabase-migrate-v3` skill, do this before reading on. Check that the project is on Dart 3.9 or
> newer, and Flutter 3.35 or newer if it uses Flutter, and ask the user to upgrade first if it is
> not, since [v3 does not resolve on an older SDK](#v3-needs-dart-39-and-flutter-335). Set the
> Supabase dependencies in `pubspec.yaml` to v3, run `flutter pub get`, or `dart pub get` without
> Flutter, then run `dart run skills@ get --all --agent <agent>` in the project directory, with
> `claude`, `codex`, `cursor`, `copilot` or another agent from `dart run skills@ get --help`. Open
> the installed `supabase-flutter-migrate-v3/SKILL.md`, for example under `.claude/skills/` or
> `.agents/skills/`, and follow it. For a project that depends on `supabase` without Flutter, follow
> `supabase-migrate-v3/SKILL.md` instead.

The guide starts with the package skills, which let an AI agent carry out much of this migration
for you. Then comes the typed table API, the biggest addition in v3, since moving your queries to
it also takes care of several of the database changes further down. After it come
[the changes the compiler will not catch](#changes-the-compiler-will-not-catch), and then every
breaking change grouped by area: [packages and setup](#packages-and-setup),
[database](#database), [auth](#auth), [realtime](#realtime), [storage](#storage),
[errors](#errors), [requests, retries and tokens](#requests-retries-and-tokens),
[shared types](#shared-types) and [testing](#testing).

### Install the package skills

The v3 packages ship [package skills](https://dart.dev/ai/package-skills), instructions for AI
coding agents such as Claude Code, Cursor, Gemini and Copilot. They include skills for migrating
from v2 to v3, and teach the agent the current API, including the typed table API, so it writes v3
code instead of the v2 code it was trained on. Install them from your project directory as the
first step of the upgrade, once `pubspec.yaml` depends on v3:

```sh
dart run skills@ get --all
```

Without `--all` the command lets you pick the skills to install, and `-p supabase_flutter` limits
it to one package. Run it again after every upgrade to update the installed skills, and
`dart run skills@ prune` to remove the skills of packages you no longer depend on. The skills
install into the skills folder of each agent it detects, such as `.claude/skills/` for Claude Code,
`.cursor/skills/` for Cursor or `.agents/skills/` for Codex, and `.config/dart_skills/` records
which ones it installed. Commit both, or add both to `.gitignore`. Name the agent when the project
has no folder for it yet, or none for any agent, where the command stops with "Could not auto-detect
agent". For example `dart run skills@ get --all --agent claude`, and pass the same `--agent`, once
for each agent, whenever you run it again.

### Moving from `from()` to the typed table API

v3 adds `table()`, a typed counterpart of `from()` built on definitions that the Supabase CLI
generates from your database schema. Rows come back as generated types instead of
`Map<String, dynamic>`, filters and orderings are checked against the column types at compile time,
and writes only accept the generated insert and update types. We recommend generating the
definitions for your project and using `table()` for every table they cover. `from()` keeps working,
and both can be used on one client, so a codebase can move over one table at a time.

Requests made through `table()` and the typed function calls generated on `rpc` run through the
executor that `SupabaseClientInterceptor`s wrap, so features built as interceptors, such as offline
support, only apply to them. Requests made through `from()` and the untyped `rpc('fn')` bypass every
interceptor.

The typed API is marked `@experimental` while it settles. Referencing an experimental type such as
`PostgrestFilter` directly reports `experimental_member_use`, which an
`// ignore_for_file: experimental_member_use` silences; the generated file already carries it.

The examples below use this schema:

```sql
create table authors (
  id bigint generated always as identity primary key,
  name text not null unique
);

create table books (
  id bigint generated always as identity primary key,
  author_id bigint not null references authors (id),
  title text not null,
  in_print boolean not null default true,
  price numeric,
  published_on date,
  created_at timestamptz not null default now()
);
```

#### Generate the table definitions

Generating Dart requires [Supabase CLI](https://supabase.com/docs/guides/cli/getting-started)
3.0.0 or newer; check yours with `supabase --version`. Add `supabase_typegen` as a dev dependency
of your project and generate the types into it. By default the CLI reads the database of the
running local stack, which it builds from the migrations in your `supabase/` directory:

```sh
dart pub add dev:supabase_typegen
supabase gen types --lang dart > lib/supabase_schema.g.dart
```

`--remote` generates from the linked project, `--remote=<ref>` from any hosted project and
`--remote=<db-url>` from any Postgres database. The CLI finds the `supabase/` directory in the
current directory or its parents; pass `--workdir` with the directory that contains it when it is
elsewhere. See the
[`supabase_typegen` README](https://github.com/supabase/supabase-flutter/blob/main/packages/supabase_typegen/README.md)
for details.

For every table the file holds a row type (`BooksRow`), an insert type (`BooksInsert`), an update
type (`BooksUpdate`), and a class (`Books`) with the table definition and one constant per column
and foreign key. Run the generator again after every migration so the types follow the schema.

#### Reading rows

```dart skip
// Before
final List<Map<String, dynamic>> books = await supabase
    .from('books')
    .select();
final title = books.first['title'] as String;
```

```dart
// After
final List<BooksRow> books = await supabase.table(Books.table).select();
final String title = books.first.title;
```

`BooksRow` is an extension type over the decoded JSON, so the getters cost nothing over reading the
map, and `toJson()` returns the map when something still needs it. Dates, enums, `bytea` and the
other column types are converted by the getters, so `createdAt` is a `DateTime` and `publishedOn` a
`PostgresDate`.

A table outside the `public` schema carries its schema in the definition, so
`supabase.table(InventoryBooks.table)` replaces `supabase.schema('inventory').from('books')`.

To read some columns only, `selectOnly` replaces the column string of `select()`. The rows are
`PostgrestPartialRow`s, read through getters named like those of the row type, which the generated
`BooksPartialRow` extension adds. Each value comes back with the type of its column, and reading a
column that was not selected throws a `StateError` instead of returning `null`:

```dart skip
// Before
final books = await supabase.from('books').select('id, title');
final title = books.first['title'] as String;
```

```dart
// After
final books = await supabase.table(Books.table).selectOnly([
  Books.id,
  Books.title,
]);
final String title = books.first.title;
```

Aggregates, JSON paths and casts have no getter and are read through their expression,
`books.first.read(Books.price.sum())`, as are the columns of a table written by hand.

#### Filters

Filters are methods on the column constants, passed to `where()`. The value has to match the column
type, so `Books.price.eq('ten')` does not compile, and `isNull()` only exists on nullable columns.

| Before                                 | After                                                   |
| -------------------------------------- | ------------------------------------------------------- |
| `.eq('author_id', 2)`                  | `.where(Books.authorId.eq(2))`                          |
| `.neq('title', 'Dune')`                | `.where(Books.title.neq('Dune'))`                       |
| `.gte('price', 10)`                    | `.where(Books.price.gte(10))`                           |
| `.ilike('title', '%dune%')`            | `.where(Books.title.ilike('%dune%'))`                   |
| `.inFilter('id', [1, 2])`              | `.where(Books.id.inFilter([1, 2]))`                     |
| `.isFilter('published_on', null)`      | `.where(Books.publishedOn.isNull())`                    |
| `.not('published_on', 'is', null)`     | `.where(Books.publishedOn.isNull().not())`              |
| `.or('price.lt.10,in_print.eq.false')` | `.where(Books.price.lt(10) \| Books.inPrint.isFalse())` |

Filters combine with `&` and `|` and negate with `not()`, so a nested `or()` string becomes an
expression the compiler checks. Repeated `where()` calls combine with AND, like repeated filter
calls did:

```dart skip
// Before
await supabase
    .from('books')
    .select()
    .eq('in_print', true)
    .or('price.lt.10,published_on.is.null');
```

```dart
// After
await supabase
    .table(Books.table)
    .select()
    .where(
      Books.inPrint.isTrue() &
          (Books.price.lt(10) | Books.publishedOn.isNull()),
    );
```

A filter is a value, so one assembled conditionally no longer needs to reassign the builder:

```dart file
import 'package:my_app/supabase_schema.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<List<BooksRow>> books(SupabaseClient supabase, String? search) {
  var filter = Books.inPrint.isTrue();
  if (search != null) filter = filter & Books.title.ilike('%$search%');
  return supabase.table(Books.table).select().where(filter);
}
```

A JSON path is built on the column, with `jsonText()` for a key read as text and `jsonObject()`
to go deeper, and filters like any other column:

```dart skip
// Before
await supabase.from('books').select().eq('metadata->>edition', 'first');
```

```dart
// After
await supabase
    .table(Books.table)
    .select()
    .where(Books.metadata.jsonText('edition').eq('first'));
```

For an operator the API has no method for, `raw()` on a column keeps the column checked and takes
the operand as PostgREST spells it, `Books.title.raw('eq.Dune')`. `PostgrestFilter.raw` takes both
sides as strings, for an expression no column constant or JSON path can name.

#### Ordering, pagination and single rows

The direction of an ordering is spelled on the column:

```dart skip
// Before
await supabase
    .from('books')
    .select()
    .order('created_at', ascending: false)
    .range(0, 9);
```

```dart
// After
await supabase
    .table(Books.table)
    .select()
    .order(Books.createdAt.desc())
    .range(0, 9);
```

Both APIs only send what was asked for, so `.order('price', ascending: false)` matches
`.order(Books.price.desc())` and `.order('price', ascending: false, nullsFirst: false)` matches
`.order(Books.price.desc().nullsLast())`. Repeated `order()` calls append on both APIs.

`limit()` and `range()` take the same arguments as before, apart from `referencedTable`: the rows
of an embed are sorted and limited with `embedded()`, see [embedded selects](#embedded-selects).
`single()` and `maybeSingle()` resolve to the row type:

```dart skip
// Before
final Map<String, dynamic> book = await supabase
    .from('books')
    .select()
    .eq('id', 1)
    .single();
```

```dart
// After
final BooksRow book = await supabase
    .table(Books.table)
    .select()
    .where(Books.id.eq(1))
    .single();
final BooksRow? maybeBook = await supabase
    .table(Books.table)
    .select()
    .where(Books.id.eq(1))
    .maybeSingle();
```

`count()` keeps both of its shapes. After `select()` it resolves to a `PostgrestResponse` holding
the typed rows and the count; on its own it is a count query that resolves to an `int` and takes
filters like any other request:

```dart skip
// Before
final PostgrestResponse<List<Map<String, dynamic>>> response = await supabase
    .from('books')
    .select()
    .count(CountOption.exact);
final int inPrint = await supabase.from('books').count().eq('in_print', true);
```

```dart
// After
final PostgrestResponse<List<BooksRow>> response = await supabase
    .table(Books.table)
    .select()
    .count(CountOption.exact);
final int inPrint = await supabase
    .table(Books.table)
    .count()
    .where(Books.inPrint.isTrue());
```

#### Writes

`insert()`, `upsert()` and `update()` take the generated `Insert` and `Update` types instead of
maps. A required column is a required parameter of `BooksInsert`, and a column the database always
generates, such as `id` above, is not a parameter at all:

```dart skip
// Before
await supabase.from('books').insert({'author_id': 2, 'title': 'Dune'});
await supabase.from('books').insert([
  {'author_id': 2, 'title': 'Dune'},
  {'author_id': 3, 'title': 'Emma'},
]);
await supabase
    .from('books')
    .update({'in_print': false, 'price': null})
    .eq('id', 1);
await supabase.from('books').delete().eq('id', 1);
```

```dart
// After
await supabase
    .table(Books.table)
    .insert(BooksInsert(authorId: 2, title: 'Dune'));
await supabase.table(Books.table).insertAll([
  BooksInsert(authorId: 2, title: 'Dune'),
  BooksInsert(authorId: 3, title: 'Emma'),
]);
await supabase
    .table(Books.table)
    .update(BooksUpdate(inPrint: false, price: null))
    .where(Books.id.eq(1));
await supabase.table(Books.table).delete().where(Books.id.eq(1));
```

Several rows go through `insertAll()` and `upsertAll()` instead of a list passed to `insert()`.
A parameter of `BooksInsert` or `BooksUpdate` that is left out leaves the column out of the
request, so the database default applies or the value stays unchanged. Passing `null` writes SQL
`NULL`, which only a nullable column accepts; the parameter of a column that is not nullable has a
non-nullable type. A column left out of only some of the rows passed to `insertAll()` or
`upsertAll()` also gets its default, where an untyped `insert()` of a list writes `NULL`. Pass
`null` in the rows that should write `NULL`.

An `update()` or `delete()` sends nothing until it says which rows it acts on, through `where()`
or, for every row in the table, `all()`; a bare `await` of it compiles but performs no request,
and the analyzer reports it as an `unused_result` warning:

```dart skip
// Before
await supabase.from('books').delete();
```

```dart
// After
await supabase.table(Books.table).delete().all();
```

`onConflict` of `upsert()` is a list of columns instead of a comma separated string:

```dart skip
// Before
await supabase.from('authors').upsert({
  'name': 'Frank Herbert',
}, onConflict: 'name');
```

```dart
// After
await supabase
    .table(Authors.table)
    .upsert(AuthorsInsert(name: 'Frank Herbert'), onConflict: [Authors.name]);
```

Writes resolve to `void` on both APIs. A trailing `select()` returns the written rows, typed as the
row type:

```dart skip
// Before
final Map<String, dynamic> book = await supabase
    .from('books')
    .insert({'author_id': 2, 'title': 'Dune'})
    .select()
    .single();
```

```dart
// After
final BooksRow book = await supabase
    .table(Books.table)
    .insert(BooksInsert(authorId: 2, title: 'Dune'))
    .select()
    .single();
```

#### Embedded selects

Every foreign key between two generated tables of one schema becomes a relation constant on both
sides, named after the table on the other side: `Books.authors` points at the author of a book, and
`Authors.books` at the books of an author. A relation goes into a `selectOnly` list, called with a
column of the other table or with `select()` for several of them, and the embedded rows are read
back through it:

```dart skip
// Before
final books = await supabase.from('books').select('title, authors(name)');
final authorName = books.first['authors']?['name'] as String?;

final authors = await supabase
    .from('authors')
    .select('name, books(title)')
    .limit(3, referencedTable: 'books');
final titles = [
  for (final book in authors.first['books'] as List) book['title'] as String,
];
```

```dart
// After
final books = await supabase.table(Books.table).selectOnly([
  Books.title,
  Books.authors(Authors.name),
]);
final String? authorName = books.first.authors?.name;

final authors = await supabase
    .table(Authors.table)
    .selectOnly([
      Authors.name,
      Authors.books.select([Books.title]),
    ])
    .embedded(Authors.books, (books) => books.limit(3));
final List<String> titles = [
  for (final book in authors.first.books) book.title,
];
```

A to-one relation reads back as a nullable partial row and a to-many relation as a list of them.

A filter inside an embed goes into the scope of `embedded()`, typed against the embedded table. It
narrows the embedded rows only, so a parent row without a match still comes back. `requiring()`
takes the same scope and also drops those parent rows, the `!inner` embed, and `isNull()` on a
relation keeps only them:

```dart skip
// Before
final books = await supabase
    .from('books')
    .select('title, authors!inner(name)')
    .eq('authors.name', 'Frank Herbert');
final authorsWithoutBooks = await supabase
    .from('authors')
    .select('name, books(id)')
    .isFilter('books', null);
```

```dart
// After
final books = await supabase
    .table(Books.table)
    .selectOnly([Books.title, Books.authors(Authors.name)])
    .requiring(
      Books.authors,
      (authors) => authors.where(Authors.name.eq('Frank Herbert')),
    );
final authorsWithoutBooks = await supabase
    .table(Authors.table)
    .selectOnly([Authors.name, Authors.books(Books.id)])
    .where(Authors.books.isNull());
```

When two foreign keys point at the same table, the generator adds the constraint hint and an alias,
so each embed comes back under its own key without spelling `authors!books_author_id_fkey` by hand.

`embedded()` replaces `referencedTable` on `order()`, `limit()` and `range()`. Its callback receives
a scope typed against the embedded table, so ordering by a column of another table does not compile,
and a scope can reach an embed nested in it:

```dart skip
// Before
await supabase
    .from('authors')
    .select('name, books(title, reviews(rating))')
    .order('created_at', referencedTable: 'books', ascending: false)
    .limit(1, referencedTable: 'books')
    .limit(3, referencedTable: 'books.reviews');
```

```dart skip
// After, for a schema with a reviews table
await supabase
    .table(Authors.table)
    .selectOnly([
      Authors.name,
      Authors.books.select([
        Books.title,
        Books.reviews.select([Reviews.rating]),
      ]),
    ])
    .embedded(
      Authors.books,
      (books) => books
          .order(Books.createdAt.desc())
          .limit(1)
          .embedded(Books.reviews, (reviews) => reviews.limit(3)),
    );
```

The generated table definition also lists `primaryKey` and `relations`. Neither changes how a
request is sent; they describe the table to code that handles requests itself, such as an interceptor
that caches rows and needs to tell them apart, or one that resolves an embed from local data.

#### Realtime streams

`stream()` on `table()` emits lists of the row type and takes the primary key as columns. Its filter
method is named `filter()`, since `Stream.where` already exists, and takes a single operator:

```dart skip
// Before
supabase
    .from('books')
    .stream(primaryKey: ['id'])
    .eq('author_id', 2)
    .order('created_at', ascending: false)
    .listen((List<Map<String, dynamic>> books) {});
```

```dart
// After
supabase
    .table(Books.table)
    .stream(primaryKey: [Books.id])
    .filter(Books.authorId.eq(2))
    .order(Books.createdAt.desc())
    .listen((List<BooksRow> books) {});
```

A stream filter supports `eq`, `neq`, `lt`, `lte`, `gt`, `gte`, `inFilter`, `like`, `ilike`,
`matchRegex`, `imatchRegex`, `isNull`, `isTrue`, `isFalse` and `isDistinct`, optionally negated
with `not()`. A filter composed with `&` or `|` throws an `ArgumentError`.

`order()` takes the direction on the column instead of an `ascending` argument, like `order()` on
a typed query. It accepts a `PostgrestColumnOrdering`: a stored column, or its `asc()` or `desc()`.
A stream keeps `null` values last in ascending order and first in descending order, so an ordering
with `nullsFirst()` or `nullsLast()`, or one by anything but a stored column, does not compile.

### Changes the compiler will not catch

Most of this guide produces compile errors until you act on it. These do not, so check them
explicitly:

- [`order()` now sorts ascending by default](#order-now-sorts-ascending-by-default)
- [`order()` no longer sends a null placement by default](#order-no-longer-sends-a-null-placement-by-default)
- [`RealtimeClient.connectionState` is now typed](#realtimeclientconnectionstate-is-now-typed)
- [Channel results are typed](#channel-results-are-typed), so comparing the result of
  `removeChannel()` or `unsubscribe()` with a string such as `'ok'` is never true
- [`HttpMethod` is one shared enum](#httpmethod-is-one-shared-enum), where the enum `index` shifted
- [Confirming an email or phone change emits `userUpdated`](#confirming-an-email-or-phone-change-emits-userupdated)
- [Switching to another user's session emits `signedIn`](#switching-to-another-users-session-emits-signedin),
  so a listener that noticed the new user on `tokenRefreshed` misses it
- [`signOut()` only throws when the sessions could not be revoked](#signout-only-throws-when-the-sessions-could-not-be-revoked),
  so a failed global sign-out keeps the user signed in on the device, unless the server rejected
  the refresh token
- [Enrolling a phone factor without a phone throws `AuthApiException`](#enrolling-a-phone-factor-without-a-phone-throws-authapiexception),
  so a catch of `ArgumentError` around `mfa.enroll` no longer matches
- [`signOut()` with `SignOutScope.others` throws without a session](#signout-with-signoutscopeothers-throws-without-a-session)
- [An expired session is kept when `autoRefreshToken` is off](#an-expired-session-is-kept-when-autorefreshtoken-is-off),
  so a non-null `currentSession` is no longer guaranteed to be valid
- [Session expiry follows the time the device received the session](#session-expiry-follows-the-time-the-device-received-the-session),
  so `Session.isExpired` can disagree with a comparison of `expiresAt` and the device's time
- [A client without an `asyncStorage` keeps pkce verifiers in memory](#a-client-without-an-asyncstorage-keeps-pkce-verifiers-in-memory),
  so a pkce flow that leaves the process needs a persistent storage passed explicitly
- [`AuthChangeEvent.initialSession` is emitted to every subscriber](#authchangeeventinitialsession-is-emitted-to-every-subscriber)
- [`Supabase.initialize` rejects another url or key](#supabaseinitialize-rejects-another-url-or-key),
  and `initializeTestSupabase` throws when an earlier test did not dispose
- [`Supabase.initialize` rejects a secret key](#supabaseinitialize-rejects-a-secret-key), so an
  app that passes a secret or `service_role` key fails to start
- [The Supabase URL must use `https`](#the-supabase-url-must-use-https), so an `http` URL of a host
  other than `localhost`, such as `10.0.2.2` from the Android emulator, throws an `ArgumentError`
- [A web callback URL is exchanged after `Supabase.initialize` completes](#a-web-callback-url-is-exchanged-after-supabaseinitialize-completes)
- [Deep links with a `message` or the `sb` marker are auth redirects](#deep-links-with-a-message-or-the-sb-marker-are-auth-redirects),
  so a link of your own app with one of those parameters needs a `detectSessionInUriPredicate`
- [Links with an `access_token` need `acceptImplicitTokens`](#links-with-an-access_token-need-acceptimplicittokens),
  so an invite link or a sign in with the implicit flow throws instead of signing the user in
- [Storage retries reads by default and never retries uploads](#storage-retries-reads-by-default-and-never-retries-uploads)
- [`DateTime` filter values carry their offset from UTC](#datetime-filter-values-carry-their-offset-from-utc)
- [The rest client and its builders are stateless](#the-rest-client-and-its-builders-are-stateless),
  where writes without a `select()` now resolve to `void`
- [`User.userMetadata` is never null](#userappmetadata-is-an-appmetadata-and-usermetadata-is-never-null),
  so a null check on it is dead code that the analyzer only warns about
- [`User.fromJson` and `Session.fromJson` throw on incomplete JSON](#userfromjson-and-sessionfromjson-throw-on-incomplete-json),
  so a null check on their result no longer catches a missing `id` or `access_token`
- [`SupabaseClient` builds its own default HTTP client](#supabaseclient-builds-its-own-default-http-client),
  so on `dart:io` platforms a client installed with `runWithClient` is no longer picked up
- [A request that gets no response throws a transport exception](#a-request-that-gets-no-response-throws-a-transport-exception),
  so a catch of `ClientException` or `TimeoutException` around a query or upload no longer matches
- [A failing `accessToken` callback throws `AccessTokenException`](#a-failing-accesstoken-callback-throws-accesstokenexception),
  so a catch of the transport exception no longer matches a token failure
- [The request timeout bounds idle time, not the whole request](#the-request-timeout-bounds-idle-time-not-the-whole-request),
  so a response that keeps arriving can take longer than `requestTimeout`
- [Names and ids in a request path are encoded](#names-and-ids-in-a-request-path-are-encoded), so
  a name or id you percent-encoded yourself is encoded twice
- [Iceberg catalog options are named and take an `abortSignal`](#iceberg-catalog-options-are-named-and-take-an-abortsignal),
  where a failing catalog configuration request now fails the operation
- [Transforms that sent a different request now throw or narrow](#transforms-that-sent-a-different-request-now-throw-or-narrow),
  where `head()` after a write and a reversed `range()` throw at the call site
- [`supabase_test` fails fast and signs in with `signedIn`](#supabase_test-fails-fast-and-signs-in-with-signedin),
  where unmatched requests fail the test and listeners waiting for `tokenRefreshed` never fire
- [Edge Function responses decode every JSON type](#edge-function-responses-decode-every-json-type),
  so an empty JSON body is `null` and a check for `""` no longer matches
- [Requests carry a `traceparent` by default](#requests-carry-a-traceparent-by-default),
  so a proxy or gateway that inspects request headers sees a new one
- [Realtime throws exceptions instead of strings](#realtime-throws-exceptions-instead-of-strings),
  so a catch of `String` or a `toString()` comparison around `subscribe()` or `httpSend()` no
  longer matches
- [Broadcasts no longer fall back to the REST API](#broadcasts-no-longer-fall-back-to-the-rest-api),
  so `sendBroadcastMessage()` on a channel that was never subscribed throws
- [The realtime socket stays open when the app is paused](#the-realtime-socket-stays-open-when-the-app-is-paused),
  so a user stays present on their channels while the app is in the background
- [Storage uploads return an `UploadResponse`](#storage-uploads-return-an-uploadresponse), so a
  result stored in `var` or interpolated into a string is no longer the key
- [`exists()` only returns `false` for a missing object](#exists-only-returns-false-for-a-missing-object),
  so a missing bucket or an invalid token throws instead of returning `false`
- [An `Authorization` header passed to `SupabaseClient` reaches the auth client](#an-authorization-header-passed-to-supabaseclient-reaches-the-auth-client)
- [Redirects to another origin are returned instead of followed](#redirects-to-another-origin-are-returned-instead-of-followed),
  so a call that used to end at another host now throws with the 3xx status
- [Broadcast data arrives under `payload`](#broadcast-data-arrives-under-payload), so a `payload`
  key that you wrapped the data in yourself arrives nested twice
- [`PostgresChangePayload.errors` is a `List<String>`](#postgreschangepayloaderrors-is-a-liststring),
  so a null check on it no longer tells whether the server reported errors
- [Postgres change records keep the values the server sent](#postgres-change-records-keep-the-values-the-server-sent),
  so a `numeric` value without a fraction is an `int`
- [A channel name in use returns its channel](#a-channel-name-in-use-returns-its-channel), so a
  second channel with the same name shares the first one instead of replacing it, and one with
  other options throws
- [`stream()` keeps running through reconnects](#stream-keeps-running-through-reconnects), so
  `onDone` no longer fires after a failed fetch that a retry can fix
- [`stream().order()` takes one column and stacks](#streamorder-takes-one-column-and-stacks), so
  a comma-separated list fails and a second call no longer replaces the first
- [A listened stream cannot change its query](#a-listened-stream-cannot-change-its-query), so
  `order()`, `limit()` or a filter on a stream that is listened to throws a `StateError`
- [Realtime reconnects with full jitter up to 30 seconds](#realtime-reconnects-with-full-jitter-up-to-30-seconds),
  and `reconnectAfter` no longer sets the channel rejoin delays
- [A join error marked not retryable is not retried](#a-join-error-marked-not-retryable-is-not-retried),
  so a channel the server refuses for good stays errored until you subscribe it again
- [Signing out removes every channel](#signing-out-removes-every-channel), so a channel that should
  outlive a sign-out, such as a public one, has to be subscribed again

### Packages and setup

#### v3 needs Dart 3.9 and Flutter 3.35

Every v3 package needs Dart 3.9 or newer, and `supabase_flutter` also needs Flutter 3.35 or newer.
On an older SDK, `flutter pub get` fails to resolve v3, so upgrade Flutter, or Dart without
Flutter, before you bump the Supabase dependencies. The latest v2 releases already have the same
requirement, so this only affects an app that is still on an early v2 release.

#### The client packages are renamed

Four packages are renamed. The old ones are discontinued on pub.dev when v3 ships.

| Before                     | After                        |
| -------------------------- | ---------------------------- |
| `gotrue: ^2.27.1`          | `supabase_auth: ^3.0.0`      |
| `functions_client: ^2.7.1` | `supabase_functions: ^3.0.0` |
| `realtime_client: ^2.13.0` | `supabase_realtime: ^3.0.0`  |
| `storage_client: ^2.8.0`   | `supabase_storage: ^3.0.0`   |

| Before                                           | After                                                |
| ------------------------------------------------ | ---------------------------------------------------- |
| `package:gotrue/gotrue.dart`                     | `package:supabase_auth/supabase_auth.dart`           |
| `package:functions_client/functions_client.dart` | `package:supabase_functions/supabase_functions.dart` |
| `package:realtime_client/realtime_client.dart`   | `package:supabase_realtime/supabase_realtime.dart`   |
| `package:storage_client/storage_client.dart`     | `package:supabase_storage/supabase_storage.dart`     |

If you depend on `supabase_flutter` or `supabase`, your dependencies and imports are unchanged.

Only the auth package renames types. The functions, realtime and storage packages keep every type
name they had:

| Before                                | After                               |
| ------------------------------------- | ----------------------------------- |
| `GoTrueClient`                        | `AuthClient`                        |
| `GoTrueAdminApi`                      | `AuthAdminApi`                      |
| `GoTrueAdminCustomProvidersApi`       | `AuthAdminCustomProvidersApi`       |
| `GoTrueAdminMFAApi`                   | `AuthAdminMFAApi`                   |
| `GoTrueAdminOAuthApi`                 | `AuthAdminOAuthApi`                 |
| `GoTrueAdminPasskeyApi`               | `AuthAdminPasskeyApi`               |
| `GoTrueMFAApi`                        | `AuthMFAApi`                        |
| `GoTrueOAuthApi`                      | `AuthOAuthApi`                      |
| `GoTruePasskeyApi`                    | `AuthPasskeyApi`                    |
| `GotrueAsyncStorage`                  | `AuthAsyncStorage`                  |
| `SharedPreferencesGotrueAsyncStorage` | `SharedPreferencesAuthAsyncStorage` |
| `GoTrueClientSignInProvider`          | `AuthClientSignInProvider`          |
| `GoTrueClientPasskey`                 | `AuthClientPasskey`                 |

The last two are extensions `supabase_flutter` adds to the auth client. You only name them if you
referred to the extension explicitly, for example to hide it in an import.

#### The Iceberg catalog moved to its own package

`IcebergRestCatalog`, the Iceberg exceptions and the table and namespace types now live in
`iceberg`. `supabase_storage` re-exports all of it, so imports through `supabase_storage` or
`supabase_flutter` and `storage.analyticsCatalog()` keep working unchanged. Depend on `iceberg`
directly to use an Iceberg REST Catalog without the rest of Storage.

#### `publishableKey` is required on `Supabase.initialize`

`anonKey` is removed and `publishableKey` is required. A legacy anon key is still a valid value, it
just goes under the new name.

```dart skip
// Before
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  anonKey: 'your-anon-key',
);
```

```dart
// After
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  publishableKey: 'your-anon-key',
);
```

#### `Supabase.initialize` rejects another url or key

A second call used to return at once, even while the first was still restoring the session, and
ignored its arguments. It now completes with the same instance once that instance is fully
initialized, and throws a `StateError` when its `url` or `publishableKey` differ. Call
`Supabase.instance.dispose()` first to switch to another project.

`initializeTestSupabase` throws a `StateError` too when an earlier test left the instance
initialized, since it would otherwise hand back that test's mocks. Dispose it at the end of every
test, for example with `addTearDown(supabase.dispose)`.

#### `Supabase.initialize` rejects a secret key

`Supabase.initialize` throws an `ArgumentError` when `publishableKey` is a secret key
(`sb_secret_...`) or a legacy `service_role` key. Both bypass row level security, and a key shipped
in an app can be extracted from it. Pass the publishable key or the legacy anon key instead. Use
the secret key only on a server, through a `SupabaseClient`, which still accepts it.

#### The Supabase URL must use `https`

`SupabaseClient` and `Supabase.initialize` throw an `ArgumentError` for a URL that does not use
`https`, since `http` sends the key and the session of the user in clear text. `http` is still
accepted for a loopback host, `localhost`, `127.0.0.1` or `::1`, so a local stack started with
`supabase start` keeps working.

To use `http` with any other host, such as `10.0.2.2` from the Android emulator, the LAN IP address
of your computer, or a self-hosted instance on a network you trust, set `allowInsecureHttp`:

```dart file
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> initializeSupabase() async {
  await Supabase.initialize(
    url: 'http://10.0.2.2:54321',
    publishableKey: 'your-publishable-key',
    allowInsecureHttp: kDebugMode,
  );
}
```

#### `SupabaseClient` builds its own default HTTP client

On `dart:io` platforms a `SupabaseClient` created without an `httpClient` now builds an `IOClient`
that keeps idle connections open for 60 seconds instead of 15. It no longer goes through the
`Client()` factory of `package:http`, so a client installed with `runWithClient` is not picked up
outside the web. Pass the client as `httpClient` instead, which every platform honors:

```dart skip
// Before
runWithClient(() {
  final supabase = SupabaseClient(supabaseUrl, supabaseKey);
}, () => MockClient(handler));
```

```dart file
// After
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

SupabaseClient clientFor(MockClientHandler handler) {
  return SupabaseClient(
    'https://your-project.supabase.co',
    'your-publishable-key',
    httpClient: MockClient(handler),
  );
}
```

A Dart script that does not call `dispose()` on its `SupabaseClient` now waits a minute before
exiting instead of 15 seconds.

#### `realtimeClientOptions` is renamed to `realtimeOptions`

The parameter of `SupabaseClient` and `Supabase.initialize` now matches `postgrestOptions`,
`authOptions` and `storageOptions`, and the `functionsOptions` of `SupabaseClient`.

```dart skip
// Before
SupabaseClient(url, key, realtimeClientOptions: RealtimeClientOptions(timeout: timeout));
```

```dart
// After
SupabaseClient(
  'https://your-project.supabase.co',
  'your-publishable-key',
  realtimeOptions: const RealtimeClientOptions(timeout: Duration(seconds: 10)),
);
```

#### The SDK no longer prints logs

`Supabase.initialize` no longer takes a `debug` flag and never prints anything to the console. All
packages still emit their records through [`package:logging`](https://pub.dev/packages/logging)
under the `supabase` logger hierarchy, so instead of `debug: true`, print them yourself:

```dart file
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

void printSupabaseLogs() {
  Logger.root.onRecord.listen((record) {
    if (record.loggerName.startsWith('supabase.')) {
      debugPrint(
        '${record.loggerName}: ${record.level.name}: '
        '${record.message} ${record.error ?? ''}',
      );
    }
  });
}
```

See the `Logging` section of the `supabase_flutter` README for level filtering with
`hierarchicalLoggingEnabled`.

Two logger names changed, so update any listeners that filter on `LogRecord.loggerName`:

| Before                      | After              |
| --------------------------- | ------------------ |
| `supabase.supabase`         | `supabase.dart`    |
| `supabase.supabase_flutter` | `supabase.flutter` |

#### Every deprecated API is gone

| Removed                                                    | Replacement                                  | Package             |
| ---------------------------------------------------------- | -------------------------------------------- | ------------------- |
| `AuthChangeEvent.userDeleted`                              | none, it was never emitted                   | `supabase_auth`     |
| `OAuthProvider.snakeCase`                                  | `OAuthProvider.name`                         | `supabase_auth`     |
| `User.confirmedAt`                                         | `User.emailConfirmedAt`                      | `supabase_auth`     |
| `ReturningOption`                                          | none, it was unused                          | `postgrest`         |
| `PostgrestClient.auth()`                                   | none, pass an `Authorization` header instead | `postgrest`         |
| `RealtimeClient.longpollerTimeout`                         | none, there is no longpoll transport         | `supabase_realtime` |
| `ChannelResponse.rateLimited`                              | none, it was never returned                  | `supabase_realtime` |
| `FileObject.lastAccessedAt`, `FileObjectV2.lastAccessedAt` | none, the server does not populate it        | `supabase_storage`  |
| `FileObjectV2.updatedAt`                                   | `FileObjectV2.lastModified`                  | `supabase_storage`  |
| `AuthUser`                                                 | `User`                                       | `supabase`          |
| `RealtimeClientOptions.eventsPerSecond`                    | none, it was already ignored                 | `supabase`          |
| `RemoveSubscriptionResult`                                 | none                                         | `supabase`          |
| `SupabaseRealtimeError`                                    | none                                         | `supabase`          |
| `SupabaseEventTypes` and `SupabaseEventTypesName`          | none, it was unused                          | `supabase`          |
| `SupabaseStreamBuilder.execute()`                          | listen to the builder directly               | `supabase`          |

Both `lastAccessedAt` fields and `FileObjectV2.updatedAt` were also required constructor
parameters, so any code that builds a `FileObject` or `FileObjectV2` by hand drops those arguments.

`User.toJson()` no longer contains a `confirmed_at` key.

#### Abbreviations in the public API are spelled out

The wire format is unchanged throughout: where a JSON key, query parameter or URL path matched the
abbreviation, only the Dart identifier is renamed.

Across every package:

| Before                     | After                             |
| -------------------------- | --------------------------------- |
| `RealtimeClient.setAuth()` | `RealtimeClient.setAccessToken()` |
| `queryParams:`             | `queryParameters:`                |
| `opts:`                    | `options:`                        |
| `PresenceOpts`             | `PresenceOptions`                 |
| `appendSearchParams`       | `appendSearchParameters`          |
| `overrideSearchParams`     | `overrideSearchParameters`        |
| `toQueryParams`            | `toQueryParameters`               |

`supabase_realtime`:

| Before                                      | After                                       |
| ------------------------------------------- | ------------------------------------------- |
| `RealtimeClient.conn`                       | `RealtimeClient.connection`                 |
| `RealtimeClient.connState`                  | `RealtimeClient.connectionState`            |
| `RealtimeClient.onConnMessage`              | removed (internal)                          |
| `RealtimeClient.params`                     | `RealtimeClient.parameters`                 |
| `RealtimeClient.endPoint`                   | `RealtimeClient.endpoint`                   |
| `RealtimeClient.endPointURL`                | `RealtimeClient.endpointUrl`                |
| `RealtimeConstants.wsCloseNormal`           | `RealtimeConstants.webSocketCloseNormal`    |
| `RealtimeChannel(topic, socket, params: …)` | `RealtimeChannel(topic, socket, config: …)` |
| `Presence.presenceRef`                      | `Presence.presenceReference`                |

`supabase_auth`:

| Before                                                      | After                                                                          |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `JwtPayload.iss/sub/aud/exp/nbf/iat/jti`                    | `issuer`, `subject`, `audience`, `expiresAt`, `notBefore`, `issuedAt`, `jwtId` |
| `JwtHeader.alg/kid/typ`                                     | `algorithm`, `keyId`, `type`                                                   |
| `JWK.kty/keyOps/alg/kid`                                    | `keyType`, `keyOperations`, `algorithm`, `keyId`                               |
| `User.aud`                                                  | `User.audience`                                                                |
| `CreateOAuthClientParams` / `UpdateOAuthClientParams`       | `…Options`                                                                     |
| `CreateCustomProviderParams` / `UpdateCustomProviderParams` | `…Options`                                                                     |
| `authorizationParams`                                       | `authorizationParameters`                                                      |
| `supportedIdTokenSigningAlgs`                               | `supportedIdTokenSigningAlgorithms`                                            |
| `tokenEndpointAuthMethod`                                   | `tokenEndpointAuthenticationMethod`                                            |
| `userinfoEndpoint` / `userinfoUrl`                          | `userInfoEndpoint` / `userInfoUrl`                                             |
| `validateExp(int? exp)`                                     | `validateExpiration(int? expiresAt)`                                           |
| `AMRMethod` / `AMREntry`                                    | `AuthenticationMethodReference` / `…Entry`                                     |
| `AuthChangeEvent.jsName`                                    | `AuthChangeEvent.value`                                                        |
| `AuthenticationMethodReference.code`                        | `AuthenticationMethodReference.value`                                          |
| `GenerateLinkType.fromString`                               | `GenerateLinkType.fromValue`                                                   |
| `OAuthClientType.fromString`                                | `OAuthClientType.fromValue`                                                    |
| `OAuthClientRegistrationType.fromString`                    | `OAuthClientRegistrationType.fromValue`                                        |
| `CustomProviderType.fromString`                             | `CustomProviderType.fromValue`                                                 |

`supabase_storage` and `iceberg`:

| Before                                         | After                                       |
| ---------------------------------------------- | ------------------------------------------- |
| `StorageFileApi.info()`                        | `StorageFileApi.getMetadata()`              |
| `SignedUploadURLResponse`                      | `SignedUploadUrlResponse`                   |
| `VectorBucketEncryption.sseType`               | `serverSideEncryptionType`                  |
| `PartitionSpec` and the Iceberg `spec` cluster | `PartitionSpecification`, `…Specification…` |
| `TableMetadata.refs`                           | `TableMetadata.references`                  |
| `TableField.doc`                               | `TableField.documentation`                  |
| `LoadTableSnapshots.refs`                      | `TableSnapshotScope.references`             |

These renames also change a type:

| Before                                                              | After                                              |
| ------------------------------------------------------------------- | -------------------------------------------------- |
| `RealtimeClient.heartbeatIntervalMs` (`int`)                        | `heartbeatInterval` (`Duration`)                   |
| `RealtimeConstants.defaultHeartbeatIntervalMs` (`int`)              | `defaultHeartbeatInterval` (`Duration`)            |
| `RealtimeClient.reconnectAfterMs` (`int` return)                    | `reconnectAfter` (`Duration` return)               |
| `SnapshotReference.maxReferenceAgeMs` / `maxSnapshotAgeMs` (`int?`) | `maxReferenceAge` / `maxSnapshotAge` (`Duration?`) |
| `Snapshot.timestampMs` / `TableMetadata.lastUpdatedMs` (`int`)      | `timestamp` / `lastUpdated` (`DateTime`, UTC)      |

### Database

#### `order()` now sorts ascending by default

`PostgrestTransformBuilder.order()` and `SupabaseStreamBuilder.order()` default `ascending` to
`true` instead of `false`. This is not a compile error, so check every `.order()` call that does not
pass `ascending` explicitly, in both `select()` queries and `stream()`. To keep the previous
behaviour, add `ascending: false`, which already means descending on v2, so you can make the change
before upgrading:

```dart
// Before: newest first. After: oldest first.
await supabase.from('messages').select().order('created_at');

// Newest first on both.
await supabase.from('messages').select().order('created_at', ascending: false);
```

#### `order()` no longer sends a null placement by default

`nullsFirst` on `PostgrestTransformBuilder.order()` is now a `bool?` that defaults to `null`. When
it is left out, no `nullsfirst` or `nullslast` is sent and PostgreSQL decides where `NULL`s go: last
for an ascending sort and first for a descending one. v2 defaulted it to `false`, which always sent
`nullslast` and so put `NULL`s last on a descending sort too. This is not a compile error, so check
every `.order(..., ascending: false)` call on a nullable column. To keep the previous behaviour,
add `nullsFirst: false`, which already means nulls last on v2:

```dart
// Before: nulls at the end. After: nulls at the start.
await supabase.from('books').select().order('price', ascending: false);

// Nulls at the end on both.
await supabase
    .from('books')
    .select()
    .order('price', ascending: false, nullsFirst: false);
```

#### `DateTime` filter values carry their offset from UTC

A `DateTime` passed to a filter, such as `gt()`, `eq()`, `inFilter()`, `match()` or `filter()`, to
a `stream()` or `PostgresChangeFilter`, or as a `GET` function argument, is sent in ISO 8601 with
its offset from UTC:
`2026-01-01T12:00:00.000Z` for a UTC value and `2026-01-01T12:00:00.000-05:00` for a local one. v2
sent `toString()`, `2026-01-01 12:00:00.000`, so the database read a local value in its own time
zone, usually UTC, and a `timestamptz` filter compared against an instant shifted by the device
offset. A `timestamp` column ignores the offset and still compares against the wall clock time.

This is not a compile error, so check every filter that passes a `DateTime` from `DateTime.now()`
or another local value. A filter that already passes a string, such as
`value.toUtc().toIso8601String()`, is unaffected:

```dart
// Before: matched rows created up to the local time, read as UTC.
// After: matches rows created before now.
await supabase.from('messages').select().lt('created_at', DateTime.now());
```

#### The rest client and its builders are stateless

| Before                                                                               | After                                                                                  |
| ------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------- |
| `supabase.rest.headers['X-Foo'] = 'bar'`                                             | `supabase.headers = {...supabase.headers, 'X-Foo': 'bar'}`                             |
| `postgrest.headers['X-Foo'] = 'bar'`                                                 | pass the header to the `PostgrestClient` constructor, or use `setHeader()` per request |
| `await supabase.from('countries')`                                                   | does not compile, choose an operation first                                            |
| `SupabaseQuerySchema(…)` and `SupabaseQueryBuilder(…)`                               | internal, use `supabase.schema(…)` and `supabase.from(…)`                              |
| `PostgrestQueryBuilder(method: …, abortSignal: …)`                                   | removed, call `abortSignal()` on the query builder instead                             |
| `PostgrestRpcBuilder(abortSignal: …)`                                                | removed, call `abortSignal()` on the builder `rpc()` returns                           |
| `PostgrestBuilder.appendSearchParameters()` and `overrideSearchParameters()`         | removed                                                                                |
| `PostgrestFilterBuilder.copyWithUrl()` and `PostgrestTransformBuilder.copyWithUrl()` | removed, build the request with the filters and transforms instead                     |
| `PostgrestQueryBuilder<T>`                                                           | `PostgrestQueryBuilder`                                                                |

`PostgrestClient.headers` is an unmodifiable map. Set headers on the constructor for all requests,
or with `setHeader()` on a builder for a single request.

Assigning `supabase.headers` replaces the rest client with one carrying the new headers. A
`PostgrestClient` or `SupabaseQuerySchema` captured before the assignment keeps the old headers, so
read `supabase.rest` or call `supabase.schema(…)` again after changing them.

`insert()`, `upsert()`, `update()` and `delete()` without a trailing `select()` now resolve to
`void`. The value was always `null`, so drop the assignment or add `select()` to return data.

`supabase.from('countries')` by itself can no longer be awaited or converted with
`withConverter()`. Call `select()`, `insert()`, `upsert()`, `update()`, `delete()` or `count()`
first. `setHeader()`, `retry()`, `requestTimeout()` and `abortSignal()` remain available before the
operation.

#### The PostgREST builder has one type parameter and no wrapper classes

`PostgrestBuilder<T, S, R>` is now `PostgrestBuilder<T>`, where `T` is the type the request resolves
to when awaited. `RawPostgrestBuilder` and `ResponsePostgrestBuilder` are gone; `withConverter()` and
`count()` are methods of `PostgrestBuilder<T>` itself.

| Before                                                                   | After                                           |
| ------------------------------------------------------------------------ | ----------------------------------------------- |
| `PostgrestBuilder<T, S, R>`                                              | `PostgrestBuilder<T>`                           |
| `RawPostgrestBuilder<T, S, R>` and `ResponsePostgrestBuilder<T, S, R>`   | `PostgrestBuilder<T>`                           |
| `PostgrestBuilder(count: …, converter: …)`                               | `PostgrestBuilder(…).withConverter(…).count(…)` |
| `geojson()` returned `ResponsePostgrestBuilder<Map<String, dynamic>, …>` | `PostgrestBuilder<Map<String, dynamic>>`        |

`withConverter()` converts whatever the request resolves to at the point where it is called. Without
`count()` nothing changes. With `count()`, call `withConverter()` first so the converter keeps
receiving the data:

```dart skip
// Before
final response = await supabase
    .from('users')
    .select()
    .count(CountOption.exact)
    .withConverter((rows) => rows.map(User.fromJson).toList());
```

```dart
// After
final response = await supabase
    .from('users')
    .select()
    .withConverter((rows) => rows.map(User.fromJson).toList())
    .count(CountOption.exact);
```

A converter placed after `count()` receives the whole `PostgrestResponse`, so the old order no
longer compiles.

The per-request timeout override is a method of its own instead of a parameter of `retry()`:

| Before                                                        | After                                                        |
| ------------------------------------------------------------- | ------------------------------------------------------------ |
| `.retry(requestTimeout: Duration(seconds: 5))`                | `.requestTimeout(Duration(seconds: 5))`                      |
| `.retry(enabled: true, requestTimeout: Duration(seconds: 5))` | `.retry(enabled: true).requestTimeout(Duration(seconds: 5))` |

`requestTimeout()` is available wherever `retry()` is.

#### `rpc` is a getter

`PostgrestClient.rpc`, `SupabaseClient.rpc` and `SupabaseQuerySchema.rpc` are getters returning a
`PostgrestRpc` instead of methods. Calling the result makes the same untyped call as before, so
`supabase.rpc('fn', params: {...})` is unchanged, and the generated extension methods on
`PostgrestRpc` add typed calls such as `supabase.rpc.searchBooks(query: 'dart')`. Code that passes
`rpc` itself around as a function no longer compiles; wrap it in a closure instead.

```dart skip
// Before
final call = supabase.rpc;
```

```dart
// After
PostgrestFilterBuilder<dynamic> call(String fn) => supabase.rpc(fn);
```

#### `insert()` and `upsert()` no longer take filters

`insert()` and `upsert()` return a `PostgrestTransformBuilder` instead of a
`PostgrestFilterBuilder`, and the typed `insert()`, `insertAll()`, `upsert()` and `upsertAll()`
return a `PostgrestTypedTransformBuilder` instead of a `PostgrestTypedFilterBuilder`. PostgREST
always ignored a filter on an insert, so drop it, or use `update()` to change existing rows.
`select()`, `order()`, `limit()` and the other transforms are still available. Code that stores one
of these builders in a variable typed as `PostgrestFilterBuilder<void>` or
`PostgrestTypedFilterBuilder<Row, void>` needs the `Transform` type instead.

#### Typed `update()` and `delete()` require a filter or `all()`

The typed `update()` and `delete()` return a `PostgrestTypedUnscopedBuilder` instead of a
`PostgrestTypedFilterBuilder`. It does not implement `Future` and has no transforms, only
`where()` and `all()`, each of which returns the `PostgrestTypedFilterBuilder` the mutation used to
start with. A mutation that forgot its filter, and would have written every row in the table, no
longer sends a request; writing every row is spelled out with `all()`.

```dart skip
// Before: compiled, and deleted every book.
// After: sends nothing, see below.
await supabase.table(Books.table).delete();
```

```dart
// Filter the rows, or ask for all of them.
await supabase.table(Books.table).delete().where(Books.id.eq(1));
await supabase.table(Books.table).delete().all();
```

A bare `await` of `update()` or `delete()` still compiles and silently performs no request. The
analyzer reports every such line as an `unused_result` warning, which is on by default.
Anything chained directly after `update()` or `delete()` has to move after the `where()` or `all()`.
`update()` and `delete()` on `from()` are unchanged.

#### Transforms that sent a different request now throw or narrow

These used to compile and send something other than what was asked for:

- Typed `count()` returns a `PostgrestTypedCountBuilder`, which offers `where()` but no
  transforms. `limit()` and `range()` were dropped from a count and `csv()`, `select()` and
  `explain()` crashed, so remove them.
- `head()` after an insert, upsert, update or delete throws a `StateError`. It used to send a
  `HEAD` request, so the write never happened. On a function call, `head()` sends the arguments
  as query parameters and throws an `ArgumentError` for any that PostgREST would read as an
  option or a filter, such as `limit` or `eq.1`, a `null`, or a list or map, whose query form
  depends on the parameter type.
- `range(from, to)` throws an `ArgumentError` when `to` is less than `from`, instead of sending a
  negative limit.
- `maybeSingle()` on an insert, upsert, update or delete asks PostgREST for a single object, so
  a write that affects more than one row is rolled back before the error is thrown, as with
  `single()`. It used to be committed.

### Auth

#### `AuthClient.getSSOSignInUrl` returns an `SSOResponse`

It returned a `String` before. The URL is now a `Uri` in `SSOResponse.url`, next to the
`SSOResponse.flowId` of the PKCE flow it started, which you can pass to `exchangeCodeForSession`.
Call `url.toString()` if you need the string.

#### `signInWithSSO` takes `authScreenLaunchMode`

Its `launchMode:` argument is renamed to `authScreenLaunchMode:`, the name `signInWithOAuth` and
`linkIdentity` use.

#### A web callback URL is exchanged after `Supabase.initialize` completes

On web the callback URL of a sign-in used to be exchanged before `Supabase.initialize` completed,
while on mobile the link that opened the app was exchanged after it. Both platforms now exchange it
right after, so a listener that subscribes to `onAuthStateChange` once `initialize` completes gets
`signedIn` or `passwordRecovery` on web too. Code that read `currentSession` right after
`initialize` to find the session of the callback should wait for that event instead.

This is not a compile error. Choosing the first screen from `currentSession` now sends a user who
comes back from a web OAuth sign-in to the sign-in screen, with no error:

```dart skip
// Before
await Supabase.initialize(url: url, anonKey: anonKey);
final session = Supabase.instance.client.auth.currentSession;
runApp(session == null ? const SignInApp() : const HomeApp());
```

Rebuild the screen on every `onAuthStateChange` event instead. Its first event,
`AuthInitialSession`, carries the persisted session, and the session of the callback follows as
`AuthSignedIn`. Reading `currentSession` on each event also keeps the sign-in screen when the
callback fails and the stream emits an error:

```dart file
// After
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://xyzcompany.supabase.co',
    publishableKey: 'publishable-key',
  );
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _auth = Supabase.instance.client.auth;
  late final _authStateChanges = _auth.onAuthStateChange;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStateChanges,
      builder: (context, snapshot) => switch (snapshot.connectionState) {
        ConnectionState.none ||
        ConnectionState.waiting => const CircularProgressIndicator(),
        _ when _auth.currentSession == null => const SignInApp(),
        _ => const HomeApp(),
      },
    );
  }
}

class SignInApp extends StatelessWidget {
  const SignInApp({super.key});

  @override
  Widget build(BuildContext context) => const Placeholder();
}

class HomeApp extends StatelessWidget {
  const HomeApp({super.key});

  @override
  Widget build(BuildContext context) => const Placeholder();
}
```

#### `OAuthResponse.url` is a `Uri`

`getOAuthSignInUrl()` and `getLinkIdentityUrl()` return a `Uri` in `OAuthResponse.url` rather than
a `String`. Drop any `Uri.parse()` you were doing yourself, or call `toString()` for the string.

#### Sign-in methods that always issue a session return the `Session`

The auth methods that cannot complete without a session return it directly instead of an
`AuthResponse` with a nullable `session`:

- `signInAnonymously()`
- `signInWithPassword()`
- `signInWithIdToken()`
- `signInWithWeb3()`
- `linkIdentityWithIdToken()`
- `refreshSession()`
- `setSession()`
- `recoverSession()`
- `passkey.verifyAuthentication()`, and with it `signInWithPasskey()` and `signInWithRestoreKey()`

```dart skip
// Before
final response = await supabase.auth.signInWithPassword(email: email, password: password);
final session = response.session!;
final user = response.user!;
```

```dart
// After
final session = await supabase.auth.signInWithPassword(
  email: 'user@example.com',
  password: 'password',
);
final user = session.user;
```

When the response carries no session, every method in the list throws an
`AuthSessionMissingException` with the `errorCode` `session_missing`, where some used to resolve with
a `null` session. `signUp()` and `verifyOTP()` keep returning an `AuthResponse`, since both can
complete without a session.

#### MFA verification returns the `Session`

`mfa.verify()`, `mfa.challengeAndVerify()` and `mfa.recoveryCodes.verify()` return the upgraded
`Session` instead of an `AuthMFAVerifyResponse`, which is removed. Its fields are on the session:

| Before                          | After                                   |
| ------------------------------- | --------------------------------------- |
| `response.accessToken`          | `session.accessToken`                   |
| `response.refreshToken`         | `session.refreshToken` (nullable)       |
| `response.tokenType`            | `session.tokenType`                     |
| `response.user`                 | `session.user`                          |
| `response.expiresIn` (Duration) | `session.expiresIn` (seconds, nullable) |

#### Enrolling a phone factor without a phone throws `AuthApiException`

`mfa.enroll(factorType: FactorType.phone)` without a `phone` used to throw an `ArgumentError`
before sending a request. Auth now rejects it with an `AuthApiException` whose `errorCode` is
`validation_failed`.

#### `admin.listUsers()` returns pagination metadata

`listUsers()` returns a `ListUsersResponse` instead of a `List<User>`. The users are under `users`,
alongside `total`, `nextPage`, `lastPage` and `audience`. `nextPage` is `null` on the last page. To
walk every page, use `listAllUsers()`:

```dart
await for (final user in supabase.auth.admin.listAllUsers(perPage: 50)) {
  print(user.email);
}
```

#### `OAuthAuthorizationDetailsResponse.user` is an `OAuthAuthorizingUser`

It was a `User` before. `OAuthAuthorizingUser` carries `id` and `email` under the same names, so
code that only reads those needs no change.

#### The OAuth client admin methods return the `OAuthClient`

`createClient()`, `getClient()`, `updateClient()` and `regenerateClientSecret()` on
`auth.admin.oauth` return the `OAuthClient` instead of a response that wraps it in `client`.
`listClients()` returns a `List<OAuthClient>` and no longer takes `page` or `perPage`, since Auth
does not paginate the clients. `deleteClient()` returns `Future<void>`.

```dart
final client = await supabase.auth.admin.oauth.getClient(
  '8f2a1c33-3a1e-4f56-9f0b-2d1d5b8a91c4',
);
print(client.clientName);

final clients = await supabase.auth.admin.oauth.listClients();
```

#### `OAuthClient.clientName` is nullable

A client that registered itself through dynamic client registration may have no name, so
`OAuthClient.clientName` is a `String?`. Fall back to something like `client.clientId` where you
need a value.

#### `OAuthClient.tokenEndpointAuthenticationMethod` and `registrationType` are nullable

Auth leaves both out of a client response when they are empty, so
`OAuthClient.tokenEndpointAuthenticationMethod` is a `String?` and `OAuthClient.registrationType`
is an `OAuthClientRegistrationType?`.

#### OAuth clients no longer have a `scope`

`OAuthClient.scope`, `CreateOAuthClientOptions.scope` and `UpdateOAuthClientOptions.scope` are
gone. Auth never stored a scope on a client, so drop the argument. Scopes are requested per
authorization with the `scope` query parameter on `/oauth/authorize`, and are on
`OAuthAuthorizationDetailsResponse.scope`.

#### `JWK.publicKey` returns a `JWTKey`

`JWK.publicKey` supports EC keys as well as RSA keys, so it returns a `JWTKey`: an `RSAPublicKey`
for `RSA` keys and an `ECPublicKey` for `EC` keys. It returned an `RSAPublicKey` before.

#### `User.appMetadata` is an `AppMetadata` and `userMetadata` is never null

`User.appMetadata` changes from a `Map<String, dynamic>` to an `AppMetadata` value object with
typed `provider` and `providers` fields. Every other key the server sent, such as a claim added by
an auth hook or an admin update, is still read with `[]`, so `user.appMetadata['provider']` keeps
compiling. Iterating the map or passing it where a `Map` is expected does not; use `toJson()` for
the full map.

`User.userMetadata` is no longer nullable. A user without metadata has an empty map. Both metadata
objects are unmodifiable when parsed from the server.

```dart skip
// Before
final provider = user.appMetadata['provider'] as String?;
final name = user.userMetadata?['name'] as String?;
```

```dart
// After
final user = supabase.auth.currentUser!;
final provider = user.appMetadata.provider;
final name = user.userMetadata['name'] as String?;
```

The `User` constructor takes an `AppMetadata`, such as
`const AppMetadata(provider: 'email', providers: ['email'])`, and both metadata arguments are
optional. `UserAttributes.data` and the `AdminUserAttributes` metadata fields are still plain maps.

#### Confirming an email or phone change emits `userUpdated`

Confirming an email or phone change now emits `AuthChangeEvent.userUpdated` instead of
`AuthChangeEvent.signedIn`:

| Confirmation                                                      | Before     | After         |
| ----------------------------------------------------------------- | ---------- | ------------- |
| `verifyOTP()` with `OtpType.emailChange` or `OtpType.phoneChange` | `signedIn` | `userUpdated` |
| `getSessionFromUrl()` with an implicit `type=email_change` link   | `signedIn` | `userUpdated` |
| `exchangeCodeForSession()` for a PKCE code from an email change   | `signedIn` | `userUpdated` |

The session is still saved and `currentSession` still updates. Check any `onAuthStateChange`
listener that expects the email-change confirmation to arrive as `signedIn`, and handle
`userUpdated` there instead. A link passed to `getSessionFromUrl()`, or its code passed to
`exchangeCodeForSession()`, on a device that held no session, or another user's, still emits
`signedIn`, since it signs that device in. An email change confirmed through `verifyOTP()`
always emits `userUpdated`. You can also branch on the `redirectType` of the response of
`getSessionFromUrl()` or `exchangeCodeForSession()`, which is `AuthRedirectType.emailChange` for
these, see below.

#### Linking an identity emits `userUpdated`

With the PKCE flow, the redirect of `linkIdentity()`, or of a URL from `getLinkIdentityUrl()`,
emits `AuthChangeEvent.userUpdated` instead of `signedIn` when the device holds a session of the
user whose identity was linked, and its `redirectType` is the new `AuthRedirectType.linkIdentity`.
A device that held no session, or another user's, still gets `signedIn`.

#### A redirect is handled once and not after a sign-out

`getSessionFromUrl()` exchanged a URL each time it got it, so a second call with the same code
failed. It now returns the first result again, or throws the first error again, for any of the 8
latest URLs with a `code` or an `access_token`, without a request or an event. Pass the code to
`exchangeCodeForSession()` to retry it.

A `signOut()` that removes the session from the device forgets those URLs, and a URL still in
flight then throws an `AuthException` instead of signing the user back in.

#### `AuthSessionUrlResponse.redirectType` is an `AuthRedirectType`

`redirectType` held the raw `type` of an implicit link, such as `'recovery'`, but the name of the
event, such as `'passwordRecovery'`, for a PKCE code, so a check like `redirectType == 'recovery'`
never matched a PKCE password reset. It is now an `AuthRedirectType` with the same value for both
flows, and never `null`:

| Redirect                  | Before (implicit) | Before (PKCE)        | After                               |
| ------------------------- | ----------------- | -------------------- | ----------------------------------- |
| Password recovery         | `'recovery'`      | `'passwordRecovery'` | `AuthRedirectType.passwordRecovery` |
| Email change              | `'email_change'`  | `'userUpdated'`      | `AuthRedirectType.emailChange`      |
| Any other sign-in or link | `type` or `null`  | `null`               | `AuthRedirectType.signIn`           |

```dart
final result = await supabase.auth.getSessionFromUrl(Uri.base);
if (result case AuthSessionUrlResponse(
  redirectType: AuthRedirectType.passwordRecovery,
)) {
  // Show the form that sets a new password.
}
```

#### `getSessionFromUrl()` returns an `AuthSessionUrlResult`

`getSessionFromUrl()` threw for a URL that is not an auth redirect, and for the first of the two
confirmation links of an email change, which carries a `message`. It now returns a sealed
`AuthSessionUrlResult`:

| URL                                      | Before  | After                              |
| ---------------------------------------- | ------- | ---------------------------------- |
| An auth redirect with a `code` or tokens | session | `AuthSessionUrlResponse`           |
| The first link of an email change        | throws  | `AuthSessionUrlEmailChangePending` |
| A URL without auth parameters            | throws  | `AuthSessionUrlNotAuthRedirect`    |

An error redirect still throws, and `error_code` is now always the `errorCode` of the
`AuthException`, also when it is a number. It used to become the `statusCode` of an
`AuthApiException`.

```dart
final result = await supabase.auth.getSessionFromUrl(Uri.base);
switch (result) {
  case AuthSessionUrlResponse(:final session):
    print('Signed in as ${session.user.email}');
  case AuthSessionUrlEmailChangePending(:final message):
    print(message);
  case AuthSessionUrlNotAuthRedirect():
    break;
}
```

#### `signOut()` only throws when the sessions could not be revoked

`signOut()` used to sign out on the device first and then rethrow a network or server failure of the
revoke request, so with `SignOutScope.global` an offline device was signed out while the other
devices stayed signed in, and the token needed to retry was gone.

- With `SignOutScope.local`, the default, the session is removed from the device first, so signing
  out works offline and `AuthSignedOut` is emitted right away. `signOut()` then waits up to 10
  seconds for the server to revoke the session, refreshing an expired access token first, so
  disposing the client afterwards cannot abort the request. When the revoke fails, `signOut()`
  throws, but the device stays signed out. A server that no longer knows the session counts as
  revoked, and a revoke still running after the 10 seconds is logged instead.
- With `SignOutScope.global` and `SignOutScope.others` the server is asked first, after refreshing
  an expired access token. When that fails, including when the access token has expired and cannot
  be refreshed, `signOut()` throws and the session is kept, so you can retry. When the server rejects
  the refresh token, nothing is left to revoke the other sessions with, so the device is signed out
  and `signOut()` throws an `AuthSessionsNotRevokedException`. Sign in again to revoke them. The
  reason is `SignOutReason.userInitiated` with `SignOutScope.global`, and
  `SignOutReason.sessionExpired` with `SignOutScope.others`, which did not ask to end this session.
  `SignOutScope.global` signs out on the device once the server has revoked the sessions.

Since the session is gone from the device as soon as `signOut()` is called, you can navigate away
without awaiting it. An exception from a local sign-out means the refresh token stays valid on the
server until it expires, so catch it where an unawaited `signOut()` would otherwise report an
unhandled error. Where you sign out globally, handle the exception, for example by offering a retry
or falling back to a local sign-out.

#### `signOut()` with `SignOutScope.others` throws without a session

With no session on the device, `signOut(scope: SignOutScope.others)` used to return without doing
anything. It now throws an `AuthSessionMissingException`, since there is no session to revoke the
other sessions with.

#### `FlutterWebAuth2OAuthLauncher` reports cancel and exchange failures without throwing

With `supabase_flutter_web_auth`, closing the web auth session without signing in made
`signInWithOAuth`, `signInWithSSO` and `linkIdentity` throw a `PlatformException` with the code
`CANCELED`. They now return `false`, so check the result instead of catching the exception. A
failed code exchange no longer throws either: the `AuthException` arrives as an error on
`onAuthStateChange`, as it does with the default launcher.

```dart
final launched = await supabase.auth.signInWithOAuth(
  OAuthProvider.github,
  redirectTo: 'com.example.myapp://oauth-callback',
);
if (!launched) {
  print('Sign-in was cancelled');
}
```

#### Deep links with a `message` or the `sb` marker are auth redirects

`supabase_flutter` treated a deep link as an auth callback when it had a `code`, `error`,
`error_code`, `error_description` or `access_token`. It now also takes a link with a `message`,
which the first confirmation link of an email change carries, or with the `sb` marker the auth
server adds to its redirects. If your app uses these parameters in links of its own, such as
`myapp://invite?code=X`, pass a `detectSessionInUriPredicate`:

```dart
await Supabase.initialize(
  url: 'https://xyzcompany.supabase.co',
  publishableKey: 'publishable-key',
  authOptions: FlutterAuthClientOptions(
    detectSessionInUriPredicate: (uri) => uri.path == '/login-callback',
  ),
);
```

#### Links with an `access_token` need `acceptImplicitTokens`

`getSessionFromUrl()`, and so the deep link handling of `supabase_flutter`, stored the session of
any link with an `access_token`. Nothing ties those tokens to a sign in started on the device, so
anyone could send the user a link with the tokens of their own account and sign the app in to it.
It now throws an `AuthException` for such a link unless `acceptImplicitTokens` is on, whatever
the `authFlowType`.

The links that carry an `access_token` come from the implicit flow and from flows that the device
did not start, such as `inviteUserByEmail()`, `generateLink()` and emails sent from the dashboard.
The sign ins, sign ups, password resets and email changes of the PKCE flow send a `code` and are
not affected. If your app uses `AuthFlowType.implicit`, or receives such links, turn the option on:

```dart
await Supabase.initialize(
  url: 'https://xyzcompany.supabase.co',
  publishableKey: 'publishable-key',
  authOptions: const FlutterAuthClientOptions(acceptImplicitTokens: true),
);
```

#### Switching to another user's session emits `signedIn`

`setSession()`, `refreshSession()` and `recoverSession()` now emit `AuthChangeEvent.signedIn`
instead of `AuthChangeEvent.tokenRefreshed` when the session they store belongs to another user than
the current one, or when nobody was signed in. Refreshing the current user's session still emits
`tokenRefreshed`. Handle `signedIn` in any `onAuthStateChange` listener that relied on
`tokenRefreshed` to notice the new user.

#### User-scoped auth calls throw when signed out

The `mfa`, `passkey` and `oauth` calls that act on the signed-in user, `unlinkIdentity()`,
`getLinkIdentityUrl()` and `linkIdentityWithIdToken()` now throw an `AuthSessionMissingException`
without a request when nobody is signed in, like `getUser()` and `updateUser()` already did. Before,
they sent the request without a user token and the server rejected it.

#### An expired session is kept when `autoRefreshToken` is off

With `autoRefreshToken: false`, an expired session restored at startup is no longer signed out. It
stays in `currentSession` and `getSession()` refreshes it when it is next needed, so check
`Session.isExpired`, or await `getSession()`, instead of treating a non-null `currentSession` as
valid. `recoverSession()` now refreshes an expired session whatever `autoRefreshToken` is set to.

`getSession()` signs out an expired session that has no refresh token and throws an
`AuthSessionMissingException`, instead of returning the expired session.

#### Session expiry follows the time the device received the session

`Session.isExpired` and the auto refresh no longer compare the device's clock with the `exp` claim
of the access token. They count `expiresIn` from `Session.receivedAt`, the time the device received
the session, so a device clock that runs ahead of the server no longer refreshes the session before
every request. `expiresAt` still holds the `exp` claim, on the server's clock, so compare it with
the device's time only when you trust that clock, and use `isExpired` otherwise.

The session is persisted with a new `received_at` field. A session persisted before it, one read
from a callback URL or passed to `setSession()`, and one you construct without a `receivedAt` have no
known receipt time. They follow the `exp` claim as before, until their first refresh.

#### Cross-tab session sync is opt-in for standalone clients

On web the auth client keeps the tabs of a project in sync through a `BroadcastChannel`. It is now
only opened when the session is persisted. `AuthClientOptions` and `AuthClient` gain
`persistSession`, which defaults to `false`.

`Supabase.initialize` still defaults it to `true` through `FlutterAuthClientOptions`, so an app
initialized that way is unaffected. A client you construct directly no longer takes part unless you
pass `persistSession: true` to its `AuthClientOptions`. An app that passes `persistSession: false`
keeps its session in memory and no longer syncs it across tabs. A client configured with a
third-party `accessToken` never opens the channel.

#### The auth client persists the session itself

`AuthClient` owns session persistence. It takes one `AuthAsyncStorage` for both the session and the
pkce code verifiers, writes the session whenever it changes, and restores it when the client is
created, so a Dart program without Flutter gets session persistence too.

| Before                                                               | After                                |
| -------------------------------------------------------------------- | ------------------------------------ |
| `FlutterAuthClientOptions(localStorage: …)`                          | `AuthClientOptions(asyncStorage: …)` |
| `AuthClientOptions(pkceAsyncStorage: …)`                             | `AuthClientOptions(asyncStorage: …)` |
| `LocalStorage`, `EmptyLocalStorage`, `SharedPreferencesLocalStorage` | removed                              |
| `getItem({required String key})`                                     | `getItem(String key)`                |
| `setItem({required String key, required String value})`              | `setItem(String key, String value)`  |
| `removeItem({required String key})`                                  | `removeItem(String key)`             |

`SharedPreferencesAuthAsyncStorage` remains the default of `Supabase.initialize`. On web it writes
to `window.localStorage`, so the session is shared with supabase-js under the same key.

A custom storage implements the three methods of `AuthAsyncStorage` instead of the five of
`LocalStorage`, and no longer needs to know the key:

```dart skip
class MySecureStorage extends AuthAsyncStorage {
  final storage = FlutterSecureStorage();

  @override
  Future<String?> getItem(String key) => storage.read(key: key);

  @override
  Future<void> setItem(String key, String value) =>
      storage.write(key: key, value: value);

  @override
  Future<void> removeItem(String key) => storage.delete(key: key);
}

authOptions: FlutterAuthClientOptions(asyncStorage: MySecureStorage()),
```

Keeping the session in memory only is a flag rather than a storage: replace
`localStorage: const EmptyLocalStorage()` with `persistSession: false`. The code verifiers are still
stored in that case, so an email link or OAuth redirect completes even if the app was closed in
between.

A Dart program persists the session by passing an `asyncStorage` and `persistSession: true` to
`AuthClientOptions`, then awaiting `client.auth.initialized`, which completes once the persisted
session has been restored. `Supabase.initialize` awaits it for you.

`AuthClientOptions.storageKey` names the key the session is stored under, defaulting to
`sb-<project-ref>-auth-token`. It also prefixes the code verifier keys. Verifiers under the old
`supabase.auth.token-…` prefix are still read, so a sign-in link requested before the upgrade still
completes after it.

#### `setInitialSession` is removed

`AuthClient.setInitialSession()` loaded a session without persisting it and emitted a second
`initialSession` event. The client restores the persisted session itself, so pass an
`asyncStorage` with `persistSession: true` instead. To restore a session you stored yourself, call
`recoverSession()`, which refreshes it when it has expired.

#### A client without an `asyncStorage` keeps pkce verifiers in memory

The pkce flow, the default, keeps its code verifiers in the `asyncStorage` of `AuthClientOptions`.
A `SupabaseClient` created without one now falls back to a `MemoryAuthAsyncStorage`, so a script
or a server needs no setup. The verifiers are lost when the process exits, so pass a persistent
storage when the code comes back to another process, such as from an email link.

`Supabase.initialize` configures a persistent storage for you. A `SupabaseClient` with
`persistSession: true`, or an `AuthClient` using the pkce flow, still needs an `asyncStorage` and
throws an `ArgumentError` when it is created without one, in every build mode.

#### `AuthChangeEvent.initialSession` is emitted to every subscriber

`initialSession` is emitted to every new subscriber of `onAuthStateChange` as its first event,
carrying the session at that moment or `null`. In v2 it was emitted once at startup by
`Supabase.initialize`, and the stream replayed its latest event to late subscribers.

This is not a compile error. A listener attached after a sign-in now receives `initialSession` with
the signed-in session instead of a replayed `signedIn`, so move any work that ran on `signedIn` at
subscription time to handle `initialSession` as well:

```dart
supabase.auth.onAuthStateChange.listen((data) {
  switch (data.event) {
    case AuthChangeEvent.initialSession:
      // The session as it is when this listener attaches, or null.
    case AuthChangeEvent.signedIn:
      // A sign-in that happened after this listener attached.
    default:
  }
});
```

A client you construct yourself emits the event too. Earlier events and errors are no longer
replayed.

#### `AuthState` is a sealed class

Each `AuthChangeEvent` has its own `AuthState` subtype carrying the data that event produces:
`AuthInitialSession`, `AuthSignedIn`, `AuthSignedOut`, `AuthTokenRefreshed`, `AuthUserUpdated`,
`AuthPasswordRecovery` and `AuthMfaChallengeVerified`. `session` is non-nullable on every subtype
except `AuthInitialSession`, where it is the session at subscription time or `null`, and
`AuthSignedOut`, where it is always `null`.

`AuthState.event` and `AuthState.session` are still there, so a listener that compares `event` and
null-checks `session` keeps compiling. What changes:

- `AuthState.signOutReason` moved to `AuthSignedOut.reason`.
- `AuthState` itself can no longer be constructed. Construct the subtype instead, for example in a
  test that feeds a fake stream.

```dart skip
// Before
supabase.auth.onAuthStateChange.listen((state) {
  if (state.event == AuthChangeEvent.signedOut) {
    if (state.signOutReason == SignOutReason.sessionExpired) {
      showSessionExpired();
    }
    showLogin();
  } else if (state.session != null) {
    showHome(state.session!.user);
  }
});
```

```dart file
// After
import 'package:supabase_flutter/supabase_flutter.dart';

void listenToAuth(SupabaseClient supabase) {
  supabase.auth.onAuthStateChange.listen((state) {
    switch (state) {
      case AuthSignedOut(reason: SignOutReason.sessionExpired):
        showSessionExpired();
        showLogin();
      case AuthSignedOut():
      case AuthInitialSession(session: null):
        showLogin();
      case AuthInitialSession(session: final session?):
      case AuthSignedIn(:final session):
      case AuthTokenRefreshed(:final session):
      case AuthUserUpdated(:final session):
      case AuthPasswordRecovery(:final session):
      case AuthMfaChallengeVerified(:final session):
        showHome(session.user);
    }
  });
}

void showSessionExpired() {}
void showLogin() {}
void showHome(User user) {}
```

#### The session is persisted with `SharedPreferencesAsync`

`SharedPreferencesAuthAsyncStorage`, the storage `Supabase.initialize` uses by default, now writes
through
[`SharedPreferencesAsync`](https://pub.dev/packages/shared_preferences#sharedpreferences-vs-sharedpreferencesasync-vs-sharedpreferenceswithcache)
rather than the legacy `SharedPreferences` API.

An existing session is moved over the first time it is read, so your users stay signed in. Two
things need action.

If your own code still calls `SharedPreferences.getInstance()`, on Windows and Linux a session write
by the SDK can now drop preferences you wrote through the legacy API, and the other way around.
[Migrate your code to `SharedPreferencesAsync`](https://pub.dev/packages/shared_preferences#migrating-from-sharedpreferences-to-sharedpreferencesasync-or-sharedpreferenceswithcache)
as well, or pass an `AuthAsyncStorage` that keeps the session in the legacy store:

```dart file
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LegacySharedPreferencesStorage extends AuthAsyncStorage {
  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  @override
  Future<String?> getItem(String key) async =>
      (await _preferences).getString(key);

  @override
  Future<void> setItem(String key, String value) async =>
      (await _preferences).setString(key, value);

  @override
  Future<void> removeItem(String key) async =>
      (await _preferences).remove(key);
}
```

Widget tests that call `Supabase.initialize` otherwise throw
`StateError: The SharedPreferencesAsyncPlatform instance must be set.`, since
`SharedPreferences.setMockInitialValues()` only covers the legacy API:

```dart test-file
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('the default session storage works', () async {
    final storage = SharedPreferencesAuthAsyncStorage();
    await storage.setItem('key', 'value');
    expect(await storage.getItem('key'), 'value');
  });
}
```

`shared_preferences_platform_interface` needs to be a `dev_dependency` for that import. Passing
`FlutterAuthClientOptions(asyncStorage: MemoryAuthAsyncStorage())` instead avoids shared
preferences altogether.

#### `supabasePersistSessionKey` is gone

The session is stored under `AuthClientOptions.storageKey`, which defaults to
`sb-<project-ref>-auth-token`, the key v2 used unless you passed another one. A custom
`AuthAsyncStorage` receives the key with every call.

A session that a custom `LocalStorage` kept under `supabasePersistSessionKey` is moved to
`storageKey` on the first start, and the old entry is deleted, so your users stay signed in and no
refresh token is left behind. This needs the `AuthAsyncStorage` that replaces it to read the same
store.

If you are still on v1 with a session in [hive](https://pub.dev/packages/hive), upgrade to v2 first
and let it migrate the session, then move to v3.

#### Auth requires a GoTrue server on API version `2024-01-01` or newer

Error codes are always read from `code`, without the fallback to the older `error_code` field. This
only affects self-hosted setups on a GoTrue older than `2024-01-01`, where `code` is now `null` and a
weak password surfaces as a plain `AuthApiException` rather than `AuthWeakPasswordException`.
`ApiVersions` is removed with nothing replacing it.

#### Session and auth request objects are immutable

`Session.expiresAt` and `ResendResponse.messageId` are `final`. The expiry is read from the access
token, so call `session.copyWith(accessToken: newAccessToken)` to change it.

The request fields on `UserAttributes` and `AdminUserAttributes` are `final`, so pass them to the
constructor instead of assigning after construction:

```dart skip
// Before
final attributes = UserAttributes();
attributes.email = 'new@example.com';
attributes.data = {'name': 'Alice'};
await supabase.auth.updateUser(attributes);
```

```dart
// After
await supabase.auth.updateUser(
  UserAttributes(email: 'new@example.com', data: {'name': 'Alice'}),
);
```

#### `User.fromJson` and `Session.fromJson` throw on incomplete JSON

`User.fromJson` and `Session.fromJson` are factory constructors, like every other `fromJson` in the
SDK. They returned `null` for JSON without an `id` or an `access_token`, and throw a
`FormatException` now. A null check on their result still compiles, but it is dead code that the
analyzer only warns about, so check the field before parsing:

```dart skip
// Before
final session = Session.fromJson(json);
if (session == null) return null;
```

```dart file
// After
import 'package:supabase_flutter/supabase_flutter.dart';

Session? readSession(Map<String, dynamic> json) =>
    json['access_token'] == null ? null : Session.fromJson(json);
```

`UserIdentity.fromMap` is renamed to `UserIdentity.fromJson`.

### Realtime

#### `RealtimeClient.connectionState` is now typed

`connectionState` keeps its name but changes from a `String` getter to `SocketState?`, and the typed
`connState` field is gone. This is not a compile error if you were only reading the string, so check
every use site.

```dart skip
// Before
if (client.connectionState == 'open') {}
final SocketStates? state = client.connState;
```

```dart
// After
final client = supabase.realtime;
if (client.connectionState == SocketState.open) {}
final SocketState? state = client.connectionState;
```

Use `connectionState?.name` for the string form, or `RealtimeClient.isConnected` to check whether
the socket is up.

#### The mutable internals of `RealtimeClient` are private

| Before                                                          | After                                         |
| --------------------------------------------------------------- | --------------------------------------------- |
| `client.channels` (mutable list)                                | `client.channels` (unmodifiable view)         |
| `client.getChannels()`                                          | `client.channels`                             |
| `supabase.getChannels()`                                        | `supabase.channels`                           |
| `client.accessToken = token`                                    | `await client.setAccessToken(token)`          |
| `client.heartbeatInterval = interval`                           | `RealtimeClient(heartbeatInterval: interval)` |
| `client.customAccessToken = getter`                             | `RealtimeClient(customAccessToken: getter)`   |
| `client.reconnectAfter = calculation`                           | `RealtimeClient(reconnectAfter: calculation)` |
| `client.connection = channel`                                   | removed, the getter remains                   |
| `client.connectionState = state`                                | removed, the getter remains                   |
| `client.headers['key'] = value`                                 | `RealtimeClient(headers: headers)`            |
| `client.heartbeatTimer`, `client.reconnectTimer`                | removed                                       |
| `client.ref`, `client.pendingHeartbeatRef`, `client.sendBuffer` | internal and test-only                        |

Channels are added with `channel()` and removed with `removeChannel()` or `removeAllChannels()`.
Mutating the `channels`, `headers` or `parameters` views throws an `UnsupportedError`. Unlike the
removed field write, `setAccessToken()` also propagates the new token to every joined channel.
When the client is managed by a `SupabaseClient`, pass the heartbeat interval and the reconnect
backoff through `RealtimeClientOptions`, and the headers through `SupabaseClient.headers`.

#### `RealtimeClient.parameters` is a `Map<String, String>`

The constructor argument and the `parameters` field were `Map<String, dynamic>`, though every value
was stringified into the socket URL. Pass string values.

#### The mutable internals of `RealtimeChannel` are private

| Before                             | After                                                |
| ---------------------------------- | ---------------------------------------------------- |
| `channel.joinedOnce = value`       | removed, the getter remains (internal)               |
| `channel.joinPush = push`          | removed, the getter remains (internal and test-only) |
| `channel.presence`                 | removed                                              |
| `channel.parameters` (mutable map) | removed                                              |

If you read presence state through `channel.presence`, use `channel.presenceState()` and the
`onPresenceSync`, `onPresenceJoin` and `onPresenceLeave` streams instead. Pass channel configuration
through `RealtimeChannelConfig` when creating the channel.

#### Channel results are typed

`RealtimeChannel.unsubscribe()`, `RealtimeClient.removeChannel()` and
`SupabaseClient.removeChannel()` resolve to a `ChannelResponse` instead of the strings `'ok'`,
`'timed out'` and `'error'`, and `removeAllChannels()` resolves to a `List<ChannelResponse>`.
Comparing the result with a string still compiles but is never true.

```dart skip
// Before
if (await supabase.removeChannel(channel) == 'ok') {}
```

```dart
// After
final channel = supabase.channel('room');
if (await supabase.removeChannel(channel) == ChannelResponse.ok) {}
```

#### `track()` and `untrack()` take a `timeout`

The options map of `track()` and `untrack()` is replaced by a named `timeout`, the only option that
had an effect.

```dart skip
// Before
await channel.track({'online_at': now}, {'timeout': 5000});
```

```dart
// After
final channel = supabase.channel('room');
channel.onStatusChange.listen((change) async {
  if (change.status == RealtimeSubscribeStatus.subscribed) {
    await channel.track(
      {'online_at': DateTime.now().toIso8601String()},
      timeout: const Duration(seconds: 5),
    );
  }
});
channel.subscribe();
```

#### `track()` and `untrack()` fail while the channel is not joined

`track()` and `untrack()` resolve with `ChannelResponse.error` without sending anything while the
channel is not joined, including right after `subscribe()` and while the channel rejoins. Before,
they were buffered and sent once the channel joined. The server drops this client's presence when
the channel leaves, so track again each time the channel reports that it joined:

```dart
final channel = supabase.channel('room');
channel.onStatusChange.listen((change) async {
  if (change.status == RealtimeSubscribeStatus.subscribed) {
    await channel.track({'online_at': DateTime.now().toIso8601String()});
  }
});
channel.subscribe();
```

#### `RealtimeChannelConfig` presence options are named for presence

| Before                              | After                                       |
| ----------------------------------- | ------------------------------------------- |
| `RealtimeChannelConfig(key: …)`     | `RealtimeChannelConfig(presenceKey: …)`     |
| `RealtimeChannelConfig(enabled: …)` | `RealtimeChannelConfig(presenceEnabled: …)` |

#### A channel exposes its topic and state

`RealtimeChannel.topic` and the new `RealtimeChannel.state`, a `ChannelState`, are public, so a
channel can be found in `supabase.channels` and checked without listening to `onStatusChange`:

```dart
final joined = supabase.channels.where(
  (channel) =>
      channel.topic == 'realtime:room' && channel.state == ChannelState.joined,
);
```

#### Broadcasts no longer fall back to the REST API

`sendBroadcastMessage()` only sends over the WebSocket. Calling it on a channel that was never
subscribed throws. Use `httpSend()` for the REST path, which works without subscribing:

```dart skip
// Before: delivered over REST because the channel was never subscribed.
await supabase.channel('room').sendBroadcastMessage(event: 'move', payload: data);
```

```dart
// After
await supabase.channel('room').httpSend(event: 'move', payload: {'x': 30});
```

Messages sent between `subscribe()` and the join are still buffered, so only channels that were
never subscribed throw. `httpSend()` requires Realtime v2.97.0 or newer.

#### Broadcast data arrives under `payload`

`sendBroadcastMessage()` sends its `payload` under the `payload` key of the message, as `httpSend()`,
database broadcasts and the JavaScript client already did. It used to put the keys next to `type`
and `event`, so a listener only found them at the top level for messages sent from Dart. Every
`onBroadcast` message now carries the data as its payload, see
[Broadcast messages are typed](#broadcast-messages-are-typed). If you wrapped the data in a
`payload` key yourself, for example to match the JavaScript client or to send binary data, remove
the wrapper, or the data arrives nested twice and wrapped bytes are sent as a JSON list of numbers.
Send binary data with `sendBinaryBroadcastMessage()`:

```dart skip
// Before
await channel.sendBroadcastMessage(event: 'file', payload: {'payload': bytes});
await channel.sendBroadcastMessage(event: 'ping', payload: {'payload': {'x': 30}});
```

```dart file
// After
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> broadcast(RealtimeChannel channel, Uint8List bytes) async {
  await channel.sendBinaryBroadcastMessage(event: 'file', bytes: bytes);
  await channel.sendBroadcastMessage(event: 'ping', payload: {'x': 30});
}
```

A v3 listener reads the data of a broadcast from a v2 app as its payload, so it reads broadcasts
from v2 and v3 apps the same way. A v2 listener finds nothing at the top level of a message from a
v3 app. While installed v2 apps still listen on a channel, enable `v2BroadcastCompatibility` on it,
which sends the data in both places:

```dart
final channel = supabase.channel(
  'room',
  options: const RealtimeChannelConfig(v2BroadcastCompatibility: true),
);
```

The option doubles the size of each message and is removed in the next major version. A v2 app
that is still being released can be made to speak the v3 shape instead, by sending
`payload: {'payload': data}` and reading `message['payload'] ?? message`.

#### Broadcast messages are typed

`onBroadcast` emits a `BroadcastMessage` instead of a map. Its `payload` is a sealed
`BroadcastPayload`, either a `JsonBroadcastPayload` holding the decoded JSON `value` or a
`BinaryBroadcastPayload` holding the `bytes`. A message broadcast from the database has an `id`,
and one replayed from history has `isReplayed` set, instead of a `meta` map:

```dart skip
// Before
channel.onBroadcast(
  event: 'cursor',
  callback: (payload) => print(payload['x']),
);
```

```dart
// After
final channel = supabase.channel('room');
channel.onBroadcast(event: 'cursor').listen((message) {
  if (message.payload case JsonBroadcastPayload(value: {'x': final num x})) {
    print(x);
  }
});
```

A message from a v2 app whose data has a `payload` key of its own arrives with only the value of
that key.

#### Binary broadcasts have their own methods

`httpSend()` takes a `Map<String, dynamic>`, like `sendBroadcastMessage()`, so a `String` or a
`List`, which only a debug assert used to reject, no longer compiles. Send binary data with
`httpSendBinary()`, or with `sendBinaryBroadcastMessage()` over the WebSocket. Both take a
`Uint8List`, so convert a `ByteBuffer` with `asUint8List()` first:

```dart skip
// Before
await channel.httpSend(event: 'file', payload: bytes);
await channel.httpSend(event: 'note', payload: 'hello');
```

```dart file
// After
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> send(RealtimeChannel channel, Uint8List bytes) async {
  await channel.httpSendBinary(event: 'file', bytes: bytes);
  await channel.httpSend(event: 'note', payload: {'text': 'hello'});
}
```

#### `PostgresChangePayload.errors` is a `List<String>`

`errors` holds the errors the server reported for a change, and is empty instead of `null` when
there are none. A comparison with `null` still compiles but no longer tells whether there are
errors, so check `isNotEmpty`:

```dart skip
// Before
if (payload.errors != null) refetch();
```

```dart file
// After
import 'package:supabase_flutter/supabase_flutter.dart';

void handle(PostgresChangePayload payload, void Function() refetch) {
  if (payload.errors.isNotEmpty) refetch();
}
```

#### Postgres change records keep the values the server sent

`newRecord` and `oldRecord` hold each value as the server encoded it in JSON. Only `float4` and
`float8` values are still made `double`s. Two values arrive differently:

- A `numeric` value without a fraction, such as `5`, is an `int` instead of a `double`. Read it
  with `(value as num).toDouble()` where you need a `double`.
- A `json` or `jsonb` value that is a JSON string, such as `"12"`, stays a `String` instead of being
  decoded a second time.

The conversion helpers, such as `convertChangeData`, `toInt` and `toArray`, are no longer exported.

#### Realtime data classes convert with `fromJson` and `toJson`

| Before                                       | After                                     |
| -------------------------------------------- | ----------------------------------------- |
| `PostgresChangePayload.fromPayload(payload)` | `PostgresChangePayload.fromJson(payload)` |
| `ReplayOption.toMap()`                       | removed                                   |
| `RealtimeChannelConfig.toMap()`              | removed                                   |

`RealtimeChannelConfig.toMap()` and `ReplayOption.toMap()` returned part of the payload a channel
joins with. The channel builds that payload itself, so nothing needs them.

#### `ReplayOption.since` is a `DateTime`

`since` takes the point in time to replay broadcasts from instead of a Unix timestamp in
milliseconds:

```dart skip
// Before
final config = RealtimeChannelConfig(
  private: true,
  replay: ReplayOption(since: DateTime.now().millisecondsSinceEpoch - 60000),
);
```

```dart
// After
final config = RealtimeChannelConfig(
  private: true,
  replay: ReplayOption(
    since: DateTime.now().subtract(const Duration(minutes: 1)),
  ),
);
```

#### A channel name in use returns its channel

`channel()` returns the channel already registered for a name instead of creating a second one,
with the listeners already added to it. It throws a `StateError` if that channel was created with
other options, so it never returns a public channel for a private one, or a channel with another
presence key. `subscribe()` on a channel that is already subscribed does nothing. Creating a second
channel with the same name used to unsubscribe the first one, which reported `closed`, so remove a
channel with `removeChannel()` before reusing its name with other options.

`RealtimeClient.disconnect()` keeps the channels and rejoins them on the next connection. Call
`removeAllChannels()` to unsubscribe them as well. A broadcast without `ack` resolves to `ok` once
it is written to the socket, and to `error` on a channel that is leaving or has closed.

#### Signing out removes every channel

Channels used to stay subscribed after a sign-out, with the publishable key in place of the access
token, so a channel opened for one user kept its listeners, presence and buffered messages for the
next user of the device. Now `SupabaseClient` unsubscribes and removes every channel when the user
is signed out by `signOut()` or because the session could no longer be refreshed.
Each subscribed channel reports `closed`, and the streams of its listeners and of `stream()` close.
A sign-out when there was no session keeps the channels.

This includes channels that were created but not subscribed yet, and subscribing a removed channel
throws a `StateError`. After the next sign-in, create new channels with `channel()` and listen to
their streams before subscribing them, since the streams of the removed channels have closed. A
channel that does not need a signed-in user, such as a public lobby, can be created again from a
listener of `onAuthStateChange` that reacts to an `AuthSignedOut` that ended a session.

#### Realtime listener callbacks are now streams

Every recurring-event listener in `supabase_realtime` is a Dart `Stream` instead of a callback.

On `RealtimeClient`, the four connection callbacks are replaced by two broadcast streams:
`onStatusChange` for the connection lifecycle and `onMessage` for every decoded frame. Connection
errors are emitted as stream errors on `onStatusChange`:

```dart skip
// Before
client.onOpen(() => print('open'));
client.onClose((event) => print('closed: $event'));
client.onError((error) => print('error: $error'));
client.onMessage((message) => print('message: $message'));
```

```dart
// After
final client = supabase.realtime;
client.onStatusChange.listen(
  (change) => switch (change.status) {
    RealtimeConnectionStatus.open => print('open'),
    RealtimeConnectionStatus.closed => print('closed: ${change.closeEvent}'),
  },
  onError: (error) => print('error: $error'),
);
client.onMessage.listen((message) => print('message: $message'));
```

On `RealtimeChannel`, `onPostgresChanges` and `onBroadcast` no longer take a `callback` parameter
and return a typed stream instead of the channel, so they can no longer be chained. Repeated calls
with the same arguments return the same stream. For `postgres_changes` the stream still has to be
created before `subscribe()`, but it can be listened to at any point:

```dart skip
// Before
supabase
    .channel('room')
    .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'messages',
      callback: (payload) => print(payload),
    )
    .onBroadcast(
      event: 'cursor-pos',
      callback: (payload) => print(payload),
    )
    .subscribe();
```

```dart
// After
final channel = supabase.channel('room');
channel
    .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'messages',
    )
    .listen(print);
channel.onBroadcast(event: 'cursor-pos').listen(print);
channel.subscribe();
```

The presence and system listeners are stream getters, and `onSystemEvents` emits a typed
`RealtimeSystemPayload` instead of a raw payload:

```dart skip
// Before
channel.onPresenceSync((payload) { /* ... */ });
channel.onPresenceJoin((payload) { /* ... */ });
channel.onPresenceLeave((payload) { /* ... */ });
channel.onSystemEvents((payload) {
  final system = RealtimeSystemPayload.fromJson(
    Map<String, dynamic>.from(payload as Map),
  );
});
```

```dart
// After
final channel = supabase.channel('room');
channel.onPresenceSync.listen((payload) { /* ... */ });
channel.onPresenceJoin.listen((payload) { /* ... */ });
channel.onPresenceLeave.listen((payload) { /* ... */ });
channel.onSystemEvents.listen((system) { /* ... */ });
```

`subscribe()` no longer takes a status callback. Status changes are emitted on the new
`RealtimeChannel.onStatusChange` stream as `RealtimeSubscribeStatusChange` values, which carry the
`RealtimeSubscribeStatus` and, for `channelError`, the error that caused it. The optional timeout is
now the first positional parameter:

```dart skip
// Before
channel.subscribe((status, [error]) {
  if (status == RealtimeSubscribeStatus.subscribed) {
    // ...
  } else if (status == RealtimeSubscribeStatus.channelError) {
    print('error: $error');
  }
}, const Duration(seconds: 10));
```

```dart
// After
final channel = supabase.channel('room');
channel.onStatusChange.listen((change) {
  if (change.status == RealtimeSubscribeStatus.subscribed) {
    // ...
  } else if (change.status == RealtimeSubscribeStatus.channelError) {
    print('error: ${change.error}');
  }
});
channel.subscribe(const Duration(seconds: 10));
```

All channel streams complete when the channel closes, so `await for` loops and `onDone` handlers end
on their own once the channel is gone.

#### `Binding` and `BindingCallback` are internal

`Binding` and `BindingCallback` are no longer exported, along with their only consumers
`RealtimeChannel.onEvents` and `RealtimeChannel.off`. Use the typed channel streams
(`onPostgresChanges`, `onBroadcast`, `onPresenceSync`, `onPresenceJoin`, `onPresenceLeave`,
`onSystemEvents`) instead.

#### `RealtimePresence` is internal

`RealtimePresence` and its helper types (`PresenceOptions`, `PresenceEvents`, `PresenceChooser`,
`PresenceOnJoinCallback`, `PresenceOnLeaveCallback`) are `@internal`, along with the
`RealtimeChannel.presence` field. Use `onPresenceJoin`, `onPresenceLeave` and `onPresenceSync` on
the channel instead of `presence.onJoin`, `onLeave` and `onSync`, and `channel.presenceState()`
instead of `presence.state`.

`presenceState()` returns a `List<SinglePresenceState>` rather than a map, with the key in
`SinglePresenceState.key` and the payloads in `SinglePresenceState.presences`. To rebuild the map:

```dart
final channel = supabase.channel('room');
final byKey = {
  for (final state in channel.presenceState()) state.key: state.presences,
};
```

The `Presence` payload class is unchanged and stays public.

#### `RealtimeEncode` and `RealtimeDecode` are asynchronous and typed

Both codec typedefs on `RealtimeClient` now work on a `RealtimeMessage` and return a `Future`:

| Before                                  | After                                      |
| --------------------------------------- | ------------------------------------------ |
| `Object Function(Map<String, dynamic>)` | `Future<Object> Function(RealtimeMessage)` |
| `Map<String, dynamic> Function(Object)` | `Future<RealtimeMessage> Function(Object)` |

```dart
final isolate = YAJsonIsolate();

final client = RealtimeClient(
  'wss://project.supabase.co/realtime/v1',
  encode: (message) => isolate.encode(message.toJson()),
  decode: (frame) async =>
      RealtimeMessage.fromJson(await isolate.decode(frame as String)),
);
```

`RealtimeMessage` carries the `joinRef`, `ref`, `topic`, `event` and `payload` of a message, and
converts to and from the wire array with `toJson` and `RealtimeMessage.fromJson`.
`RealtimeClient.onMessage` emits `RealtimeMessage` too, so read `message.event` instead of
`message['event']`. `RealtimeClientOptions` takes the same two callbacks, for a codec set through
`SupabaseClient` or `Supabase.initialize`. The `encode` and `decode` fields of the client are `null`
unless you pass a codec.

A codec replaces the built-in one completely, so the one above handles text frames only. Handle a
`Uint8List` frame as well if you send or receive binary broadcasts.

#### Realtime only speaks protocol `2.0.0`

The legacy `1.0.0` Realtime protocol, with its object-shaped JSON frames, is no longer supported.
`RealtimeClient` always connects with `vsn=2.0.0`, so the `version` constructor parameter, the
`RealtimeClient.version` getter and the `RealtimeProtocolVersion` enum are removed.
`RealtimeMessage.toJson` and `RealtimeMessage.fromJson` no longer take a protocol version.

#### `RealtimeClient.logger` and `RealtimeClient.log` are gone

The `logger` constructor parameter and the public `log` method are removed. Realtime diagnostics are
emitted on the `supabase.realtime` logger, so listen there instead.

```dart file
import 'package:logging/logging.dart';

void printRealtimeLogs() {
  hierarchicalLoggingEnabled = true;
  Logger('supabase.realtime').onRecord.listen((record) {
    print('${record.level.name}: ${record.message} ${record.error ?? ''}');
  });
}
```

Without `hierarchicalLoggingEnabled = true`, listen on `Logger.root` and filter on
`LogRecord.loggerName` instead.

#### `stream()` keeps running through reconnects

A failed PostgREST fetch no longer closes the stream. It is reported once and retried until it
succeeds, unless it is a client error that a retry cannot fix, such as a missing table, which still
closes it. A dropped connection or a join that timed out is no longer reported as a
`RealtimeSubscribeException`, since the channel rejoins and the rows are fetched again. Rebuilding
the stream in `onDone` or `onError` to recover is no longer needed.

The rows are fetched once the server streams the changes, rather than alongside the join, so the
first snapshot holds every change made in the meantime and arrives slightly later.

#### `stream().order()` takes one column and stacks

`SupabaseStreamBuilder.order()` takes a single column name, quoted for PostgREST where needed, so a
comma-separated list such as `'priority,created_at'` names a column that does not exist and the
fetch fails. Pass the name without quotes of your own, `'first name'` rather than
`'"first name"'`. Call `order()` once per column. Each call adds a tiebreaker after the previous
columns instead of replacing them, both in the fetch and when a change is merged into the stream:

```dart
supabase
    .from('todos')
    .stream(primaryKey: ['id'])
    .order('priority', ascending: false)
    .order('created_at');
```

#### A listened stream cannot change its query

`order()`, `limit()` and the filters of a `stream()` throw a `StateError` while it is listened to.
They used to change only the local sorting or the next fetch, not the Realtime subscription. Set
them before `listen()`, or cancel every subscription first. To change them on a live stream, such
as raising the limit to load more rows, create a new stream instead.

#### Realtime reconnects with full jitter up to 30 seconds

The default reconnect delay is a random duration between zero and
`min(30 s, 1 s × 2^(attempt − 1))`, instead of a delay doubling from 1 to 10 seconds. The attempt
count resets when a socket opens, and there is no attempt limit.

`reconnectAfter` only sets the socket reconnect delay. A channel whose join fails or times out
rejoins after 1, 2, 5 and then every 10 seconds, or after 30 seconds when the server rejected the
join with a rate limit error, and an errored channel rejoins at once when the socket opens. A join
answered with an error that a retry can fix is retried like a join that timed out.

A heartbeat without a reply by the next one closes the socket at once, instead of waiting up to
`connectionCloseTimeout` for it to close.

#### A join error marked not retryable is not retried

A join error reply whose `retryable` field is `false` reports `channelError` once and stops. The
channel used to rejoin forever. The server decides which errors are permanent, and every other join
error is retried. The `RealtimeException` carries the server's code as `errorCode`. Call
`subscribe()` on the channel again once the cause is fixed. Setting a new access token, for example
after a sign in, retries it as well.

```dart
final channel = supabase.channel(
  'room',
  options: const RealtimeChannelConfig(private: true),
);
channel.onStatusChange.listen((change) {
  final error = change.error;
  if (error is RealtimeException && error.errorCode == 'Unauthorized') {
    print('Not allowed to join ${channel.topic}');
  }
});
channel.subscribe();
```

A socket upgrade the server refuses with HTTP status 401, 403 or 404 is reported on
`RealtimeClient.onStatusChange` and is not retried until a channel subscribes again.

#### A presence listener after `subscribe()` needs presence on

Reading `onPresenceSync`, `onPresenceJoin` or `onPresenceLeave` for the first time on a channel
that is joining, joined or waiting to rejoin with presence off throws a `StateError`. It used to
rejoin the channel with presence on. A channel has presence on when a presence listener existed at
`subscribe()`, when `RealtimeChannelConfig.presenceEnabled` is `true`, or after a successful
`track()` until the channel rejoins. Every rejoin asks for presence the way the join at
`subscribe()` did. A join the server rejected accepts presence listeners, and its retry starts over:
it and the rejoins after it ask for presence when a listener existed at the retry.

```dart
final channel = supabase.channel(
  'room',
  options: const RealtimeChannelConfig(presenceEnabled: true),
);
channel.subscribe();
channel.onPresenceSync.listen((_) => print(channel.presenceState()));
```

#### The realtime socket stays open when the app is paused

`Supabase` no longer disconnects the realtime socket as soon as the app is paused. It keeps the
socket open and, when the app returns to the foreground, probes it with a heartbeat and replaces it
if the server does not answer within a few seconds. A user therefore stays present on their
channels, and keeps receiving messages, until the operating system suspends the app or closes the
socket. `RealtimeLifecycleOptions.disconnectAfterPause` is a `Duration?`, and `null`, the default,
never disconnects on pause. Pass `Duration.zero` to disconnect as soon as the app is paused:

```dart
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  publishableKey: 'your-publishable-key',
  realtimeLifecycleOptions: const RealtimeLifecycleOptions(
    disconnectAfterPause: Duration.zero,
  ),
);
```

### Storage

#### Storage uploads return an `UploadResponse`

`upload`, `uploadBinary`, `update`, `updateBinary`, `uploadToSignedUrl` and
`uploadBinaryToSignedUrl` return an `UploadResponse` instead of a `String`. The uploads used to
return the key, the path prefixed with the bucket id, which is now `fullPath`. The signed URL
uploads used to return the path within the bucket, which is now `path`. Code that keeps the result
in a `var` or interpolates it into a string still compiles, but gets the whole response:

```dart skip
// Before
final key = await supabase.storage.from('avatars').upload('avatar.png', file);
```

```dart file
// After
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<String> uploadAvatar(SupabaseClient supabase, File file) async {
  final response = await supabase.storage
      .from('avatars')
      .upload('avatar.png', file);
  return response.fullPath;
}
```

`UploadResponse` also carries the `id` of the stored object, and `versionId` for a resumable upload.

#### `exists()` only returns `false` for a missing object

`exists()` used to send a `HEAD` request and return `false` for any 400 or 404 response. It now
reads the object's metadata and returns `false` only when storage reports the object missing. A
missing bucket or an invalid token throws a `StorageApiException` instead:

```dart
try {
  final found = await supabase.storage.from('avatars').exists('avatar.png');
  print(found ? 'found' : 'missing');
} on StorageApiException catch (error) {
  print('could not check: ${error.errorCode}');
}
```

#### `createSignedUrls` reports per-path failures

`createSignedUrls` returns a list of `SignedUrlSuccess` and `SignedUrlFailure` instead of
`List<SignedUrl>`, and the separate `createSignedUrlsResult` is removed. If you were already calling
`createSignedUrlsResult`, drop the `Result` suffix.

```dart
final results = await supabase.storage
    .from('avatars')
    .createSignedUrls(['a.png', 'b.png'], 60);
for (final result in results) {
  switch (result) {
    case SignedUrlSuccess(:final signedUrl):
      print(signedUrl);
    case SignedUrlFailure(:final path, :final error):
      print('could not sign $path: $error');
  }
}
```

#### `downloadStream` returns a `Future<StorageDownload>`

`downloadStream` used to return a `Stream<Uint8List>` that sent the request only once it was
listened to, so a missing object or an invalid token arrived as an error on the stream. It now
returns a `Future<StorageDownload>` that completes once the response head arrives. A
`StorageDownload` is itself the `Stream<Uint8List>` of the body, and also carries `statusCode`,
`headers`, `contentLength`, `contentRange` and `contentType`. Await the call before reading the
body:

```dart skip
// Before
final stream = supabase.storage.from('videos').downloadStream('intro.mp4');
await for (final chunk in stream) {
  print(chunk.length);
}
```

```dart
final download = await supabase.storage
    .from('videos')
    .downloadStream('intro.mp4');
await for (final chunk in download) {
  print(chunk.length);
}
```

A non-success status throws a `StorageApiException` from the awaited call, and a failure while the
body streams, a timeout included, is a `StorageTransportException` on the stream. A ranged request
answered with the whole file and status 200 is returned as it is instead of failing, so check
`statusCode` before appending the bytes to a partial file:

```dart
final download = await supabase.storage
    .from('videos')
    .downloadStream('intro.mp4', range: ByteRange(1024));
if (download.statusCode != 206) {
  print('got the whole file instead of the range');
}
```

#### Storage uploads and downloads take an `abortSignal`

`StorageRetryController` is gone. Every upload method and both download methods on
`StorageFileApi` take a `Future<void>? abortSignal` instead of a `retryController`. Completing the
future aborts the in-flight request and stops any remaining retries, and the call throws a
`RequestAbortedException`:

```dart file
import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> uploadAvatar(SupabaseClient supabase, File file) async {
  final abortSignal = Completer<void>();
  final upload = supabase.storage
      .from('avatars')
      .upload('avatar.png', file, abortSignal: abortSignal.future);
  abortSignal.complete();

  try {
    await upload;
  } on RequestAbortedException {
    print('upload aborted');
  }
}
```

On `downloadStream` an abort after the response head arrived surfaces as a
`RequestAbortedException` on the stream.

#### Signed URL uploads take named options

The options of `uploadToSignedUrl` and `uploadBinaryToSignedUrl` were optional positional
parameters and are named now, like on every other upload method:

```dart skip
// Before
.uploadToSignedUrl(path, token, file, const FileOptions(upsert: true));
```

```dart file
// After
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> upload(SupabaseClient supabase, String token, File file) async {
  await supabase.storage
      .from('avatars')
      .uploadToSignedUrl(
        'avatar.png',
        token,
        file,
        fileOptions: const FileOptions(upsert: true),
      );
}
```

#### Iceberg catalog options are named and take an `abortSignal`

The options of `listNamespaces`, `listTables` and `loadTableResult` were optional positional
parameters and are named now, so that every catalog operation can also take a
`Future<void>? abortSignal`:

```dart skip
// Before
await catalog.listNamespaces(const ListNamespacesOptions(pageSize: 100));
```

```dart
// After
final catalog = supabase.storage.analyticsCatalog('analytics');
await catalog.listNamespaces(
  options: const ListNamespacesOptions(pageSize: 100),
);
```

A nested type the client does not recognize decodes as the new `UnknownType` instead of failing the
whole table, so a `switch` over `IcebergType` needs a case for it.

A catalog whose `/v1/config` request fails now throws that error from the operation instead of
falling back to the `v1/<warehouse>` path, so a rejected token or a missing bucket surfaces as the
error the server sent.

#### Disposing awaits every client

`SupabaseClient.dispose()` now also disposes the storage client, which pauses the resumable
uploads still running and keeps their records, so a later client can continue them with
`resumeUpload`. Every service client has a `dispose()`, and the asynchronous ones are awaited:

| Before                               | After                                         |
| ------------------------------------ | --------------------------------------------- |
| `IcebergRestCatalog.close()`         | `IcebergRestCatalog.dispose()`                |
| `void AuthClient.dispose()`          | `Future<void> AuthClient.dispose()`, await it |
| no `SupabaseStorageClient.dispose()` | `await storage.dispose()`                     |

A subclass of `AuthClient` that overrides `dispose` returns a `Future<void>` now.

#### Storage uploads send the raw file body

Uploads used to be `multipart/form-data` requests. The file is now the request body itself, with
the options as the `Content-Type`, `Cache-Control: max-age=<seconds>`, `x-upsert` and `x-metadata`
headers, the last holding the metadata as base64-encoded JSON. `upload`, `update` and
`uploadToSignedUrl` stream the `File` from disk instead of reading it into memory.

The Dart API is unchanged. Only middleware, proxies or test fixtures that matched on the multipart
body need to read the raw body and the `x-metadata` header instead.

`uploadStream`, `updateStream` and `uploadStreamToSignedUrl` are new and upload a
`Stream<List<int>>` as it arrives, for example a file picked on the web. A stream can only be read
once, so these are never retried:

```dart skip
import 'package:cross_file/cross_file.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> uploadAvatar(SupabaseClient supabase, XFile file) async {
  await supabase.storage
      .from('avatars')
      .uploadStream(
        'avatar.png',
        file.openRead(),
        contentLength: await file.length(),
      );
}
```

#### `BucketOptions.public` is optional and `fileSizeLimit` is in bytes

`updateBucket` only sends the options that are set, so changing the allowed MIME types or the
versioning status no longer resets the visibility of the bucket. `BucketOptions.public` is
optional for that reason, and a bucket created without it is private as before.

`BucketOptions.fileSizeLimit` is the number of bytes as an `int`, the same type that
`Bucket.fileSizeLimit` reports, instead of a string such as `'20MB'`:

```dart skip
// Before
const BucketOptions(public: false, fileSizeLimit: '20MB');
```

```dart
// After
const BucketOptions(fileSizeLimit: 20 * 1000 * 1000);
```

#### Storage methods without a result return `void`

The methods that only confirmed success with a message from the server complete with `void` and
throw a `StorageException` on failure as before: `createBucket`, `updateBucket`, `emptyBucket`,
`deleteBucket`, `deleteBucketLifecycle`, `purgeBucketCache`, `purgeProjectCache`,
`deleteAnalyticsBucket`, `move` and `purgeCache`. `createBucket` used to return the id it was
given, so keep using that id.

`copy` returns an `UploadResponse` like `upload` does, instead of the key prefixed with the
bucket id. That key is its `fullPath`, and `path` is the key within the bucket:

```dart skip
// Before
final key = await supabase.storage.from('avatars').copy('a.png', 'b.png');
```

```dart
// After
final copy = await supabase.storage.from('avatars').copy('a.png', 'b.png');
final key = copy.fullPath;
```

#### `SignedUrl` is removed

`SignedUrl` was only the base class of the `createSignedUploadUrl` response, which is now the
standalone `SignedUploadUrlResponse` with the same `path` and `signedUrl` fields and its `token`.
`SignedUrl.copyWith` is gone with it.

#### `list()` is the cursor-based listing

The offset-based `list()`, which called the legacy `/object/list` endpoint, is removed together
with `SearchOptions` and `SortBy`. `listPaginated()` takes its name, and its types lose the
`Paginated` prefix:

| Before                   | After              |
| ------------------------ | ------------------ |
| `listPaginated()`        | `list()`           |
| `PaginatedSearchOptions` | `ListFilesOptions` |
| `PaginatedListResult`    | `ListFilesResult`  |
| `PaginatedFile`          | `ListedFile`       |
| `PaginatedFolder`        | `ListedFolder`     |

A call to the old `list()` moves its folder into `prefix`, ending in a `/`, and sets
`withDelimiter` to list one level like before. The result is a page with the files in `objects` and
the subfolders in `folders`, instead of one list where a folder is a `FileObject` without an `id`:

```dart skip
// Before
final files = await supabase.storage
    .from('avatars')
    .list(
      path: 'public',
      searchOptions: const SearchOptions(
        limit: 50,
        sortBy: SortBy(column: 'created_at', order: SortDirection.descending),
      ),
    );
```

```dart
// After
final page = await supabase.storage
    .from('avatars')
    .list(
      options: const ListFilesOptions(
        prefix: 'public/',
        withDelimiter: true,
        limit: 50,
        sortBy: FileSort(
          column: FileSortColumn.createdAt,
          order: SortDirection.descending,
        ),
      ),
    );
final names = page.objects.map((file) => file.key);
```

`ListedFile.name` is the path within the bucket, including the prefix, where `FileObject.name` was
relative to the folder. With `withDelimiter`, `key` usually holds the last path segment, the file
name without its folders, and is `null` otherwise.

Some things the old endpoint did have no direct replacement:

- **Case-insensitive matching.** The old endpoint lowercased the path and the keys, so `public` also
  found `Public/`. The prefix is now matched as written.
- **`offset`.** Page with the cursor instead: while `hasNext` is `true`, pass the `nextCursor` of
  the previous page as `ListFilesOptions.cursor`.
- **Sorting by any column.** `FileSortColumn` has `name`, `createdAt` and `updatedAt`. Sort a page
  yourself for anything else.
- **`search`.** It was appended to the path, so `path: 'photos'` with `search: 'cat'` becomes
  `prefix: 'photos/cat'`.

The endpoint behind `list()` first shipped in Supabase Storage v1.19.0, so older self-hosted
servers can no longer be listed. A hosted project whose storage schema predates it answers with a
`StorageApiException` with status code 400 and the message
`This feature is not available for your tenant`, and `list()` does not fall back to the old
endpoint. Newer storage servers also set its `errorCode` to `FeatureNotEnabled`.

#### Storage wire helpers are internal

The `StorageFileApi` constructor is internal. Get one for a bucket with
`supabase.storage.from(bucketId)` instead. The methods that encode options for a request,
`ListBucketsOptions.toQueryParameters`, `FileSort.toJson` and `ListFilesOptions.toJson` (`toMap`
in v2), and `Vector.toJson`, are internal too.

### Errors

#### Service exceptions share one base

`AuthException`, `PostgrestException`, `StorageException`, `FunctionsException`,
`RealtimeException` and `IcebergException` now extend a shared `SupabaseException`. The ones
reporting a response from a service also mix in `SupabaseApiException`, and the ones thrown when
no response arrived mix in `SupabaseTransportException`:

```dart skip
abstract class SupabaseException implements Exception {
  final String message;
  final String? errorCode;
  final String? requestId;
}

mixin SupabaseApiException on SupabaseException {
  int get statusCode;
  Map<String, String> get headers;
  String? get body;
}

mixin SupabaseTransportException on SupabaseException {
  Object? get cause;
}
```

Both types are re-exported from every package, so one catch handles a failure from any service:

```dart
try {
  await supabase.from('countries').select();
} on SupabaseApiException catch (error) {
  print('${error.statusCode}: ${error.message}');
} on SupabaseException catch (error) {
  print(error.message);
}
```

The renames:

| Before                                         | After                                                                      |
| ---------------------------------------------- | -------------------------------------------------------------------------- |
| `AuthException.statusCode` (`String?`)         | `AuthApiException.statusCode` (`int`)                                      |
| `AuthException.code`                           | `AuthException.errorCode`                                                  |
| `AuthPKCEGrantCodeExchangeError`               | `AuthPKCEGrantCodeExchangeException`                                       |
| `StorageException.statusCode` (`String?`)      | `StorageApiException.statusCode` (`int`)                                   |
| `StorageException.error`                       | `errorCode`                                                                |
| `StorageException.fromJson(json, '404')`       | `StorageApiException.fromJson(json, 404)`                                  |
| `PostgrestException` for a service error       | `PostgrestApiException`; `PostgrestException` is now the base of all three |
| `PostgrestException.code`                      | `PostgrestApiException.errorCode`, with the HTTP status in `statusCode`    |
| `PostgrestException.fromJson(json, code: 409)` | `PostgrestApiException.fromJson(json, statusCode: 409)`                    |
| `PostgrestException.toJson()` key `code`       | `code` holds only `errorCode`, the HTTP status is under `statusCode`       |
| `FunctionsHttpException`                       | `FunctionsApiException`                                                    |
| `FunctionException`                            | `FunctionsException`                                                       |
| `FunctionException.status` (`int`)             | `FunctionsApiException.statusCode`                                         |
| `FunctionException.reasonPhrase`               | folded into `message`                                                      |
| `FunctionsFetchException.status == 0`          | no status at all, no response reached the client                           |
| `FunctionResponse`                             | `FunctionsResponse`                                                        |
| `FunctionResponse.status`                      | `FunctionsResponse.statusCode`                                             |

The per-service bases no longer have a status, so narrow a catch that reads one to the API type,
for example `on AuthApiException` with `error.statusCode == 429` instead of `on AuthException` with
`error.statusCode == '429'`.

Four changes go beyond a rename:

- `PostgrestApiException.errorCode` is only ever the PostgREST or PostgreSQL code and `statusCode`
  only ever the HTTP status, where `PostgrestException.code` held either. A duplicate key violation
  reads as `statusCode: 409, errorCode: '23505'`.
- `AuthSessionMissingException` and `AuthInvalidJwtException` report no status, only the
  `errorCode` values `session_missing` and `invalid_jwt`. `AuthSessionMissingException` takes its
  `message` as a named parameter.
- `AuthRetryableFetchException` covers only the case where the request never reached the service.
  A retryable 5xx is an `AuthRetryableApiException`. Catch `AuthRetryableException` to get both.
- `FunctionsException` gained a `message` and an `errorCode`, taken from the `message` and `code`
  of a JSON error body, then from the response's reason phrase or a per-subtype default. The
  response body is still in `details`.

`AuthUnknownException` no longer reports a status of its own. Read it from `originalError` when that
is an `http.Response`.

#### `FunctionsException` is sealed

`FunctionsException` is a `sealed class`, so a switch over it is exhaustive at compile time:

```dart
try {
  await supabase.functions.invoke('hello');
} on FunctionsException catch (error) {
  final message = switch (error) {
    FunctionsFetchException() => 'The request never reached the function',
    FunctionsRelayException() => 'The relay reported an error',
    FunctionsApiException() => 'The function returned ${error.statusCode}',
  };
}
```

`FunctionsRelayException` extends `FunctionsApiException`, so it has to come first. A bare
`FunctionsException` can no longer be constructed, extended or implemented; name one of the three
subtypes instead.

Every failure of `invoke()` other than an abort or a failing `accessToken` callback, which throws
an `AccessTokenException`, is one of the three. A body that cannot be encoded as JSON, or a
multipart `body` that is not a map of strings, throws a `FunctionsFetchException` before anything
is sent, where it used to throw a `JsonUnsupportedObjectError` or a `TypeError`. A
successful response whose JSON body does not parse, or whose text body is not valid UTF-8,
throws a `FunctionsFetchException` caused by the `FormatException`, where it used to throw the
`FormatException` itself.

#### Edge Function regions are a `FunctionsRegion`

The `region` of `invoke()`, `FunctionsClient` and `FunctionsClientOptions` takes a
`FunctionsRegion` instead of a `String`. The named constants rule out spelling mistakes, and a raw
string no longer compiles as a `region`; `FunctionsRegion.custom` still takes any string:

```dart skip
// Before
await supabase.functions.invoke('hello', region: 'eu-west-1');
```

```dart
// After
await supabase.functions.invoke('hello', region: FunctionsRegion.euWest1);
```

`FunctionsRegion.any` replaces `'any'`, and `FunctionsRegion.custom('me-central-1')` sends a
region that has no constant yet.

#### Edge Function responses decode every JSON type

`FunctionsResponse.data` is decoded as JSON for `application/json` and for every `+json` type,
such as `application/problem+json`, which used to come back as a `String`. An empty JSON body is
`null` instead of `""`. The response headers are now in `FunctionsResponse.headers`.

#### Edge Function responses that are not text are a `Uint8List`

A response is decoded as a `String` only when its type is a `text/` type, `application/xml`, a
`+xml` type, `application/javascript`, a type other than `application/octet-stream` with a
`charset` parameter, or when it has no `Content-Type`. It is decoded with the declared
charset when Dart supports it, and UTF-8 otherwise. Every other type that is not JSON or
`text/event-stream`, such as `image/png`, `application/pdf` or `audio/mpeg`, is a `Uint8List` of the
body, as `application/octet-stream` already was. Such a body used to be decoded as UTF-8, so
`invoke()` threw a `FormatException` for an image or a PDF and the bytes were lost. The `details` of
a `FunctionsApiException` follow the same rule, except that a `text/event-stream` body and JSON that
does not parse are a `String`.

Any other text type without a `charset`, such as `application/yaml`, is a `Uint8List` as well.
Decode it with `utf8.decode`:

```dart file
import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<String> config(SupabaseClient supabase) async {
  final response = await supabase.functions.invoke('config');
  return utf8.decode(response.data as Uint8List);
}
```

#### The Iceberg exceptions join the same hierarchy

`IcebergException` splits into two, the same way the other packages do:

|                           |                                                                       |
| ------------------------- | --------------------------------------------------------------------- |
| `IcebergNetworkException` | no response was received from the catalog, so there is no status code |
| `IcebergApiException`     | the catalog answered, so `statusCode` is a real, non-nullable status  |

`IcebergApiException` is the sealed base for the response-backed subtypes, which are unchanged:
`IcebergNotFoundException`, `IcebergConflictException`, `IcebergAuthenticationTimeoutException`,
`IcebergCommitStateUnknownException`, `IcebergServerException` and `IcebergUnknownException`.

| Before                             | After                                                               |
| ---------------------------------- | ------------------------------------------------------------------- |
| `IcebergException.type`            | `errorCode`, from `SupabaseException`                               |
| `IcebergException.statusCode`      | `IcebergApiException.statusCode`; gone from the network case        |
| `IcebergException.statusCode == 0` | catch `IcebergNetworkException`, or check `is SupabaseApiException` |
| `IcebergException.fromResponse`    | `IcebergApiException.fromResponse`                                  |

`message`, `code` and `details` keep their names. `code` is still the Iceberg numeric error code,
unrelated to `errorCode`, the string error type such as `NoSuchTableException`.

#### A request that gets no response throws a transport exception

A request that never received a response, because the connection failed or timed out, used to let
`ClientException` or `TimeoutException` through in postgrest and storage. Every package now wraps it
in an exception that mixes in `SupabaseTransportException`, with the original error in `cause`:

| Package              | Exception                     |
| -------------------- | ----------------------------- |
| `postgrest`          | `PostgrestTransportException` |
| `supabase_storage`   | `StorageTransportException`   |
| `supabase_auth`      | `AuthRetryableFetchException` |
| `supabase_functions` | `FunctionsFetchException`     |
| `supabase_realtime`  | `RealtimeTransportException`  |
| `iceberg`            | `IcebergNetworkException`     |

A request aborted through its `abortSignal` still throws `RequestAbortedException`.

```dart skip
// Before
try {
  await supabase.from('countries').select();
} on ClientException {
  // offline
} on TimeoutException {
  // the request timeout elapsed
}
```

```dart
// After
try {
  await supabase.from('countries').select();
} on SupabaseTransportException catch (error) {
  // Offline, or the request timeout elapsed.
  print(error.cause);
}
```

The three packages that already wrapped the failure changed how they expose the error:

| Before                                     | After                                                         |
| ------------------------------------------ | ------------------------------------------------------------- |
| `FunctionsFetchException(details:)`        | `FunctionsFetchException(cause:)`; `details` still returns it |
| `IcebergNetworkException(details:)`        | `IcebergNetworkException(cause:)`; `details` still returns it |
| `AuthRetryableFetchException.message` only | `cause` added, with the error the message was built from      |

#### A failing `accessToken` callback throws `AccessTokenException`

postgrest, storage and functions used to report an exception from the `accessToken` callback as a
transport exception. They now throw an `AccessTokenException` with the callback's error in `cause`,
and neither send nor retry the request. Catch `AccessTokenException` where you caught the transport
exception for token failures. An exception that is already a `SupabaseException`, such as an
`AuthException` from a failed session refresh, is thrown as is.

#### Realtime throws exceptions instead of strings

`supabase_realtime` threw bare strings for misuse and a plain `Exception` for a failed
`httpSend()`. The failures now have types:

| Before                                                          | After                                                                    |
| --------------------------------------------------------------- | ------------------------------------------------------------------------ |
| `subscribe()` called twice throws a `String`                    | returns the channel; `StateError` once closed or its client is disposed  |
| `onPostgresChanges()` after `subscribe()` throws a `String`     | `StateError`                                                             |
| `track()` or `untrack()` before `subscribe()` throws a `String` | resolves with `ChannelResponse.error`                                    |
| `httpSend()` times out with a `TimeoutException`                | `RealtimeTransportException` with the `TimeoutException` as `cause`      |
| `httpSend()` gets a non-202 status, as `Exception(message)`     | `RealtimeApiException` with `statusCode`, `requestId`, `headers`, `body` |
| `onStatusChange` reports `channelError` with an `Exception`     | `RealtimeException` with the server's reason as `message`                |

Replace a `toString()` check such as `contains('404')` with `on RealtimeApiException` and its
`statusCode`. The message of a declined join no longer carries the quotes of a JSON-encoded string.
`RealtimeSubscribeException`, which `stream()` delivers to its error handler, now extends
`RealtimeException`, with `status` and `details` unchanged.

#### A failed realtime connection is a `RealtimeTransportException`

A WebSocket connection that fails, such as an upgrade the server refuses, used to be reported as the
raw `WebSocketChannelException`, whose text holds the endpoint URL with the API key. It is now a
`RealtimeTransportException` with the raw error in `cause`, on `RealtimeClient.onStatusChange` and
with the `channelError` status of each channel:

```dart skip
// Before
supabase.realtime.onStatusChange.listen(
  (_) {},
  onError: (error) {
    if (error is WebSocketChannelException) {
      print('Connection failed: ${error.inner}');
    }
  },
);
```

```dart
// After
supabase.realtime.onStatusChange.listen(
  (_) {},
  onError: (error) {
    if (error is RealtimeTransportException) {
      print('Connection failed: ${error.message}');
    }
  },
);
```

### Requests, retries and tokens

#### Automatic retry is a switch with a fixed rule

The database and storage clients decide which requests are safe to repeat, how often and how long
to wait. You can only turn their retries on or off.

| Before                                                                                                                                              | After                                                                             |
| --------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| `PostgrestClient(retryEnabled: …, retryCount: …)`                                                                                                   | `PostgrestClient(autoRetry: …)`                                                   |
| `PostgrestClientOptions(retryEnabled: …, retryCount: …)`                                                                                            | `PostgrestClientOptions(autoRetry: …)`                                            |
| `PostgrestBuilder`, `PostgrestQueryBuilder` and `PostgrestRpcBuilder` constructors, same parameters                                                 | `autoRetry: …`                                                                    |
| `.retry(enabled: …, count: …)`                                                                                                                      | `.retry(enabled: …)`                                                              |
| `SupabaseStorageClient(retryAttempts: 5)`                                                                                                           | removed, see [below](#storage-retries-reads-by-default-and-never-retries-uploads) |
| `StorageClientOptions(retryAttempts: 5)`                                                                                                            | removed, `StorageClientOptions(autoRetry: …)` switches reads                      |
| `upload(…, retryAttempts: 5)` and the same parameter on `uploadBinary`, `uploadToSignedUrl`, `uploadBinaryToSignedUrl`, `update` and `updateBinary` | removed                                                                           |

A database GET or HEAD request that fails with a network error, a `503` or a `520` is retried up to
3 times. The n-th retry sends `X-Retry-Count: n` and waits a random delay of up to 1, 2 and 4
seconds, where v2 waited exactly 1, 2 and 4 seconds. A `Retry-After` header of up to 30 seconds
replaces the delay, and a longer one ends the retries.

The auth token refresh still takes a `SupabaseRetryOptions`, through
`AuthClientOptions.retryOptions`.

#### Storage retries reads by default and never retries uploads

v2 retried only uploads, and only when `retryAttempts` was set. Since storage may already have
stored the file when the connection dropped, a retried upload could fail as a duplicate, so uploads
are now sent once. Resumable uploads keep retrying by their own rules.

Requests that only read are retried instead: downloads, the details of a file or a bucket, and the
listings. One that fails with a network error or a `408`, `500`, `502`, `503`, `504`, `520` to
`524` or `530` is retried up to 2 times, waiting a random delay of up to 500 ms and 1 s. A `429` is
only retried when its `Retry-After` says when, and a `Retry-After` of up to 20 seconds replaces the
delay. Pass `StorageClientOptions(autoRetry: false)` to turn this off.

#### The request timeout bounds idle time, not the whole request

`requestTimeout` used to be a deadline for a whole PostgREST attempt. It now bounds how long an
attempt may go without progress, restarting whenever a chunk of the response arrives. The option is
now also available on auth, storage and functions, and as a default for all of them on
`SupabaseClient`. To cap the total time a query may take, use `timeout()` on the builder, which
cancels the request and any pending retry once the time limit passes:

```dart
await supabase.from('countries').select().timeout(const Duration(seconds: 10));
```

#### The retried status codes are no longer configurable

`503 Service Unavailable` and `520 Unknown Error` are the only responses that are retried, and the
set is fixed.

| Before                                            | After                                  |
| ------------------------------------------------- | -------------------------------------- |
| `PostgrestClient(retryableStatusCodes: …)`        | removed                                |
| `PostgrestClientOptions(retryableStatusCodes: …)` | removed                                |
| `PostgrestClient.defaultRetryableStatusCodes`     | `PostgrestClient.retryableStatusCodes` |

If you retried a status code outside that set, catch the `PostgrestApiException` and check its
`statusCode` yourself.

#### `setAccessToken()` is gone from the rest, storage and functions clients

`PostgrestClient.setAccessToken()`, `SupabaseStorageClient.setAccessToken()` and
`FunctionsClient.setAccessToken()` are removed. `RealtimeClient.setAccessToken()` stays.

`SupabaseClient` already sends the signed-in user's token on every request, so most code only drops
the call. Otherwise:

- On a client you construct yourself, pass an `accessToken` callback, which is resolved before
  every request, or an `Authorization` header for a token that never changes. Passing both asserts.

  ```dart skip
  // Before
  final functions = FunctionsClient(functionsUrl, {'apikey': anonKey});
  functions.setAccessToken(jwt);
  ```

  ```dart file
  // After
  import 'package:supabase/supabase.dart';

  FunctionsClient functionsClient(Future<String?> Function() currentJwt) {
    return FunctionsClient(
      'https://your-project.supabase.co/functions/v1',
      {'apikey': 'your-publishable-key'},
      accessToken: currentJwt,
    );
  }
  ```

- For a single call, pass the header to that call, through `headers:` on `invoke()` or
  `accessToken(jwt)` on a query, which sends `Authorization: Bearer <jwt>`.
- To pin a token on a client from `SupabaseClient`, call
  `setHeader('Authorization', 'Bearer $jwt')` on `supabase.storage` or `supabase.functions`, and
  for the rest client assign it through `supabase.headers`.

#### Client header maps are unmodifiable

Every `headers` getter returns an unmodifiable view, and mutating one throws an `UnsupportedError`.

| Before                                            | After                                                      |
| ------------------------------------------------- | ---------------------------------------------------------- |
| `supabase.auth.headers['X-Foo'] = 'bar'`          | `supabase.headers = {...supabase.headers, 'X-Foo': 'bar'}` |
| `supabase.functions.headers['X-Foo'] = 'bar'`     | `supabase.headers = {...supabase.headers, 'X-Foo': 'bar'}` |
| `supabase.storage.headers['X-Foo'] = 'bar'`       | `supabase.storage.setHeader('X-Foo', 'bar')`               |
| `storage.from('bucket').headers['X-Foo'] = 'bar'` | `storage.from('bucket').setHeader('X-Foo', 'bar')`         |
| `authClient.headers['X-Foo'] = 'bar'`             | `authClient.setHeader('X-Foo', 'bar')`                     |
| `functionsClient.headers['X-Foo'] = 'bar'`        | `functionsClient.setHeader('X-Foo', 'bar')`                |

Assigning `SupabaseClient.headers` propagates the new headers to every sub-client at once.
`SupabaseStorageClient.vectors` builds a new client on each access, so it always carries the
current headers.

#### Names and ids in a request path are encoded

A table, function, bucket or Iceberg name, and an id such as `factorId` or `passkeyId`, is
percent-encoded as one segment of the request path, so a `/`, `?` or `..` in it can no longer reach
another endpoint. Pass these values as they are. A value you encoded yourself, such as
`from(Uri.encodeComponent(name))`, is now encoded twice and is not found.

An empty value, `.` and `..` throw an `ArgumentError` before any request is sent. So does an
`authorizationId` of the OAuth server API that holds anything other than letters, digits, `-` and
`_`. `functions.invoke()` still sends a subpath and a query string in the function name, such as
`invoke('api/users?page=2')`, but throws an `ArgumentError` for a name with a `.` or `..` segment.

#### Redirects to another origin are returned instead of followed

Outside the web, the client follows a redirect only when its scheme, host and port match the
request. A redirect to another origin, including another Supabase subdomain such as
`project.storage.supabase.co` or an upgrade from `http` to `https`, is no longer followed. It comes
back like any other response outside the 2xx range, so a query, an Edge Function call or a storage
call throws its service exception with the 3xx status. To follow such a redirect, read its
`location` from the `headers` of the `SupabaseApiException` and request that URL yourself.

#### An `Authorization` header passed to `SupabaseClient` reaches the auth client

An `Authorization` or `apikey` header in the `headers:` of the `SupabaseClient` constructor used to
be replaced with the API key on the auth client, while one assigned through `supabase.headers` was
kept. Both are now kept, so auth requests send the header instead of the API key. To keep the old
behavior, set the header on the individual calls instead of on the client.

#### JSON encoding and decoding is behind the `AsyncJsonCodec` interface

`SupabaseClient`, `PostgrestClient` and `FunctionsClient` take an `AsyncJsonCodec` through
`jsonCodec:` instead of a `YAJsonIsolate` through `isolate:`. The same rename applies to
`PostgrestBuilder`, `PostgrestQueryBuilder` and `PostgrestRpcBuilder`, and `Supabase.initialize`
takes `jsonCodec:` too.

```dart skip
// Before
final client = SupabaseClient(url, key, isolate: YAJsonIsolate()..initialize());
```

```dart
// After
final jsonCodec = YAJsonIsolate();
final client = SupabaseClient(
  'https://your-project.supabase.co',
  'your-publishable-key',
  jsonCodec: jsonCodec,
);

// A codec passed in belongs to the caller. Dispose it after every client that
// uses it.
await client.dispose();
await jsonCodec.dispose();
```

`YAJsonIsolate.initialize()` is removed, because there is nothing to initialize, so delete the
call. On web, `YAJsonIsolate` is no longer `const`, and using it after `dispose()` throws a
`StateError` as it already did on other platforms.

Implement `AsyncJsonCodec` to encode and decode JSON your own way. `YAJsonIsolate` is exported by
`supabase` and `supabase_flutter`.

#### Requests carry a `traceparent` by default

`TracePropagationOptions.enabled` is gone, so drop `enabled: true`. Every request to a Supabase host
now carries a `traceparent`: the one your `traceContextProvider` returns, or, when there is no
provider or it returns no `traceparent`, one the client originates with a new random trace id,
shared by the retries of the call. An originated trace is flagged as not sampled, and its id is on
`SupabaseException.traceId` when the request fails.

On the web, requests to Edge Functions get no originated trace by default, since an Edge Function
whose CORS allow-list does not include `traceparent` would reject the browser's preflight. Pass
`originateFunctionTraces: true` once your functions allow it.

To send no trace headers at all, as v2 did by default, turn origination off and pass no provider:

```dart
await Supabase.initialize(
  url: 'SUPABASE_URL',
  publishableKey: 'SUPABASE_PUBLISHABLE_KEY',
  tracePropagationOptions: const TracePropagationOptions(
    originateTraces: false,
  ),
);
```

### Shared types

#### Timestamps are `DateTime` instead of `String` or `int`

Every timestamp the SDK returns is a `DateTime` in UTC instead of an ISO 8601 `String` or a Unix
timestamp `int`.

| Type           | Fields                                                                                                                                        | Before                | After       |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------- | --------------------- | ----------- |
| `Session`      | `expiresAt`                                                                                                                                   | `int?` (Unix seconds) | `DateTime?` |
| `User`         | `createdAt`                                                                                                                                   | `String`              | `DateTime`  |
| `User`         | `confirmationSentAt`, `recoverySentAt`, `emailChangeSentAt`, `invitedAt`, `emailConfirmedAt`, `phoneConfirmedAt`, `lastSignInAt`, `updatedAt` | `String?`             | `DateTime?` |
| `UserIdentity` | `createdAt`, `lastSignInAt`, `updatedAt`                                                                                                      | `String?`             | `DateTime?` |
| `OAuthClient`  | `createdAt`, `updatedAt`                                                                                                                      | `String`              | `DateTime`  |
| `Bucket`       | `createdAt`, `updatedAt`                                                                                                                      | `String`              | `DateTime`  |
| `FileObject`   | `createdAt`, `updatedAt`                                                                                                                      | `String?`             | `DateTime?` |
| `FileObjectV2` | `createdAt`                                                                                                                                   | `String`              | `DateTime`  |
| `FileObjectV2` | `lastModified`                                                                                                                                | `String?`             | `DateTime?` |
| `ListedFile`   | `createdAt`, `updatedAt`                                                                                                                      | `String?`             | `DateTime?` |

```dart skip
// Before
final expiresAt = supabase.auth.currentSession?.expiresAt;
final expiry = expiresAt == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
final createdAt = DateTime.parse(user.createdAt);
```

```dart
// After
final expiry = supabase.auth.currentSession?.expiresAt;
final createdAt = supabase.auth.currentUser?.createdAt;
```

`toJson()` output is unchanged, so sessions persisted by v2 are still readable by v3. Three
behavioural details are worth checking:

- The `DateTime` values are in UTC. `DateTime` equality takes the time zone flag into account, so
  compare against `DateTime.utc(...)` rather than `DateTime(...)`, or call `toLocal()` first.
- `User.createdAt` used to fall back to an empty string when the field was missing and now throws a
  `FormatException`.
- A timestamp naming a date that does not exist is rejected rather than rolled forward.
  `DateTime.parse` reads `2019-02-29` as 1 March 2019; parsing now throws a `FormatException`.

#### Plural enum names singularized

| Before                         | After                         | Package             |
| ------------------------------ | ----------------------------- | ------------------- |
| `SocketStates`                 | `SocketState`                 | `supabase_realtime` |
| `PostgresTypes`                | `PostgresType`                | `supabase_realtime` |
| `AuthenticatorAssuranceLevels` | `AuthenticatorAssuranceLevel` | `supabase_auth`     |
| `LoadTableSnapshots`           | `TableSnapshotScope`          | `iceberg`           |

Apart from `TableSnapshotScope.references`, no enum values changed, so the only work is renaming the
type where you name it explicitly.

#### One shared `SortDirection` for every sort direction

| Before            | After           |
| ----------------- | --------------- |
| `BucketSortOrder` | `SortDirection` |
| `FileSortOrder`   | `SortDirection` |
| `SortDirection`   | unchanged       |

The values are unchanged, so only the type name moves.

#### `HttpMethod` is one shared enum

`supabase_functions` and `postgrest` each declared their own `HttpMethod`. There is now one, shaped
like postgrest's and re-exported from both, so imports are unchanged and postgrest callers are
unaffected. For `functions.invoke`, two things changed:

- `head` was added, so an exhaustive `switch` over `HttpMethod` no longer compiles until you handle
  it.
- The values were reordered, so `index` shifted for `post` (1 to 2), `put` (2 to 3) and `delete`
  (3 to 5). This is not a compile error, so replace any persisted `index` with `name`.

The enum also exposes `value`, the uppercase wire form, in place of `method.name.toUpperCase()`.

### Testing

#### `supabase_test` matches methods with `HttpMethod` and takes the `initializeTestSupabase` names

The `method` parameter of `MockSupabaseHttpClient.requestsTo` and of every `stub*` method is an
`HttpMethod` instead of a `String`. `testSupabaseClient` takes the same parameter names as
`initializeTestSupabase` from `package:supabase_flutter/testing.dart`.

| Before                                   | After                                                  |
| ---------------------------------------- | ------------------------------------------------------ |
| `method: 'POST'`                         | `method: HttpMethod.post`                              |
| `testSupabaseClient(apiKey: key)`        | `testSupabaseClient(publishableKey: key)`              |
| `testSupabaseClient(realtime: realtime)` | `testSupabaseClient(realtimeTransport: realtime.call)` |

Both helpers now default to an `sb_publishable_` key instead of an unsigned anon JWT. A signed-out
edge function call therefore no longer sends an `Authorization` header, as with a production
publishable key. Pass a JWT as `publishableKey` if a test relies on the old headers.

#### `supabase_test` fails fast and signs in with `signedIn`

- `testSupabaseClient` and `initializeTestSupabase` no longer retry database and storage requests
  and token refreshes, so a stubbed failure surfaces at once instead of after the backoff delays.
  Pass `autoRetry: true` to a test that exercises retry handling, and wrap its requests in
  `withoutRetryDelays` to skip the delays.
- A request no stub matches still throws a `StateError`, and is now also reported to the current
  zone as an uncaught error. It therefore fails the test even when the code under test catches the
  error, or auth and functions wrap it in a `SupabaseTransportException`. Pass
  `MockSupabaseHttpClient(reportUnmatchedRequests: false)` to a test that expects an unmatched
  request to fail.
- `signInTestUser` emits `AuthChangeEvent.signedIn` instead of `tokenRefreshed`, as a real sign-in
  does. Update listeners and expectations that waited for `tokenRefreshed`.
