# supabase_typegen

Generates typed Supabase table definitions from your database schema, so
query results never expose raw `Map<String, dynamic>` data.

For every table the generator emits:

- a zero-cost row extension type over the decoded JSON map with typed getters,
- `Insert` and `Update` value types that enforce required columns at the
  construction site and are the only values the typed `insert`, `upsert` and
  `update` methods accept. A parameter left out leaves the column out of the
  request, and `null` writes SQL NULL, which only the parameter of a nullable
  column accepts. Read-only relations such as materialized views get neither,
  so those methods cannot be called on them,
- a `PostgrestTable` definition that carries the schema of the table, so
  `client.table(Books.table)` queries the right schema without a `.schema()`
  call, and `PostgrestColumn` tokens for compile-time checked filters and
  orderings, with nullable columns as `PostgrestNullableColumn` so `isNull()`
  only exists where it can match, and range columns typed
  `PostgresRange<int>`, `PostgresRange<num>`, `PostgresRange<PostgresDate>`
  or `PostgresRange<DateTime>`, and multirange columns typed
  `PostgresMultirange` the same way, so the range operators only exist on
  them,
- `PostgresDate`, `PostgresTime` and `PostgresInterval` for `date`, `time`
  and `timetz`, and `interval` columns, value types that keep what a `DateTime`
  or `Duration` cannot: a calendar date without a time of day, a time of day
  with its UTC offset, and months, days and clock time kept apart,
- `PostgrestToOneRelation` and `PostgrestToManyRelation` members for every
  foreign key between two generated tables of one schema, named after the
  table on the other side. A relation goes into a `selectOnly` list and the
  embedded rows are read back through it, `book.authors?.name`. When two keys
  point at the same table the embed carries the constraint hint and is aliased
  to the member name, so each comes back under its own key. Keys into another
  schema and self-referential keys get no member, since PostgREST resolves
  embeds within the schema of the request only and needs a computed
  relationship to embed a table into itself,
- `PostgrestComputedField` members for computed fields, functions whose only
  argument is the table's row type and that return a scalar, and
  `PostgrestToOneRelation.computed` and `PostgrestToManyRelation.computed`
  members for computed relationships, such functions returning a row or a set
  of rows of a generated table. PostgREST leaves both out of `*`, so they are
  no getters of the row type: a computed field goes into a `selectOnly` list
  and is read back as a nullable value, `book.titleUpper`, and a
  computed relationship embeds like a foreign key relation. A function named
  like a column gets no member, since PostgREST resolves the name to the
  column, and a computed relationship named like the table of a foreign key
  embed replaces that embed, since PostgREST resolves the name to the
  function,
