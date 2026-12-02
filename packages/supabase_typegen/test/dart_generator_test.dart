import 'dart:convert';
import 'dart:io';

// The package version is internal; the tests read it to check the header.
// ignore: invalid_use_of_internal_member
import 'package:supabase_typegen/src/version.dart';
import 'package:supabase_typegen/supabase_typegen.dart';
import 'package:test/test.dart';

import 'goldens/hostile_fixture.dart';

final _whitespace = RegExp(r'\s+');
final _headerVersion = RegExp(r'supabase_typegen \S+ from');

/// Collapses whitespace so the comparison is stable across formatter
/// versions, and blanks the package version in the header so a release bump
/// does not invalidate the goldens; `tool/regenerate_goldens.dart` refreshes
/// the golden.
String _normalize(String code) => code
    .replaceAll(_whitespace, ' ')
    .replaceFirst(_headerVersion, 'supabase_typegen <version> from')
    .trim();

void main() {
  late DatabaseDescription schema;

  setUpAll(() {
    final document =
        jsonDecode(
              File(
                'test/fixtures/generator_metadata.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    schema = parseGeneratorMetadata(document);
  });

  test('matches the golden output', () {
    final golden = File('test/goldens/supabase_schema.dart').readAsStringSync();

    expect(
      _normalize(generateDartCode(schema)),
      _normalize(golden),
      reason:
          'The generator output changed. Regenerate the golden with '
          '`dart run tool/regenerate_goldens.dart` and review the diff.',
    );
  });

  test('matches the hostile golden output', () {
    final golden = File('test/goldens/hostile_schema.dart').readAsStringSync();

    expect(
      _normalize(generateDartCode(hostileSchema)),
      _normalize(golden),
      reason:
          'The generator output changed for the pathological schema. '
          'Regenerate the golden with `dart run tool/regenerate_goldens.dart` '
          'and review the diff; the checked-in golden is what proves the '
          'generated code analyzes cleanly for hostile names.',
    );
  });

  test('matches the generated code shown in the example', () {
    final document =
        jsonDecode(
              File('example/generator_metadata.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final readme = File('example/README.md').readAsStringSync();
    final example = RegExp(
      r'```dart file\r?\n(.*?)```',
      dotAll: true,
    ).firstMatch(readme);

    expect(
      example,
      isNotNull,
      reason: 'example/README.md has no ```dart file block.',
    );
    expect(
      _normalize(generateDartCode(parseGeneratorMetadata(document))),
      _normalize(example![1]!),
      reason:
          'The generator output changed for the example. Regenerate it with '
          '`dart run tool/regenerate_goldens.dart` and review the diff.',
    );
  });

  test('split representation clauses carry no trailing comma', () {
    final code = generateDartCode(hostileSchema);

    // The name is long enough that the formatter has to split the clause.
    expect(code, contains('PrivateAchievementItemProgressTblInsert._(\n'));
    // Language versions before 3.13 reject a trailing comma there.
    expect(code, isNot(matches(RegExp(r'_json,\s*\)'))));
  });

  test('range columns parse their literal and render it back', () {
    final code = _normalize(generateDartCode(hostileSchema));
    final compact = code.replaceAll(' ', '');

    expect(
      compact,
      contains(
        "PostgrestColumn<MapRow,PostgresRange<int>>"
        "('pages'",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<MapRow,"
        "PostgresRange<DateTime>>('during'",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestColumn<MapRow,PostgresRange<PostgresDate>>('season'",
      ),
    );
    expect(
      code,
      contains(
        "PostgresRange.parse(_json['season'] as String, PostgresDate.parse)",
      ),
    );
    expect(
      code,
      contains("PostgresRange.parse(_json['pages'] as String, int.parse)"),
    );
    expect(
      compact,
      contains(
        "PostgresRange<num>?getprices=>switch(_json['prices']){null=>null,"
        "finalObjectvalue=>PostgresRange.parse(valueasString,num.parse),};",
      ),
    );
    expect(code, contains("'pages': pages.literal,"));
    expect(
      code,
      contains("'season': (season as PostgresRange<PostgresDate>).literal,"),
    );
    expect(
      code,
      contains("'shift': shift.render(postgresTimestamp.encode),"),
    );
    expect(
      compact,
      contains(
        "'during':(duringasPostgresRange<DateTime>?)?.render("
        "(bound)=>postgresTimestamp.encode(bound.toUtc()),),",
      ),
    );
  });

  test('names objects outside public after their schema and emits the '
      'schema of every table', () {
    final code = generateDartCode(schema);

    expect(code, contains('// Source schemas: inventory, public'));
    expect(
      code,
      startsWith(
        '// Generated by supabase_typegen $version from GeneratorMetadata '
        'version 1.\n// Do not edit by hand.\n',
      ),
    );
    expect(
      code,
      contains('enum InventoryCondition implements PostgresValue {'),
    );
    expect(code, contains('enum Mood implements PostgresValue {'));
    expect(code, contains('extension type const InventoryBooksRow('));
    expect(code, contains('extension type const BooksRow('));
    expect(code, contains('class InventoryStock {'));
    expect(code, contains("/// Typed access to the `inventory.stock` table."));
    expect(code, contains("/// Typed access to the `books` table."));
    final compact = _normalize(code).replaceAll(' ', '');
    expect(
      compact,
      contains(
        "PostgrestTable<InventoryStockRow,InventoryStockInsert,"
        "InventoryStockUpdate>('stock',InventoryStockRow.new,"
        "schema:'inventory'",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestTable<BooksRow,BooksInsert,BooksUpdate>('books',BooksRow.new,"
        "schema:'public'",
      ),
    );
  });

  test('keys into another schema produce no relation member', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');

    // inventory.stock references inventory.books and public.books; only the
    // key within the schema is embeddable through PostgREST.
    expect(
      compact,
      contains(
        "staticconstbooks=PostgrestToOneRelation<InventoryStockRow,"
        "InventoryBooksRow>('books'",
      ),
    );
    expect(compact, isNot(contains('<InventoryStockRow,BooksRow>')));
    expect(compact, isNot(contains('<BooksRow,InventoryStockRow>')));

    final hostile = _normalize(generateDartCode(hostileSchema));
    expect(hostile, contains('class EvilMultilineSchemaNamePostgrestColumn {'));
    expect(
      hostile,
      isNot(contains('EvilMultilineSchemaNamePostgrestColumnRow>(')),
    );
  });

  test('bytea columns read and write through the bytea codec', () {
    final code = _normalize(generateDartCode(hostileSchema));
    final compact = code.replaceAll(' ', '');

    expect(code, contains("import 'dart:typed_data';"));
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<PostgrestTableRow,Uint8List>('uint8_list',"
        "fromJson:_uint8ListFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "Uint8List?getuint8List=>switch(_json['uint8_list']){null=>null,"
        "finalObjectvalue=>postgresBytea.decode(valueasString),};",
      ),
    );
    expect(
      compact,
      contains(
        "'uint8_list':switch(uint8ListasUint8List?){null=>null,"
        "finalvalue=>postgresBytea.encode(value),},",
      ),
    );
    // A column named like the codec cannot shadow it in the conversions.
    expect(
      compact,
      contains(
        "Uint8ListgetpostgresBytea\$=>"
        "postgresBytea.decode(_json['postgres_bytea']asString);",
      ),
    );
    expect(
      compact,
      contains("'postgres_bytea':postgresBytea.encode(postgresBytea\$),"),
    );
    expect(
      compact,
      contains(
        "DateTime?getpostgresTimestamp\$=>switch(_json['postgres_timestamp']){"
        "null=>null,"
        "finalObjectvalue=>postgresTimestamp.decode(valueasString),};",
      ),
    );
    expect(
      compact,
      contains(
        "List<Uint8List>?getblobs=>(_json['blobs']asList<dynamic>?)"
        "?.map((element)=>postgresBytea.decode(elementasString)).toList();",
      ),
    );
    expect(
      compact,
      contains(
        "'blobs':(blobsasList<Object?>?)?.cast<Uint8List>()"
        ".map((element)=>postgresBytea.encode(element)).toList(),",
      ),
    );
  });

  test('a column named like copyWith keeps its name', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains("String?getcopyWith=>_json['copy_with']asString?;"),
    );
    expect(compact, contains("if(copyWithis!_Omitted)'copy_with':copyWith,"));
    expect(compact, contains('PostgrestTableInsertFunction({'));
    expect(compact, contains('PostgrestTableUpdateFunction({'));
  });

  test('column tokens decode through one helper per Dart type', () {
    final compact = _normalize(
      generateDartCode(schema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "PostgrestColumn<BooksRow,DateTime>('created_at',"
        "fromJson:_dateTimeFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<BooksRow,DateTime>('updated_at',"
        "fromJson:_dateTimeFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<BooksRow,Mood>('mood',fromJson:_moodFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<BooksRow,List<int>>('page_counts',"
        "fromJson:_intListFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<BooksRow,double>('rating',"
        "fromJson:_doubleFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<BooksRow,num>('price',fromJson:_numFromJson",
      ),
    );
    // Types the decoded JSON already is need no decoder.
    expect(compact, contains("PostgrestColumn<BooksRow,int>('id');"));
    expect(compact, contains("PostgrestColumn<BooksRow,String>('title');"));
    expect(
      compact,
      contains("PostgrestNullableJsonColumn<BooksRow>('metadata');"),
    );
    expect(
      compact,
      contains(
        'DateTime_dateTimeFromJson(Objectjson)=>'
        'postgresTimestamp.decode(jsonasString);',
      ),
    );
    expect(
      compact,
      contains("Mood_moodFromJson(Objectjson)=>Mood.fromWire(jsonasString);"),
    );
    expect(
      compact,
      contains(
        "List<int>_intListFromJson(Objectjson)=>(jsonasList<dynamic>).cast();",
      ),
    );
    expect(compact.split('_dateTimeFromJson(Objectjson)'), hasLength(2));
  });

  test('array and range decoders are named after their type', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "List<PostgresRange<int>>_postgresRangeOfIntListFromJson(Objectjson)"
        "=>(jsonasList<dynamic>).map((element)=>PostgresRange.parse("
        "elementasString,int.parse)).toList();",
      ),
    );
    expect(
      compact,
      contains(
        "List<double>_doubleListFromJson(Objectjson)=>(jsonasList<dynamic>)"
        ".map((element)=>switch(element){finalnumnumber=>number.toDouble(),"
        "finalother=>double.parse(otherasString),},).toList();",
      ),
    );
    // A `List<String$>` enum array cannot take the `List<String>` helper.
    expect(compact, contains("List<String>_stringListFromJson(Objectjson)"));
    expect(
      compact,
      contains("List<String\$>_stringListFromJson\$(Objectjson)"),
    );
  });

  test('row types carry no relation getters', () {
    final code = _normalize(generateDartCode(schema));

    expect(code, isNot(contains('AuthorsRow? get authors')));
    expect(code, isNot(contains('List<BooksRow> get books')));
    expect(code, contains('static const authors = PostgrestToOneRelation'));
  });

  test('vector columns read and write through the vector codec', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "PostgrestNullableVectorColumn<PostgrestTableRow>('half_embedding'",
      ),
    );
    expect(
      compact,
      contains("PostgrestVectorColumn<PostgrestTableRow>('postgres_vector'"),
    );
    expect(
      compact,
      contains(
        "List<double>?gethalfEmbedding=>switch(_json['half_embedding']){"
        "null=>null,finalObjectvalue=>postgresVector.decode(valueasString),};",
      ),
    );
    expect(
      compact,
      contains(
        "'half_embedding':switch(halfEmbeddingasList<Object?>?){null=>null,"
        "finalvalue=>postgresVector.encode(value.cast()),},",
      ),
    );
    // A column named like the codec cannot shadow it in the conversions.
    expect(
      compact,
      contains(
        "List<double>getpostgresVector\$=>"
        "postgresVector.decode(_json['postgres_vector']asString);",
      ),
    );
    expect(
      compact,
      contains(
        "'postgres_vector':postgresVector.encode(postgresVector\$),",
      ),
    );
    // Array elements stay in their wire representation.
    expect(compact, contains('List<String>?getembeddings=>'));
  });

  test('date, time and interval columns read and write through their value '
      'types', () {
    final code = _normalize(generateDartCode(hostileSchema));
    final compact = code.replaceAll(' ', '');

    expect(
      compact,
      contains(
        "PostgrestColumn<MapRow,PostgresDate>('since',"
        "fromJson:_postgresDateFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestColumn<MapRow,PostgresTime>('opens_at',"
        "fromJson:_postgresTimeFromJson",
      ),
    );
    expect(
      compact,
      contains("PostgrestNullableColumn<MapRow,PostgresTime>('closes_at'"),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<MapRow,PostgresInterval>('ttl',"
        "fromJson:_postgresIntervalFromJson",
      ),
    );
    expect(
      code,
      contains(
        "PostgresDate get since => PostgresDate.parse(_json['since'] "
        "as String);",
      ),
    );
    expect(
      compact,
      contains(
        "PostgresTime?getclosesAt=>switch(_json['closes_at']){null=>null,"
        "finalObjectvalue=>PostgresTime.parse(valueasString),};",
      ),
    );
    expect(
      compact,
      contains(
        "PostgresInterval?getttl=>switch(_json['ttl']){null=>null,"
        "finalObjectvalue=>PostgresInterval.parse(valueasString),};",
      ),
    );
    expect(code, contains("'since': since.literal,"));
    expect(code, contains("'opens_at': opensAt.literal,"));
    expect(
      code,
      contains("'closes_at': (closesAt as PostgresTime?)?.literal,"),
    );
    expect(code, contains("'ttl': (ttl as PostgresInterval?)?.literal,"));
    expect(code, isNot(contains('_dateString')));
  });

  test('the typed_data import is only emitted for bytea columns', () {
    const textOnlySchema = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'notes',
          columns: [
            ColumnDescription(
              name: 'body',
              postgresFormat: 'text',
              typeKind: ColumnTypeKind.text,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
        ),
      ],
      enums: [],
    );

    expect(
      generateDartCode(textOnlySchema),
      isNot(contains('dart:typed_data')),
    );
  });

  test('only json and jsonb columns are JSON columns', () {
    const jsonSchema = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'notes',
          columns: [
            ColumnDescription(
              name: 'body',
              postgresFormat: 'jsonb',
              typeKind: ColumnTypeKind.json,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
            ColumnDescription(
              name: 'shape',
              postgresFormat: 'box',
              typeKind: ColumnTypeKind.unknown,
              isRequired: false,
              hasDefault: false,
              isNullable: true,
            ),
          ],
          computedFields: [
            ComputedFieldDescription(
              name: 'summary',
              postgresFormat: 'jsonb',
              typeKind: ColumnTypeKind.json,
            ),
          ],
        ),
      ],
      enums: [],
    );

    final compact = _normalize(
      generateDartCode(jsonSchema),
    ).replaceAll(' ', '');

    expect(compact, contains("PostgrestJsonColumn<NotesRow>('body');"));
    expect(
      compact,
      contains("PostgrestJsonComputedField<NotesRow>('summary');"),
    );
    expect(
      compact,
      contains("PostgrestNullableColumn<NotesRow,Object>('shape');"),
    );
    expect(compact, contains("Object?getbody=>_json['body']asObject?;"));
    expect(compact, contains('PostgrestJson?getbody=>read(Notes.body);'));
    expect(compact, contains('Object?getshape=>read(Notes.shape);'));
  });

  test('a table named like PostgrestJson does not shadow it', () {
    const reservedNameSchema = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'postgrest_json',
          columns: [
            ColumnDescription(
              name: 'id',
              postgresFormat: 'int8',
              typeKind: ColumnTypeKind.integer,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
        ),
      ],
      enums: [],
    );

    final code = generateDartCode(reservedNameSchema);

    expect(code, contains(r'class PostgrestJson$ {'));
    expect(code, isNot(contains('class PostgrestJson {')));
  });

  test('a partial row extension moves no other generated name', () {
    const idColumn = ColumnDescription(
      name: 'id',
      postgresFormat: 'int8',
      typeKind: ColumnTypeKind.integer,
      isRequired: true,
      hasDefault: false,
      isNullable: false,
    );
    const clashingSchema = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(schema: 'public', name: 'books', columns: [idColumn]),
        TableDescription(
          schema: 'public',
          name: 'books_partial',
          columns: [idColumn],
        ),
      ],
      enums: [],
    );

    final code = generateDartCode(clashingSchema);

    expect(code, contains('extension type const BooksPartialRow('));
    expect(
      code,
      contains(r'extension BooksPartialRow$ on PostgrestPartialRow<BooksRow>'),
    );
    expect(code, contains('// BooksPartialRow\$ for Books.'));
  });

  test('emits a relation member for each side of a foreign key', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstauthors=PostgrestToOneRelation<BooksRow,AuthorsRow>"
        "('authors',columns:[authorId],referencedTable:'authors',"
        "referencedColumns:[Authors.id],);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstbooks=PostgrestToManyRelation<AuthorsRow,BooksRow>('books',"
        "columns:[id],referencedTable:'books',"
        "referencedColumns:[Books.authorId],);",
      ),
    );
  });

  test('the table definition lists its primary key and relations', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconsttable=PostgrestTable<BooksRow,BooksInsert,BooksUpdate>("
        "'books',BooksRow.new,schema:'public',primaryKey:[id],"
        "relations:[authors,loans,reviews],"
        "computedFields:[moodOrDefault,titleUpper],);",
      ),
    );
  });

  test(
    'a primary key over a column the document does not list is rejected',
    () {
      const malformed = DatabaseDescription(
        schemaNames: ['public'],
        tables: [
          TableDescription(
            schema: 'public',
            name: 'todos',
            primaryKey: ['id', 'missing'],
            columns: [
              ColumnDescription(
                name: 'id',
                postgresFormat: 'int8',
                typeKind: ColumnTypeKind.integer,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: [],
      );

      expect(
        () => generateDartCode(malformed),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            allOf(contains('primary key'), contains('"missing"')),
          ),
        ),
      );
    },
  );

  test('a view has an empty primary key and a sanitized key keeps its '
      'column constant', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');
    final hostile = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "('author_stats',AuthorStatsRow.new,schema:'public',primaryKey:[],",
      ),
    );
    expect(hostile, contains('primaryKey:[quoteNameTail,days]'));
  });

  test('relation members are disambiguated by hint and column', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    // Two keys from postgrest_table to map: both carry the constraint hint.
    expect(
      compact,
      contains(
        "staticconstmapByMood=PostgrestToOneRelation<"
        "PostgrestTableRow,MapRow>"
        "('map!postgrest_table_mood_fkey'",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstpostgrestTableViaDays=PostgrestToOneRelation<"
        "MapRow,PostgrestTableRow>"
        "('postgrest_table!postgrest_table_days_fkey'",
      ),
    );
  });

  test('a hinted relation is aliased to its member name', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    // Both embeds would come back under `map` otherwise.
    expect(
      compact,
      contains(
        "referencedColumns:[Map\$.list],alias:'map_by_mood',);",
      ),
    );
    expect(
      compact,
      contains(
        "referencedColumns:[PostgrestTable\$.mood],"
        "alias:'postgrest_table_via_mood',);",
      ),
    );
  });

  test('keys in opposite directions both carry the hint', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstteamByTeam=PostgrestToOneRelation<ProfileRow,TeamRow>"
        "('team!profile_team_fkey',",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstteamViaOwnerId=PostgrestToManyRelation<ProfileRow,"
        "TeamRow>('team!team_owner_id_fkey',",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstprofileByOwnerId=PostgrestToOneRelation<TeamRow,"
        "ProfileRow>('profile!team_owner_id_fkey',",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstprofileViaTeam=PostgrestToManyRelation<TeamRow,"
        "ProfileRow>('profile!profile_team_fkey',",
      ),
    );
  });

  test('a junction table makes a single key ambiguous', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstteamByTeam=PostgrestToOneRelation<BadgeRow,TeamRow>"
        "('team!badge_team_fkey',",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstbadgeViaTeam=PostgrestToManyRelation<TeamRow,BadgeRow>"
        "('badge!badge_team_fkey',",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstteam=PostgrestToOneRelation<TeamBadgeRow,TeamRow>"
        "('team',",
      ),
    );
  });

  test('a junction table needs its primary key to cover both keys', () {
    final withoutJunction = DatabaseDescription(
      schemaNames: hostileSchema.schemaNames,
      tables: [
        for (final table in hostileSchema.tables)
          if (table.name == 'team_badge')
            TableDescription(
              schema: table.schema,
              name: table.name,
              primaryKey: const ['team_id'],
              columns: table.columns,
            )
          else
            table,
      ],
      enums: hostileSchema.enums,
      relationships: hostileSchema.relationships,
    );
    final compact = _normalize(
      generateDartCode(withoutJunction),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstteamByTeam=PostgrestToOneRelation<BadgeRow,TeamRow>"
        "('team',",
      ),
    );
  });

  test('an embed whose key is a column name is aliased', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstprofileByProfile=PostgrestToOneRelation<BadgeRow,"
        "ProfileRow>('profile',columns:[profile],referencedTable:'profile',"
        "referencedColumns:[Profile.id],alias:'profile_by_profile',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstbadge=PostgrestToManyRelation<ProfileRow,BadgeRow>"
        "('badge',columns:[id],referencedTable:'badge',"
        "referencedColumns:[Badge.profile],);",
      ),
    );
  });

  test('aliases of relations that share a member name stay distinct', () {
    // Two constraints over the same columns claim `mapByMood` and
    // `mapByMood$`, which snake case alone would both turn into `map_by_mood`.
    final duplicated = DatabaseDescription(
      schemaNames: hostileSchema.schemaNames,
      tables: hostileSchema.tables,
      enums: hostileSchema.enums,
      relationships: [
        ...hostileSchema.relationships,
        const RelationshipDescription(
          foreignKeyName: 'postgrest_table_mood_fkey2',
          sourceSchema: 'public',
          sourceTable: 'postgrest_table',
          sourceColumns: ['mood'],
          targetSchema: 'public',
          targetTable: 'map',
          targetColumns: ['list'],
        ),
      ],
    );
    final compact = _normalize(
      generateDartCode(duplicated),
    ).replaceAll(' ', '');

    expect(compact, contains("alias:'map_by_mood',"));
    expect(
      compact,
      contains(
        "staticconstmapByMood\$=PostgrestToOneRelation<"
        "PostgrestTableRow,MapRow>('map!postgrest_table_mood_fkey2',"
        "columns:[mood],referencedTable:'map',"
        "referencedColumns:[Map\$.list],alias:'map_by_mood_2',);",
      ),
    );
  });

  test('a self-referential key produces no relation member', () {
    // PostgREST needs a computed relationship to embed a table into itself,
    // which the fixture declares as `parent` and `children`.
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(compact, isNot(contains('<MapRow,MapRow>(')));
    expect(compact, isNot(contains('mapByList')));
    expect(compact, isNot(contains('map_list_fkey')));
  });

  test('respects a custom import', () {
    final code = generateDartCode(
      schema,
      importUri: 'package:supabase_flutter/supabase_flutter.dart',
    );

    expect(
      code,
      contains("import 'package:supabase_flutter/supabase_flutter.dart';"),
    );
  });

  test('marks not null columns without default as required on insert', () {
    final code = generateDartCode(schema);

    expect(code, contains('required String title'));
    expect(code, contains('    int id,'));
  });

  test('not null columns with a default read non-nullable', () {
    final code = generateDartCode(schema);

    expect(code, contains("bool get inPrint => _json['in_print'] as bool;"));
    expect(
      code,
      contains(
        "DateTime get createdAt =>\n"
        "      postgresTimestamp.decode(_json['created_at'] as String);",
      ),
    );
  });

  test('always generated columns are excluded from insert and update', () {
    final code = generateDartCode(schema);

    expect(code, contains('AuthorsInsert({required String name})'));
    expect(code, contains('AuthorsUpdate({String name})'));
    expect(code, contains("PostgrestColumn<AuthorsRow, int>('id')"));
  });

  test('read-only views and materialized views generate no insert or '
      'update surface', () {
    final code = generateDartCode(schema);

    expect(code, contains('extension type const AuthorStatsRow'));
    expect(code, isNot(contains('AuthorStatsInsert')));
    expect(code, isNot(contains('AuthorStatsUpdate')));

    expect(code, contains('extension type const BookSummariesRow'));
    expect(code, isNot(contains('BookSummariesInsert')));
    expect(code, isNot(contains('BookSummariesUpdate')));
  });

  test('a view with an INSTEAD OF INSERT trigger generates only an insert '
      'surface', () {
    final code = generateDartCode(schema);

    expect(code, contains('extension type const BookSubmissionsRow'));
    expect(code, contains('BookSubmissionsInsert({String authorName'));
    expect(code, isNot(contains('BookSubmissionsUpdate')));
  });

  test('non-updatable view columns read but are excluded from insert and '
      'update', () {
    final code = generateDartCode(schema);

    expect(code, contains('num? get discountedPrice'));
    expect(
      _normalize(code),
      contains(
        "PostgrestNullableColumn<BookPricesRow, num>( 'discounted_price', "
        "fromJson: _numFromJson, )",
      ),
    );
    expect(
      code,
      contains('BookPricesInsert({int id, num? price, String title})'),
    );
    expect(
      code,
      contains('BookPricesUpdate({int id, num? price, String title})'),
    );
  });

  test('insert-only and update-only relations generate a single value '
      'type', () {
    ColumnDescription titleColumn() => const ColumnDescription(
      name: 'title',
      postgresFormat: 'text',
      typeKind: ColumnTypeKind.text,
      isRequired: false,
      hasDefault: false,
      isNullable: true,
    );
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: [
          TableDescription(
            schema: 'public',
            name: 'book_submissions',
            columns: [titleColumn()],
            isInsertable: true,
            isUpdatable: false,
          ),
          TableDescription(
            schema: 'public',
            name: 'book_corrections',
            columns: [titleColumn()],
            isInsertable: false,
            isUpdatable: true,
          ),
        ],
        enums: [],
      ),
    );

    expect(code, contains('BookSubmissionsInsert({String? title})'));
    expect(code, isNot(contains('BookSubmissionsUpdate')));

    expect(code, contains('BookCorrectionsUpdate({String? title})'));
    expect(code, isNot(contains('BookCorrectionsInsert')));
  });

  test('enum names keep periods in the schema and type name apart', () {
    const nested = EnumDescription(
      schema: 'tenant.v1',
      name: 'status',
      values: ['a'],
    );
    const dotted = EnumDescription(
      schema: 'tenant',
      name: 'v1.status',
      values: ['b'],
    );
    ColumnDescription enumColumn(String name, EnumDescription enumType) =>
        ColumnDescription(
          name: name,
          postgresFormat: enumType.qualifiedName,
          typeKind: ColumnTypeKind.enumType,
          isRequired: true,
          hasDefault: false,
          isNullable: false,
          enumType: enumType,
        );
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public', 'tenant.v1'],
        tables: [
          TableDescription(
            schema: 'public',
            name: 'reviews',
            columns: [enumColumn('mood', nested), enumColumn('status', dotted)],
          ),
        ],
        enums: const [nested, dotted],
      ),
    );

    expect(code, contains('/// Postgres enum `tenant.v1.status`.'));
    expect(code, contains('enum TenantV1Status implements PostgresValue {'));
    expect(code, contains('enum TenantV1Status\$ implements PostgresValue {'));
    // Each column resolves to the Dart enum of its own Postgres enum even
    // though both share the qualified string.
    expect(code, contains('TenantV1Status get mood'));
    expect(code, contains('TenantV1Status\$ get status'));
  });

  test('an enum column without its enum type is rejected', () {
    const database = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'reviews',
          columns: [
            ColumnDescription(
              name: 'mood',
              postgresFormat: 'public.mood',
              typeKind: ColumnTypeKind.enumType,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
        ),
      ],
      enums: [],
    );

    expect(() => generateDartCode(database), throwsArgumentError);
  });

  test('the header records the metadata version of the document', () {
    final code = generateDartCode(
      const DatabaseDescription(
        metadataVersion: 2,
        schemaNames: ['public'],
        tables: [],
        enums: [],
      ),
    );

    expect(code, contains('from GeneratorMetadata version 2.'));
  });

  test('encodes hostile schema names and import URIs in the header', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['evil\nimport "dart:io";', 'public'],
        tables: const [],
        enums: const [],
      ),
      importUri: "package:postgrest/postgrest.dart'; import 'dart:io",
    );

    expect(code, isNot(contains('evil\nimport')));
    expect(code, contains('// Source schemas: evil import "dart:io";, public'));
    expect(
      code,
      contains(
        "import 'package:postgrest/postgrest.dart\\'; "
        "import \\'dart:io';",
      ),
    );
  });

  test('schema names shadowing core or imported types are suffixed', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'postgrest_table',
            columns: [
              ColumnDescription(
                name: 'name',
                postgresFormat: 'text',
                typeKind: ColumnTypeKind.text,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [
          EnumDescription(schema: 'public', name: 'string', values: ['a']),
        ],
      ),
    );

    expect(code, contains('enum String\$ '));
    expect(code, contains('final String? _wireName;'));
    expect(code, isNot(contains('extension type const PostgrestTable._')));
  });

  test('a member named like a generated type is suffixed', () {
    const method = EnumDescription(
      schema: 'public',
      name: '2fa_method',
      values: ['totp'],
    );
    final code = generateDartCode(
      const DatabaseDescription(
        schemaNames: ['public'],
        tables: [
          TableDescription(
            schema: 'public',
            name: 'logins',
            columns: [
              ColumnDescription(
                name: '2fa_method',
                postgresFormat: '2fa_method',
                typeKind: ColumnTypeKind.enumType,
                enumType: method,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: [method],
      ),
    );

    expect(code, contains(r'enum $2faMethod implements PostgresValue {'));
    expect(code, contains(r'$2faMethod get $2faMethod$ =>'));
    expect(
      code,
      contains(r'const $2faMethod$ = PostgrestColumn<LoginsRow, $2faMethod>('),
    );
  });

  test('an enum named like the error the parser throws is suffixed', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [],
        enums: const [
          EnumDescription(
            schema: 'public',
            name: 'argument_error',
            values: ['a'],
          ),
        ],
      ),
    );

    expect(code, contains('enum ArgumentError\$ '));
    expect(code, contains('throw ArgumentError.value('));
  });

  test('a table and an enum named function are suffixed', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'function',
            columns: [
              ColumnDescription(
                name: 'id',
                postgresFormat: 'int8',
                typeKind: ColumnTypeKind.integer,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [
          EnumDescription(schema: 'public', name: 'FUNCTION', values: ['a']),
        ],
      ),
    );

    expect(code, contains('enum Function\$ '));
    expect(code, contains('class Function\$\$ '));
    expect(code, isNot(contains('class Function ')));
    expect(code, isNot(contains('enum Function ')));
  });

  test('members named like a core type are suffixed', () {
    final code = generateDartCode(hostileSchema);

    expect(code, contains("int get num\$ => _json['num'] as int;"));
    expect(code, contains("num get int\$ => switch (_json['int'])"));
    expect(code, contains('static const num\$ = PostgrestColumn<'));
    expect(code, contains('static const int\$ = PostgrestColumn<'));
    expect(code, contains('static const bool\$ = PostgrestComputedField<'));
    expect(code, contains('static const double\$ ='));
  });

  test('an enum named without ASCII letters is spelled by its code points', () {
    final code = generateDartCode(hostileSchema);

    expect(
      code,
      contains('enum U441U442U430U442U443U441 implements PostgresValue {'),
    );
    expect(code, contains("  u43dU43eU432U44bU439('новый'),"));
    expect(code, contains('fromJson: _u441U442U430U442U443U441FromJson,'));
  });

  test('floating array elements convert through num', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'metrics',
            columns: [
              ColumnDescription(
                name: 'samples',
                postgresFormat: '_float8',
                typeKind: ColumnTypeKind.array,
                elementTypeKind: ColumnTypeKind.floating,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [],
      ),
    );

    expect(code, contains('List<double> get samples'));
    expect(code, contains('final num number => number.toDouble()'));
  });

  test('database comments cannot escape generated doc comments', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'books',
            comment: 'first\rimport "dart:io";\u2028second',
            columns: [
              ColumnDescription(
                name: 'id',
                postgresFormat: 'int8',
                typeKind: ColumnTypeKind.integer,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [],
      ),
    );

    expect(code, contains('/// first'));
    expect(code, contains('/// import "dart:io";'));
    expect(code, contains('/// second'));
  });

  test('string literals escape unicode line separators', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'books',
            columns: [
              ColumnDescription(
                name: 'line\u2028break',
                postgresFormat: 'text',
                typeKind: ColumnTypeKind.text,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [],
      ),
    );

    expect(code, contains(r"'line\u{2028}break'"));
    expect(code, isNot(contains('line\u2028break')));
  });

  test('array elements convert like a column of their kind', () {
    final code = _normalize(generateDartCode(hostileSchema));
    final compact = code.replaceAll(' ', '');

    expect(
      compact,
      contains(
        "List<PostgresDate>?getdays=>(_json['days']asList<dynamic>?)"
        "?.map((element)=>PostgresDate.parse(elementasString)).toList();",
      ),
    );
    expect(
      compact,
      contains(
        "'days':(daysasList<Object?>?)?.cast<PostgresDate>()"
        ".map((element)=>element.literal).toList(),",
      ),
    );
    expect(
      compact,
      contains(
        "List<String\$>?getmoods=>(_json['moods']asList<dynamic>?)"
        "?.map((element)=>String\$.fromWire(elementasString)).toList();",
      ),
    );
    expect(
      compact,
      contains(
        "'moods':(moodsasList<Object?>?)?.cast<String\$>()"
        ".map((element)=>element.wireName).toList(),",
      ),
    );
    expect(
      compact,
      contains(
        "List<PostgresRange<int>>?getspans=>(_json['spans']asList<dynamic>?)"
        "?.map((element)=>PostgresRange.parse(elementasString,int.parse))"
        ".toList();",
      ),
    );
    expect(
      compact,
      contains(
        "'spans':(spansasList<Object?>?)?.cast<PostgresRange<int>>()"
        ".map((element)=>element.literal).toList(),",
      ),
    );
    expect(
      compact,
      contains(
        "List<DateTime>?getstamps=>(_json['stamps']asList<dynamic>?)"
        "?.map((element)=>postgresTimestamp.decode(elementasString)).toList();",
      ),
    );
    expect(
      compact,
      contains(
        "'stamps':(stampsasList<Object?>?)?.cast<DateTime>().map("
        "(element)=>postgresTimestamp.encode(element.toUtc())).toList(),",
      ),
    );
    expect(
      compact,
      contains(
        "'shifts':(shiftsasList<Object?>?)"
        "?.cast<PostgresRange<DateTime>>().map("
        "(element)=>element.render(postgresTimestamp.encode)).toList(),",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<PostgrestTableRow,List<PostgresDate>>"
        "('days',fromJson:_postgresDateListFromJson",
      ),
    );
    expect(
      compact,
      contains(
        "PostgrestNullableColumn<PostgrestTableRow,List<PostgresRange<int>>>"
        "('spans'",
      ),
    );
    // Elements without a conversion keep the lazy cast.
    expect(
      compact,
      contains(
        "List<String>?getembeddings=>(_json['embeddings']asList<dynamic>?)"
        "?.cast();",
      ),
    );
  });

  test('a required converted array renders its elements without a null '
      'check', () {
    final code = _normalize(
      generateDartCode(
        DatabaseDescription(
          schemaNames: const ['public'],
          tables: const [
            TableDescription(
              schema: 'public',
              name: 'events',
              columns: [
                ColumnDescription(
                  name: 'days',
                  postgresFormat: '_date',
                  typeKind: ColumnTypeKind.array,
                  elementTypeKind: ColumnTypeKind.date,
                  isRequired: true,
                  hasDefault: false,
                  isNullable: false,
                ),
              ],
            ),
          ],
          enums: const [],
        ),
      ),
    );

    final compact = code.replaceAll(' ', '');

    expect(
      compact,
      contains(
        "List<PostgresDate>getdays=>(_json['days']asList<dynamic>)"
        ".map((element)=>PostgresDate.parse(elementasString)).toList();",
      ),
    );
    expect(compact, contains('requiredList<PostgresDate>days'));
    expect(
      compact,
      contains("'days':days.map((element)=>element.literal).toList()"),
    );
  });

  test('pgvector array elements stay wire strings', () {
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: const [
          TableDescription(
            schema: 'public',
            name: 'events',
            columns: [
              ColumnDescription(
                name: 'embeddings',
                postgresFormat: '_vector',
                typeKind: ColumnTypeKind.array,
                elementTypeKind: ColumnTypeKind.vector,
                isRequired: true,
                hasDefault: false,
                isNullable: false,
              ),
            ],
          ),
        ],
        enums: const [],
      ),
    );

    expect(code, contains('List<String> get embeddings'));
    expect(code, contains("'embeddings': embeddings"));
  });

  test('tables whose columns are all read-only get parameterless '
      'insert and update constructors', () {
    final table = TableDescription(
      schema: 'public',
      name: 'counters',
      comment: null,
      columns: [
        ColumnDescription(
          name: 'id',
          postgresFormat: 'int8',
          typeKind: ColumnTypeKind.integer,
          isRequired: false,
          hasDefault: true,
          isNullable: false,
          isReadOnly: true,
        ),
      ],
    );
    final code = generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: [table],
        enums: const [],
      ),
    );

    expect(code, contains('CountersInsert() : this._({});'));
    expect(code, contains('CountersUpdate() : this._({});'));
    expect(code, contains('CountersInsert copyWith() => this;'));
    expect(code, contains('CountersUpdate copyWith() => this;'));
    expect(code, contains("int get id => _json['id'] as int;"));
  });
  test('computed fields are constants next to the columns, with no row '
      'getter but a partial row one', () {
    final code = _normalize(generateDartCode(schema));
    final compact = code.replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconsttitleUpper=PostgrestComputedField<BooksRow,String>("
        "'title_upper',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstmoodOrDefault=PostgrestComputedField<BooksRow,Mood>("
        "'mood_or_default',fromJson:_moodFromJson,);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstdiscount=PostgrestComputedField<BookPricesRow,num>("
        "'discount',fromJson:_numFromJson,);",
      ),
    );
    expect(compact, contains('computedFields:[discount],'));
    String row(String rowType) {
      final start = code.indexOf('extension type const $rowType(');
      return code.substring(start, code.indexOf('toJson() => _json;', start));
    }

    expect(row('BooksRow'), isNot(contains('get titleUpper')));
    expect(row('BooksRow'), isNot(contains('get moodOrDefault')));
    expect(row('BookPricesRow'), isNot(contains('get discount =>')));
    expect(code, contains('String? get titleUpper => read(Books.titleUpper);'));
    expect(
      code,
      contains('Mood? get moodOrDefault => read(Books.moodOrDefault);'),
    );
    expect(code, contains('num? get discount => read(BookPrices.discount);'));
    expect(code, isNot(contains('titleUpper,')));
    expect(code, isNot(contains('String? titleUpper')));
  });

  test('a function named like a column gets no computed field', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');

    expect(
      compact,
      isNot(contains("PostgrestComputedField<BooksRow,String>('title'")),
    );
    expect(
      compact,
      contains("staticconsttitle=PostgrestColumn<BooksRow,String>('title');"),
    );
  });

  test('computed relationships embed through the function name', () {
    final compact = _normalize(generateDartCode(schema)).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "///The`books`rowcomputedby`latest_book`."
        "staticconstlatestBook=PostgrestToOneRelation<AuthorsRow,BooksRow>"
        ".computed('latest_book',referencedTable:'books',);",
      ),
    );
    expect(
      compact,
      contains(
        "///The`books`rowscomputedby`recent_books`."
        "staticconstrecentBooks=PostgrestToManyRelation<AuthorsRow,BooksRow>"
        ".computed('recent_books',referencedTable:'books',);",
      ),
    );
    expect(
      compact,
      contains('relations:[authorStats,books,latestBook,recentBooks],'),
    );
  });

  test('computed field members are kept apart from reserved words, the '
      'table definition and the column constants', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstclass\$=PostgrestComputedField<PostgrestTableRow,String>("
        "'class',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconsttable\$=PostgrestComputedField<PostgrestTableRow,bool>("
        "'table',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstquoteNameTail\$=PostgrestComputedField<PostgrestTableRow,"
        "int>('quote_name_tail',);",
      ),
    );
    expect(
      compact,
      contains(
        'computedFields:[class\$,table\$,quoteNameTail\$,moodsByWeight,'
        'thumbnail,],',
      ),
    );
  });

  test('computed fields decode through the helpers the columns share', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstmoodsByWeight=PostgrestComputedField<PostgrestTableRow,"
        "List<String\$>>('moods_by_weight',fromJson:_stringListFromJson\$,);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstthumbnail=PostgrestComputedField<PostgrestTableRow,"
        "Uint8List>('thumbnail',fromJson:_uint8ListFromJson,);",
      ),
    );
    expect(
      'List<String\$>_stringListFromJson\$(Objectjson)'.allMatches(compact),
      hasLength(1),
    );
    expect(
      'Uint8List_uint8ListFromJson(Objectjson)'.allMatches(compact),
      hasLength(1),
    );
  });

  test('computed relationships reach the table itself and tables of other '
      'schemas', () {
    final compact = _normalize(
      generateDartCode(hostileSchema),
    ).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstparent=PostgrestToOneRelation<MapRow,MapRow>.computed("
        "'parent',referencedTable:'map',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstchildren=PostgrestToManyRelation<MapRow,MapRow>.computed("
        "'children',referencedTable:'map',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstpostgrestColumn=PostgrestToManyRelation<PostgrestTableRow,"
        "EvilMultilineSchemaNamePostgrestColumnRow>.computed("
        "'postgrest_column',referencedTable:'postgrest_column');",
      ),
    );
    expect(
      compact,
      contains('relations:[mapByMood,mapByDays,map,postgrestColumn],'),
    );
  });

  test('a computed relationship into a table without columns gets no '
      'member', () {
    const database = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'todos',
          columns: [
            ColumnDescription(
              name: 'id',
              postgresFormat: 'int8',
              typeKind: ColumnTypeKind.integer,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
          computedRelationships: [
            ComputedRelationshipDescription(
              name: 'audit',
              targetSchema: 'public',
              targetTable: 'empty',
              isToMany: true,
            ),
          ],
        ),
        TableDescription(schema: 'public', name: 'empty', columns: []),
      ],
      enums: [],
    );

    final code = _normalize(generateDartCode(database));

    expect(code, isNot(contains('relations:')));
    expect(code, isNot(contains('audit')));
  });

  test('a computed relationship named like a foreign key embed replaces '
      'it', () {
    const id = ColumnDescription(
      name: 'id',
      postgresFormat: 'int8',
      typeKind: ColumnTypeKind.integer,
      isRequired: true,
      hasDefault: false,
      isNullable: false,
    );
    const database = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'authors',
          columns: [id],
          // PostgREST resolves `authors(*)` on books to this function, so the
          // detected foreign key embed is unreachable by its plain name.
          computedRelationships: [
            ComputedRelationshipDescription(
              name: 'books',
              targetSchema: 'public',
              targetTable: 'books',
              isToMany: true,
            ),
          ],
        ),
        TableDescription(
          schema: 'public',
          name: 'books',
          columns: [
            id,
            ColumnDescription(
              name: 'author_id',
              postgresFormat: 'int8',
              typeKind: ColumnTypeKind.integer,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
          computedRelationships: [
            ComputedRelationshipDescription(
              name: 'authors',
              targetSchema: 'public',
              targetTable: 'authors',
              isToMany: false,
            ),
          ],
        ),
      ],
      relationships: [
        RelationshipDescription(
          foreignKeyName: 'books_author_id_fkey',
          sourceSchema: 'public',
          sourceTable: 'books',
          sourceColumns: ['author_id'],
          targetSchema: 'public',
          targetTable: 'authors',
          targetColumns: ['id'],
        ),
      ],
      enums: [],
    );

    final compact = _normalize(generateDartCode(database)).replaceAll(' ', '');

    expect(
      compact,
      contains(
        "staticconstauthors=PostgrestToOneRelation<BooksRow,AuthorsRow>"
        ".computed('authors',referencedTable:'authors',);",
      ),
    );
    expect(
      compact,
      contains(
        "staticconstbooks=PostgrestToManyRelation<AuthorsRow,BooksRow>"
        ".computed('books',referencedTable:'books',);",
      ),
    );
    expect(compact, isNot(contains("('authors',columns:")));
    expect(compact, isNot(contains("('books',columns:")));
    expect(compact, contains('relations:[authors],'));
    expect(compact, contains('relations:[books],'));
  });

  test('a bytea computed field alone brings the typed_data import', () {
    const database = DatabaseDescription(
      schemaNames: ['public'],
      tables: [
        TableDescription(
          schema: 'public',
          name: 'todos',
          columns: [
            ColumnDescription(
              name: 'id',
              postgresFormat: 'int8',
              typeKind: ColumnTypeKind.integer,
              isRequired: true,
              hasDefault: false,
              isNullable: false,
            ),
          ],
          computedFields: [
            ComputedFieldDescription(
              name: 'thumbnail',
              postgresFormat: 'bytea',
              typeKind: ColumnTypeKind.binary,
            ),
          ],
        ),
      ],
      enums: [],
    );

    final code = generateDartCode(database);

    expect(code, contains("import 'dart:typed_data';"));
    expect(code, contains('PostgrestComputedField<TodosRow, Uint8List>'));
  });

  group('names', () {
    ColumnDescription textColumn(String name) => ColumnDescription(
      name: name,
      postgresFormat: 'text',
      typeKind: ColumnTypeKind.text,
      isRequired: false,
      hasDefault: false,
      isNullable: true,
    );

    TableDescription table(String name, [List<String> columns = const []]) =>
        TableDescription(
          schema: 'public',
          name: name,
          columns: [
            textColumn('id'),
            for (final column in columns) textColumn(column),
          ],
        );

    String generate({
      List<TableDescription> tables = const [],
      List<EnumDescription> enums = const [],
    }) => generateDartCode(
      DatabaseDescription(
        schemaNames: const ['public'],
        tables: tables,
        enums: enums,
      ),
    );

    test('names the Supabase or Flutter libraries export keep their name', () {
      final code = generate(
        tables: [table('user'), table('image'), table('state')],
        enums: const [
          EnumDescription(schema: 'public', name: 'session', values: ['a']),
        ],
      );

      expect(code, contains('class User {'));
      expect(code, contains('extension type const UserRow('));
      expect(code, contains('class Image {'));
      expect(code, contains('class State {'));
      expect(code, contains('enum Session implements PostgresValue {'));
    });

    test('columns converting to one identifier keep their names whatever '
        'their order', () {
      for (final columns in [
        ['Name', 'name'],
        ['name', 'Name'],
      ]) {
        final code = generate(tables: [table('books', columns)]);

        expect(code, contains("String? get name => _json['name']"));
        expect(code, contains(r"String? get name$Name => _json['Name']"));
      }
    });

    test('adding a colliding column does not move an existing getter', () {
      final code = generate(
        tables: [
          table('books', ['CreatedAt', 'created_at']),
        ],
      );

      expect(code, contains("get createdAt => _json['created_at']"));
      expect(code, contains(r"get createdAt$CreatedAt => _json['CreatedAt']"));
    });

    test('a label named unknown keeps its name', () {
      final code = generate(
        enums: const [
          EnumDescription(
            schema: 'public',
            name: 'mood',
            values: ['unknown', 'known'],
          ),
        ],
      );

      expect(code, contains("  unknown('unknown'),"));
      expect(code, contains(r'  unknown$(null);'));
      expect(code, contains(r'orElse: () => unknown$,'));
    });
  });

  group('functions', () {
    const integer = ValueTypeDescription(
      postgresFormat: 'int4',
      typeKind: ColumnTypeKind.integer,
    );

    FunctionArgumentDescription argument(String name) =>
        FunctionArgumentDescription(
          name: name,
          type: integer,
          hasDefault: false,
        );

    DatabaseDescription withFunctions(List<FunctionDescription> functions) =>
        DatabaseDescription(
          schemaNames: const ['public'],
          tables: const [],
          enums: const [],
          functions: functions,
        );

    test('no extension is generated without functions', () {
      expect(generateDartCode(schema), contains('extension DatabaseFunctions'));
      expect(
        generateDartCode(withFunctions(const [])),
        isNot(contains('extension DatabaseFunctions')),
      );
    });

    test('the header names the extension holding the function calls', () {
      expect(
        generateDartCode(withFunctions(const [])),
        isNot(contains('database function calls')),
      );

      final renamed = generateDartCode(
        DatabaseDescription(
          schemaNames: const ['public'],
          tables: const [],
          enums: const [
            EnumDescription(
              schema: 'public',
              name: 'database_functions',
              values: ['a'],
            ),
          ],
          functions: [
            FunctionDescription(
              schema: 'public',
              name: 'ping',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [argument('id')],
                  result: const FunctionNoResult(),
                ),
              ],
            ),
          ],
        ),
      );
      expect(
        renamed,
        contains(
          '// A `show` import of this file has to name the extension holding '
          'the typed\n// database function calls: DatabaseFunctions\$.\n',
        ),
      );
      expect(
        renamed,
        contains(r'extension DatabaseFunctions$ on PostgrestRpc'),
      );
    });

    test('a stable function takes get unless an argument only fits in a '
        'request body', () {
      FunctionDescription stable(
        String name,
        ValueTypeDescription type,
      ) => FunctionDescription(
        schema: 'public',
        name: name,
        overloads: [
          FunctionOverloadDescription(
            arguments: [
              argument('id'),
              FunctionArgumentDescription(
                name: 'extra',
                type: type,
                hasDefault: true,
              ),
            ],
            result: const FunctionNoResult(),
            isVolatile: false,
          ),
        ],
      );

      final code = _normalize(
        generateDartCode(
          withFunctions([
            stable('with_integers', integer),
            stable(
              'with_json',
              const ValueTypeDescription(
                postgresFormat: 'jsonb',
                typeKind: ColumnTypeKind.json,
              ),
            ),
            stable(
              'with_json_array',
              const ValueTypeDescription(
                postgresFormat: '_jsonb',
                typeKind: ColumnTypeKind.array,
                elementTypeKind: ColumnTypeKind.json,
              ),
            ),
            stable(
              'with_integer_vector',
              const ValueTypeDescription(
                postgresFormat: 'int2vector',
                typeKind: ColumnTypeKind.integerVector,
              ),
            ),
            stable(
              'with_integer_vector_array',
              const ValueTypeDescription(
                postgresFormat: '_int2vector',
                typeKind: ColumnTypeKind.array,
                elementTypeKind: ColumnTypeKind.integerVector,
              ),
            ),
            FunctionDescription(
              schema: 'public',
              name: 'volatile',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [argument('id')],
                  result: const FunctionNoResult(),
                ),
              ],
            ),
          ]),
        ),
      );

      final limited = _normalize(
        generateDartCode(
          withFunctions([
            FunctionDescription(
              schema: 'public',
              name: 'with_limit',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [argument('limit')],
                  result: const FunctionNoResult(),
                  isVolatile: false,
                ),
              ],
            ),
          ]),
        ),
      );
      expect(limited, isNot(contains('get:')));

      String call(String name) => RegExp(
        "\\(\\{[^}]*\\}\\) => value\\( '$name'.*?\\);",
      ).firstMatch(code)![0]!;
      expect(
        call('with_integers'),
        allOf(contains('bool get = false'), contains('get: get')),
      );
      expect(call('with_json'), isNot(contains('get')));
      expect(call('with_json_array'), isNot(contains('get')));
      expect(call('with_integer_vector'), contains('get: get'));
      expect(call('with_integer_vector'), contains(".join(' ')"));
      expect(call('with_integer_vector_array'), isNot(contains('get')));
      expect(call('volatile'), isNot(contains('get')));
    });

    test('an argument named get of a stable function is renamed', () {
      final code = _normalize(
        generateDartCode(
          withFunctions([
            FunctionDescription(
              schema: 'public',
              name: 'fetch',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [argument('get')],
                  result: const FunctionNoResult(),
                  isVolatile: false,
                ),
              ],
            ),
          ]),
        ),
      );

      expect(
        code,
        contains(
          r"fetch({required int get$, bool get = false}) => value( 'fetch', "
          r"arguments: {'get': get$},",
        ),
      );
      expect(code, contains('get: get, );'));
    });

    test('the overload with the fewest arguments keeps the plain name', () {
      final code = _normalize(
        generateDartCode(
          withFunctions([
            FunctionDescription(
              schema: 'public',
              name: 'find_books',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [argument('author_id'), argument('limit')],
                  result: const FunctionNoResult(),
                ),
                FunctionOverloadDescription(
                  arguments: [argument('title')],
                  result: const FunctionNoResult(),
                ),
              ],
            ),
          ]),
        ),
      );

      expect(
        code,
        contains(
          'findBooksWithAuthorIdAndLimit({ required int authorId, '
          'required int limit, })',
        ),
      );
      expect(code, contains('findBooks({required int title})'));
    });

    test('an overload that cannot be called is noted, a computed field '
        'reached through its table is not', () {
      final code = generateDartCode(
        withFunctions([
          FunctionDescription(
            schema: 'public',
            name: 'label',
            overloads: [
              FunctionOverloadDescription(
                arguments: [argument('amount')],
                result: const FunctionNoResult(),
                error: 'Could not choose the best candidate function',
              ),
            ],
          ),
          FunctionDescription(
            schema: 'public',
            name: 'title_upper',
            overloads: [
              FunctionOverloadDescription(
                arguments: [argument('')],
                result: const FunctionNoResult(),
                error: 'no matches were found in the schema cache',
                isComputedField: true,
              ),
            ],
          ),
        ]),
      );

      expect(
        code,
        contains(
          '/// `label(amount int4)` has no method: Could not choose the best '
          'candidate\n/// function\nextension DatabaseFunctions',
        ),
      );
      expect(code, isNot(contains('title_upper')));
      expect(code, isNot(contains('label()')));
      expect(code, isNot(contains('database function calls')));
    });

    test('a bytea argument alone brings the typed_data import', () {
      final code = generateDartCode(
        withFunctions([
          const FunctionDescription(
            schema: 'public',
            name: 'store',
            overloads: [
              FunctionOverloadDescription(
                arguments: [
                  FunctionArgumentDescription(
                    name: 'data',
                    type: ValueTypeDescription(
                      postgresFormat: 'bytea',
                      typeKind: ColumnTypeKind.binary,
                    ),
                    hasDefault: false,
                  ),
                ],
                result: FunctionNoResult(),
              ),
            ],
          ),
        ]),
      );

      expect(code, contains("import 'dart:typed_data';"));
      expect(code, contains("'data': postgresBytea.encode(data)"));
    });

    test('method names keep clear of the types and codecs the bodies use', () {
      final code = generateDartCode(
        withFunctions([
          const FunctionDescription(
            schema: 'public',
            name: 'int',
            overloads: [
              FunctionOverloadDescription(
                arguments: [],
                result: FunctionValueResult(integer, isSetReturning: false),
              ),
            ],
          ),
          const FunctionDescription(
            schema: 'public',
            name: 'postgres_bytea',
            overloads: [
              FunctionOverloadDescription(
                arguments: [],
                result: FunctionNoResult(),
              ),
            ],
          ),
        ]),
      );

      expect(code, contains('PostgrestTypedBuilder<int?> int\$()'));
      expect(code, contains('PostgrestTypedBuilder<void> postgresBytea\$()'));
    });

    test('a result row type keeps a name a partial row extension wants', () {
      final code = generateDartCode(
        DatabaseDescription(
          schemaNames: const ['public'],
          tables: const [
            TableDescription(
              schema: 'public',
              name: 'books',
              columns: [
                ColumnDescription(
                  name: 'id',
                  postgresFormat: 'int8',
                  typeKind: ColumnTypeKind.integer,
                  isRequired: true,
                  hasDefault: false,
                  isNullable: false,
                ),
              ],
            ),
          ],
          enums: const [],
          functions: const [
            FunctionDescription(
              schema: 'public',
              name: 'books_partial',
              overloads: [
                FunctionOverloadDescription(
                  arguments: [],
                  result: FunctionColumnsResult([
                    ColumnDescription(
                      name: 'title',
                      postgresFormat: 'text',
                      typeKind: ColumnTypeKind.text,
                      isRequired: false,
                      hasDefault: false,
                      isNullable: true,
                      isReadOnly: true,
                    ),
                  ]),
                ),
              ],
            ),
          ],
        ),
      );

      expect(code, contains('extension type const BooksPartialRow('));
      expect(code, contains('rowFromJson: BooksPartialRow.new'));
      expect(
        code,
        contains(
          r'extension BooksPartialRow$ on PostgrestPartialRow<BooksRow>',
        ),
      );
    });

    test('result row getters keep clear of the codecs', () {
      final code = generateDartCode(
        withFunctions([
          const FunctionDescription(
            schema: 'public',
            name: 'neighbours',
            overloads: [
              FunctionOverloadDescription(
                arguments: [],
                result: FunctionColumnsResult([
                  ColumnDescription(
                    name: 'postgres_vector',
                    postgresFormat: 'text',
                    typeKind: ColumnTypeKind.text,
                    isRequired: false,
                    hasDefault: false,
                    isNullable: true,
                    isReadOnly: true,
                  ),
                ]),
              ),
            ],
          ),
        ]),
      );

      expect(code, contains('String? get postgresVector\$ =>'));
    });

    test('an overload taking the unnamed body is named after it', () {
      final code = generateDartCode(
        withFunctions([
          FunctionDescription(
            schema: 'public',
            name: 'echo',
            overloads: [
              const FunctionOverloadDescription(
                arguments: [],
                result: FunctionNoResult(),
              ),
              FunctionOverloadDescription(
                arguments: [
                  FunctionArgumentDescription(
                    name: '',
                    type: const ValueTypeDescription(
                      postgresFormat: 'jsonb',
                      typeKind: ColumnTypeKind.json,
                    ),
                    hasDefault: false,
                  ),
                ],
                result: const FunctionNoResult(),
              ),
            ],
          ),
        ]),
      );

      expect(code, contains('echoWithBody(Object? body)'));
    });
  });
}