- Dart enums for Postgres enums, with wire-name mapping. Reading a label the
  enum does not know, such as one a later migration added, throws an
  `ArgumentError`; see [Adding an enum value](#adding-an-enum-value). A text
  column whose check constraint limits it
  to a list of values, `CHECK (status IN ('draft', 'published'))`, gets an
  enum of the same shape named after the table and column, `BooksStatus`,
- an extension type for a `json` or `jsonb` column whose check constraint
  matches it against a JSON Schema with
  [pg_jsonschema](https://github.com/supabase/pg_jsonschema),
  `CHECK (jsonb_matches_schema('{"type": "object", …}', settings))`, when
  that schema describes an object with `properties`. It is named after the
  table and column, `ProfilesSettings`, and nested objects after their
  property, `ProfilesSettingsNotifications`. Like a row type it wraps the
  decoded map, with a getter per property, nullable unless the property is
  `required` and does not allow `null`, and a constructor taking the
  properties as named parameters. It implements `PostgrestJson`, so it is an
  operand of the column's filters. `string`, `integer`, `number`, `boolean`,
  `object` and `array` map to `String`, `int`, `num`, `bool`, the nested
  extension type and `List`. A list of one type and `"null"`, or an `anyOf`
  or `oneOf` of one schema and `{"type": "null"}`, is that type made
  nullable, and a property whose schema uses anything else, such as `$ref`,
  any other `oneOf` or list of types, is `Object?`. A `json` or `jsonb`
  column without such a schema reads as `PostgrestJson?` on the row and on
  a partial row, read with a pattern such as
  `case final Map<String, dynamic> map`,
- an extension on `PostgrestPartialRow` of the row type, `BooksPartialRow`,
  with a getter per column, computed field and relation, so a row of a
  `selectOnly` reads as `book.title` and an embedded row as
  `book.authors?.name`. Each getter reads its entry with `read`, typed by the
  column rather than by the surrounding code, and throws a `StateError` when
  the `select` list left it out. A getter named like a member of
  `PostgrestPartialRow`, such as `read` or `toRow`, gets a `$`. A `show`
  import of the generated file has to name the extension of every table whose
  partial rows it reads. Aggregates, JSON paths and casts are built at the
  call site and are still read with `read`,
- an extension method on `PostgrestRpc` for every function PostgREST exposes
  under `/rpc`, so `client.rpc.searchBooks(query: 'dart')` takes the
  arguments as typed parameters, optional where the function declares a
  default, and resolves to a typed result. A function returning rows of a
  generated table resolves to those rows and can be filtered, ordered and
  paged with the table's column tokens, and one returning a single row to
  that row, or `null` when it finds none; a `RETURNS TABLE (…)` function gets a
  row type and column tokens of its own, with a column nullable unless the
  metadata says it cannot be `NULL` (see the known limitations); a scalar
  comes back converted and
  nullable, since a function can always return `NULL`. Calls are sent as a
  `POST`. A function whose arguments fit in query parameters, so none of
  them is a row, an array or `json`, also takes `get`, which sends the call
  as a `GET` in read-only access mode, so that it is retried like a select.
  A function that writes fails when called with `get`. An argument that starts
  like a filter, such as `eq.foo`, or that is passed as `null` keeps the call
  a `POST`, which is not retried and may write. Functions of a schema
  other than `public` carry the schema as a prefix, `inventoryRestock`. Of
  overloaded functions, the overload with the fewest arguments is named after
  the function and every other one spells out its arguments,
  `booksOfWithAuthorNameAndMaxPrice`; an overload PostgREST cannot resolve
  gets no method, only a comment saying why. `client.rpc('fn', params: …)`
  still makes an untyped call.

The schemas are generated into one file. Objects of the `public` schema are
named after themselves, `books` becomes `Books`, `BooksRow`, `BooksInsert`
and `BooksUpdate`; objects of any other schema carry the schema as a prefix,
so `inventory.books` becomes `InventoryBooks` and `InventoryBooksRow`, and
its `condition` enum `InventoryCondition`.

A name the generated code itself uses, such as `String`, gets `$`. When
several columns or enum labels convert to the same Dart name, the one in
lowercase keeps it and the others get `$` and their own spelling, `name` and
`name$Name`. When several schema objects convert to the same type name, an
object of `public` keeps it over one of another schema, then one with a
lowercase name over a quoted one, then a table over an enum. Names derived
from a column, of a check constraint enum or a JSON Schema object, come last.

## Usage

Add `supabase_typegen` as a dev dependency of your project and generate the
types with the
[Supabase CLI](https://supabase.com/docs/guides/cli/getting-started),
version 3.0.0 or newer, from the directory of the project's
`pubspec.yaml`. The CLI runs this package with `dart run` in that directory,
so it must be a dev dependency there. In a Flutter project, use
`flutter pub add dev:supabase_typegen`. When the package resolves without
the project depending on it, for example through another member of a pub
workspace, the tool warns and generates the types anyway.

```sh
dart pub add dev:supabase_typegen

# The database of the running local Supabase stack (`supabase start`).
supabase gen types --lang dart > lib/supabase_schema.g.dart

# The project linked with `supabase link`, or any project by ref.
supabase gen types --lang dart --remote > lib/supabase_schema.g.dart
supabase gen types --lang dart --remote=abcdefghijklmnopqrst > lib/supabase_schema.g.dart

# Any Postgres database, by its postgresql:// URL with the password in it.
supabase gen types --lang dart --remote="$DATABASE_URL" > lib/supabase_schema.g.dart
```

The CLI looks for the `supabase/` directory in the current directory and its
parents only. When it is elsewhere, such as in a sibling directory of the
app, keep running the command from the app and pass the directory that
contains `supabase/` with `--workdir`, also to the commands that change the
local stack:

```sh
supabase migration up --workdir ../backend
supabase gen types --lang dart --workdir ../backend > lib/supabase_schema.g.dart
```

The `--local` and `--db-url` flags of older CLI versions are deprecated: the
local stack is the default, and `--remote=<db-url>` replaces `--db-url`.

The CLI introspects the database into the `GeneratorMetadata` document of
[`@supabase/postgrest-typegen`](https://github.com/supabase/sdk/tree/main/packages/postgrest-typegen),
the intermediate representation its TypeScript, Go, Swift and Python
generators consume, and pipes it into this package, which generates the Dart
code from it. Without `--schema`, the CLI generates `public` plus the schemas
listed in `api.schemas` of `supabase/config.toml`; pass `--schema` once per
schema to choose them yourself. Only schemas exposed through the Data API can
be queried at runtime. Generating from the local stack keeps the SQL in your
`supabase/` directory the single source of truth, since the CLI generates from
the local database those migrations built.

Never edit the generated file. Regenerate it after every change to the
database schema, whether it came from a migration or the dashboard, and after
upgrading `supabase_typegen` or the Supabase CLI. Commit it, so the project
builds without a database. When generating from the local stack, apply new
migrations to it with `supabase migration up` first, since the CLI reads the
running database and a stack that has not run a migration generates the old
schema. A coding agent learns this workflow from the `supabase-typegen-generate`
[package skill](https://dart.dev/ai/package-skills) this package ships.
Install it into your project with `dart run skills@ get -p supabase_typegen`.

The code is formatted with the `dart format` of the SDK running the tool, for
the language version of the project it is written into (the lower bound of
the `environment.sdk` constraint of the nearest `pubspec.yaml`) and with the
`formatter` settings of its `analysis_options.yaml`, such as `page_width`, so
`dart format` in that project leaves it unchanged. The generated code needs
version 3 of `supabase_flutter`, `supabase` or `postgrest`; the tool exits with
an error when the project's `pubspec.lock` resolves an older one. It also exits
with an error, without writing the file, when a `--schema` does not exist or
the schemas hold nothing to generate. The generated file imports
`PostgrestTable` and `PostgrestColumn` from the library of `supabase_flutter`,
`supabase` or `postgrest`, preferred in that order, that the `pubspec.yaml`
lists under `dependencies`, and from `package:postgrest` when it lists none of
them.

The metadata comes from the database catalog, so nullability, database
defaults, and identity columns are exact: a `NOT NULL` column with a default
reads as non-nullable but stays optional on insert, and `GENERATED ALWAYS`
columns appear in the row type but not in the insert and update types.

## Generated code in action

```dart
final List<BooksRow> books = await supabase
    .table(Books.table)
    .select()
    .where(Books.mood.eq(Mood.happy) & Books.publishedOn.isNull().not())
    .order(Books.createdAt.desc());

await supabase
    .table(Books.table)
    .insert(BooksInsert(authorId: 2, title: 'A typed row', tags: ['dart']));

// Queried in the inventory schema, since the table definition carries it.
final stock = await supabase.table(InventoryStock.table).select();

// An explicit schema still wins, for identical tables in several schemas.
final archived = await supabase
    .schema('archive')
    .table(InventoryStock.table)
    .select();

// A typed method for every function PostgREST exposes.
final BooksRow? book = await supabase.rpc.bookById(bookId: 1);
```

The typed function calls are the extension `DatabaseFunctions` on
`PostgrestRpc`, which the header of the generated file names. An import of
the file with `show` has to list it, since Dart only finds an extension whose
name is imported.

## Adding an enum value

A generated enum only decodes the labels it was generated with, so a row
holding a newer label throws when its column is read. Roll a new label out in
this order:

1. Add the label in a migration of its own, without code that writes it.
2. Regenerate the file from a database that has run the migration, such as
   the local stack, and deploy every app that uses it. An app installed
   from a store keeps running its old build, so wait until those builds are
   no longer in use, or require an update, before the next step.
3. Run the migration in production, then ship the code that writes the label.

The same goes for a value added to a `CHECK (… IN (…))` constraint.

## Known limitations

- `Insert`/`Update` values wrap a map, so `==` compares identity. Compare
  their `toJson()` output, the values as they are sent, with deep equality
  instead.
- Array elements of table columns are assumed non-null (`text[]` maps to
  `List<String>`), since Postgres cannot declare them so; an array containing
  SQL NULL elements throws when the column is read. Arrays of views,
  materialized views and function results, where `array_agg` over a nullable
  column puts NULL in them, have nullable elements (`List<String?>`). A
  function returning rows of a table, `RETURNS SETOF books`, reuses the
  table's row type and its non-null elements.
  Elements convert like a column of their type, so `date[]` is
  `List<PostgresDate>` and `mood[]` a list of the generated enum, except for
  pgvector elements, which stay in their wire representation
  (`List<String>`) because a filter could not tell a vector element from a
  nested array; `postgresVector` decodes them.
- `timestamptz` values are written back in UTC and naive `timestamp` values
  as local wall time. `infinity` and `-infinity` read as
  `postgresTimestamp.infinity` and `postgresTimestamp.negativeInfinity` and
  are written back the same way. `date`, `time`, `timetz` and `interval`
  columns map to `PostgresDate`, `PostgresTime` and `PostgresInterval`,
  which parse what Postgres emits, including `infinity` dates and every
  `IntervalStyle`, and write themselves back as the literal Postgres
  accepts.
- `PostgresTimestamp.serverTime`, `PostgresDate.serverTime` and
  `PostgresTime.serverTime` write `now`, so the database server's clock sets
  the column instead of the client's:
  `BooksUpdate(updatedAt: PostgresTimestamp.serverTime)`. They only mean
  something in a value sent to the server.
- `bytea` columns map to `Uint8List` and are written back as hex literals,
  the format Postgres emits by default; the escape output format is decoded
  as well.
- `pg_lsn` columns map to `PostgresLogSequenceNumber`, which orders in log
  order, `macaddr` and `macaddr8` columns to `PostgresMacAddress`, and `inet`
  and `cidr` columns to `PostgresNetworkAddress`, which also works on the
  web. A `macaddr8` column stores a six byte address with `ff:fe` inserted,
  so it reads back as eight bytes.
- The geometric types map to `PostgresPoint`, `PostgresLine`,
  `PostgresLineSegment`, `PostgresBox`, `PostgresPath`, `PostgresPolygon` and
  `PostgresCircle`. Postgres has no `=` operator for `point` and `polygon`, so
  an `eq` filter on those columns fails on the server. It compares boxes and
  circles by area and paths by their number of points.
- Multirange columns map to `PostgresMultirange`, with bounds typed like
  those of the matching range type. Their range operators take a
  `PostgresMultirange`, since PostgREST reads the operand as the column's
  type.
- `int8` columns map to `int`, which loses precision beyond 2^53 on the web.
- `oid` columns map to `int` and `xid8` columns to `BigInt`, parsed from the
  JSON strings PostgREST sends them as. `numeric` columns map to `num`:
  PostgREST sends them as JSON numbers, and decoding keeps only what a Dart
  `int` or `double` holds, so select the column cast to `text` when every
  digit counts. `NaN` and `Infinity`, which come as JSON strings, read as the
  matching `double` in `numeric`, `real` and `double precision` columns.
- pgvector `vector` and `halfvec` columns map to `List<double>`, carried as
  the `[0.1,0.2]` literal PostgREST sends, and their column tokens compare
  against vector literals. `sparsevec` columns stay `Object?`.
- `int2vector` and `oidvector` columns map to `List<int>`. Their column tokens
  and setters send the space-separated literal these types read, `1 2`. A
  computed field of one of these types, or of a pgvector type, is read the
  same way but filtered with an array literal, which the server rejects. A
  typed stream rejects filters on these columns, because realtime cannot
  compare their values.
- Foreign tables only get `Insert` and `Update` types when their foreign data
  wrapper reports their columns as updatable.
- Foreign keys into another schema get no relation member, since PostgREST
  only embeds tables of the schema a request addresses. The foreign key
  itself is still described, so the column is typed like any other.
- A function taking an unnamed parameter gets a method only when that is its
  sole parameter and of type `json` or `jsonb`, which PostgREST passes as the
  whole request body. Call one taking a sole unnamed `text` parameter through
  `client.rpc('fn', params: …)`; one taking a sole unnamed row parameter is a
  computed field or relationship, reached through its table.
- The parameters of a function are typed non-nullable unless they have a
  default, matching the supabase-js type generator; pass SQL NULL to a
  function without a default through `client.rpc`.
- A domain used by a function, as a parameter, result or computed field, is
  typed `Object`, since the metadata does not record its base type there.
- Postgres records no nullability for the columns of a `RETURNS TABLE (…)`
  function. A column is non-nullable when the last statement of a
  `BEGIN ATOMIC` body reads a `NOT NULL` column the way a view would, or when
  a line of the function comment, `@notNull id, title`, names it; a bare
  `@notNull` line names every column. Any other column, such as every column
  of a `plpgsql` function without the comment, is nullable, and so is every
  column when the metadata predates its `is_nullable` field.
- Only the first single-column check constraint of a column is read, and
  only in the forms Postgres prints `IN (…)` and comparisons joined by `OR`
  as. Only a `text` or `varchar` column gets an enum, since `citext` and
  `char(n)` do not compare values exactly. The metadata does not record a
  column's collation, so one with a nondeterministic collation still gets
  an enum, and a value that differs from the listed ones only in case fails
  to decode. A `NOT NULL` column whose JSON Schema allows `null` at its
  root is `PostgrestJson?`. A view column reading a check-constrained column
  is a `String`, and one reading a column with a JSON Schema is
  `PostgrestJson?`, since a view column has no constraints of its own. A
  JSON Schema `enum` of strings is a `String`.
