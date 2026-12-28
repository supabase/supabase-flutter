import 'dart:convert';
import 'dart:io';

import 'package:supabase_typegen/supabase_typegen.dart';
import 'package:test/test.dart';

void main() {
  late Map<String, dynamic> document;
  late DatabaseDescription schema;

  setUpAll(() {
    document =
        jsonDecode(
              File('test/fixtures/generator_metadata.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    schema = parseGeneratorMetadata(document);
  });

  test('rejects documents without the GeneratorMetadata shape', () {
    expect(
      () => parseGeneratorMetadata({'swagger': '2.0', 'definitions': {}}),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('GeneratorMetadata'),
        ),
      ),
    );
  });

  test('rejects documents with malformed collection entries', () {
    expect(
      () => parseGeneratorMetadata({
        'tables': <dynamic>[],
        'columns': <dynamic>[null],
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('GeneratorMetadata'),
        ),
      ),
    );
  });

  test('names the field that does not have the expected shape', () {
    expect(
      () => parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'books', name: 'title'),
            'is_nullable': 'NO',
          },
        ],
      }),
      throwsA(
        isA<GeneratorMetadataFormatException>().having(
          (error) => error.message,
          'message',
          contains('Expected "is_nullable" to be bool, got String'),
        ),
      ),
    );
  });

  test('names the list holding an element of the wrong type', () {
    expect(
      () => parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'books', name: 'genre'),
            'enums': [1],
          },
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Expected the elements of "enums" to be String, got int'),
        ),
      ),
    );
  });

  test('names a required list that is missing', () {
    expect(
      () => parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        ],
        'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
        'relationships': [
          {
            'foreign_key_name': 'books_author_id_fkey',
            'schema': 'public',
            'relation': 'books',
            'referenced_schema': 'public',
            'referenced_relation': 'authors',
            'referenced_columns': ['id'],
          },
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          allOf(
            startsWith('Not a GeneratorMetadata document'),
            contains('Expected "columns" to be List<String>, got Null'),
          ),
        ),
      ),
    );
  });

  test('rejects relationships with mismatched column counts', () {
    expect(
      () => parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        ],
        'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
        'relationships': [
          {
            'foreign_key_name': 'books_author_id_fkey',
            'schema': 'public',
            'relation': 'books',
            'columns': ['author_id'],
            'referenced_schema': 'public',
            'referenced_relation': 'authors',
            'referenced_columns': <String>[],
          },
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('books_author_id_fkey'),
        ),
      ),
    );
  });

  test('registers the enum of enum array columns', () {
    final parsed = parseGeneratorMetadata({
      'version': 1,
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'reviews', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'reviews', name: 'moods'),
          'data_type': 'ARRAY',
          'format': '_mood',
          'type_schema': 'public',
          'enums': ['happy', 'sad'],
        },
      ],
      'types': [
        {
          'id': 10,
          'schema': 'public',
          'name': 'mood',
          'enums': ['happy', 'sad'],
        },
      ],
    });

    final moods = parsed.tables.single.columns.single;
    expect(moods.typeKind, ColumnTypeKind.array);
    expect(moods.elementTypeKind, ColumnTypeKind.enumType);
    expect(moods.postgresFormat, 'public._mood');
    final enumDescription = parsed.enums.single;
    expect(moods.enumType, same(enumDescription));
    expect(enumDescription.qualifiedName, 'public.mood');
    expect(enumDescription.values, ['happy', 'sad']);
  });

  test('range arrays carry the kind of their bounds', () {
    final parsed = parseGeneratorMetadata({
      'version': 1,
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'shifts', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'shifts', name: 'spans'),
          'data_type': 'ARRAY',
          'format': '_tstzrange',
        },
      ],
    });

    final spans = parsed.tables.single.columns.single;
    expect(spans.typeKind, ColumnTypeKind.array);
    expect(spans.elementTypeKind, ColumnTypeKind.range);
    expect(spans.boundTypeKind, ColumnTypeKind.timestampWithTimeZone);
  });

  test('tolerates the primaryKeys field of the document', () {
    expect(document['primaryKeys'], isA<List<dynamic>>());
    expect(schema.tables, isNotEmpty);
  });

  test('carries the version of the document', () {
    expect(document['version'], 1);
    expect(schema.metadataVersion, 1);
  });

  test('assumes version 1 for a document without one', () {
    final parsed = parseGeneratorMetadata({
      'tables': <dynamic>[],
      'columns': <dynamic>[],
    });

    expect(parsed.metadataVersion, 1);
  });

  test('describes every schema of the document by default', () {
    expect(schema.schemaNames, ['inventory', 'public']);
  });

  test('parses tables and views sorted by schema and name', () {
    expect(schema.tables.map((table) => table.qualifiedName), [
      'inventory.books',
      'inventory.stock',
      'public.author_stats',
      'public.authors',
      'public.book_prices',
      'public.book_submissions',
      'public.book_summaries',
      'public.books',
      'public.loans',
      'public.profiles',
      'public.review_replies',
      'public.reviews',
    ]);
  });

  test('restricts to the named schemas', () {
    final parsed = parseGeneratorMetadata(document, schemaNames: ['public']);

    expect(parsed.schemaNames, ['public']);
    expect(parsed.tables.map((table) => table.schema).toSet(), {'public'});
    expect(
      parsed.relationships.map((relationship) => relationship.sourceSchema),
      everyElement('public'),
    );
    expect(parsed.enums.map((enumType) => enumType.qualifiedName), [
      'public.mood',
      'public.profiles_status',
    ]);
  });

  test('leaves out a named schema the document does not list', () {
    final parsed = parseGeneratorMetadata(
      document,
      schemaNames: ['public', 'missing'],
    );

    expect(parsed.schemaNames, ['public']);
    expect(parsed.tables.map((table) => table.schema).toSet(), {'public'});
  });

  test('keeps every named schema when the document lists none', () {
    final parsed = parseGeneratorMetadata(
      {'tables': <dynamic>[], 'columns': <dynamic>[]},
      schemaNames: ['public', 'inventory'],
    );

    expect(parsed.schemaNames, ['inventory', 'public']);
  });

  test('falls back to the schemas of the relations without a schemas list', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        {'id': 2, 'schema': 'inventory', 'name': 'stock', 'comment': null},
      ],
      'columns': <dynamic>[],
    });

    expect(parsed.schemaNames, ['inventory', 'public']);
  });

  test('tables are insertable and updatable', () {
    final books = publicTable(schema, 'books');
    expect(books.isInsertable, isTrue);
    expect(books.isUpdatable, isTrue);
  });

  test('read-only views and materialized views are neither insertable nor '
      'updatable', () {
    for (final name in ['author_stats', 'book_summaries']) {
      final relation = schema.tables.singleWhere((table) => table.name == name);
      expect(relation.isInsertable, isFalse, reason: name);
      expect(relation.isUpdatable, isFalse, reason: name);
    }
  });

  test('a view with an INSTEAD OF INSERT trigger is insertable only', () {
    final bookSubmissions = schema.tables.singleWhere(
      (table) => table.name == 'book_submissions',
    );
    expect(bookSubmissions.isInsertable, isTrue);
    expect(bookSubmissions.isUpdatable, isFalse);
  });

  test('automatically updatable views are insertable and updatable', () {
    final bookPrices = schema.tables.singleWhere(
      (table) => table.name == 'book_prices',
    );
    expect(bookPrices.isInsertable, isTrue);
    expect(bookPrices.isUpdatable, isTrue);
  });

  test('non-updatable columns of a writable view are read-only', () {
    final bookPrices = schema.tables.singleWhere(
      (table) => table.name == 'book_prices',
    );
    final discountedPrice = bookPrices.columns.singleWhere(
      (column) => column.name == 'discounted_price',
    );
    expect(discountedPrice.isReadOnly, isTrue);

    final price = bookPrices.columns.singleWhere(
      (column) => column.name == 'price',
    );
    expect(price.isReadOnly, isFalse);
  });

  test('parses table and view comments', () {
    final books = publicTable(schema, 'books');
    expect(books.comment, 'Books available in the library');

    final authorStats = schema.tables.singleWhere(
      (table) => table.name == 'author_stats',
    );
    expect(authorStats.comment, 'Aggregated statistics per author');
  });

  test('parses requiredness, defaults and nullability', () {
    final books = publicTable(schema, 'books');
    final id = books.columns.singleWhere((column) => column.name == 'id');
    expect(id.isRequired, isFalse);
    expect(id.hasDefault, isTrue);
    expect(id.isNullable, isFalse);
    expect(id.isReadOnly, isFalse);

    final title = books.columns.singleWhere((column) => column.name == 'title');
    expect(title.isRequired, isTrue);
    expect(title.isNullable, isFalse);

    final price = books.columns.singleWhere((column) => column.name == 'price');
    expect(price.isRequired, isFalse);
    expect(price.isNullable, isTrue);
  });

  test('not null columns with a database default are non-nullable reads '
      'but optional writes', () {
    final books = publicTable(schema, 'books');
    final inPrint = books.columns.singleWhere(
      (column) => column.name == 'in_print',
    );
    expect(inPrint.isNullable, isFalse);
    expect(inPrint.isRequired, isFalse);
    expect(inPrint.hasDefault, isTrue);

    final createdAt = books.columns.singleWhere(
      (column) => column.name == 'created_at',
    );
    expect(createdAt.isNullable, isFalse);
    expect(createdAt.isRequired, isFalse);
  });

  test('always generated identity columns are read-only', () {
    final authors = schema.tables.singleWhere(
      (table) => table.name == 'authors',
    );
    final id = authors.columns.singleWhere((column) => column.name == 'id');
    expect(id.isReadOnly, isTrue);
    expect(id.isRequired, isFalse);
    expect(id.isNullable, isFalse);
  });

  test('parses the primary key columns of tables in key order', () {
    final books = publicTable(schema, 'books');
    final authors = publicTable(schema, 'authors');

    expect(books.primaryKey, ['id']);
    expect(authors.primaryKey, ['id']);
  });

  test('primary keys are kept apart per schema', () {
    final stock = schema.tables.singleWhere(
      (table) => table.qualifiedName == 'inventory.stock',
    );

    expect(stock.primaryKey, ['id']);
  });

  test('views have no primary key', () {
    final view = schema.tables.singleWhere(
      (table) => table.name == 'author_stats',
    );

    expect(view.primaryKey, isEmpty);
  });

  test('keeps a composite primary key in key order', () {
    final parsed = parseGeneratorMetadata({
      ...document,
      'primaryKeys': [
        {'schema': 'public', 'table_name': 'books', 'name': 'author_id'},
        {'schema': 'public', 'table_name': 'books', 'name': 'id'},
        {'schema': 'other', 'table_name': 'books', 'name': 'other'},
      ],
    });

    final books = publicTable(parsed, 'books');
    expect(books.primaryKey, ['author_id', 'id']);
  });

  test('parses foreign keys from the relationships', () {
    final books = publicTable(schema, 'books');
    final authorId = books.columns.singleWhere(
      (column) => column.name == 'author_id',
    );
    expect(authorId.foreignKey?.schema, 'public');
    expect(authorId.foreignKey?.table, 'authors');
    expect(authorId.foreignKey?.column, 'id');
  });

  test('foreign key columns point at the table, not at a view over it', () {
    final authorStats = publicTable(schema, 'author_stats');
    final authorId = authorStats.columns.singleWhere(
      (column) => column.name == 'author_id',
    );

    expect(authorId.foreignKey?.table, 'authors');
  });

  test('foreign keys into another schema name that schema', () {
    final stock = schema.tables.singleWhere(
      (table) => table.qualifiedName == 'inventory.stock',
    );
    final bookId = stock.columns.singleWhere(
      (column) => column.name == 'book_id',
    );
    final copyId = stock.columns.singleWhere(
      (column) => column.name == 'copy_id',
    );

    expect(bookId.foreignKey?.schema, 'public');
    expect(bookId.foreignKey?.table, 'books');
    expect(copyId.foreignKey?.schema, 'inventory');
    expect(copyId.foreignKey?.table, 'books');
  });

  test('a key into a table of the document wins over one into a relation the '
      'document does not list', () {
    Map<String, dynamic> relationship(
      String referencedSchema,
      String referencedRelation,
    ) => {
      'foreign_key_name': 'books_author_id_fkey',
      'schema': 'public',
      'relation': 'books',
      'columns': ['author_id'],
      'referenced_schema': referencedSchema,
      'referenced_relation': referencedRelation,
      'referenced_columns': ['id'],
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        {'id': 2, 'schema': 'public', 'name': 'authors', 'comment': null},
      ],
      'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
      'relationships': [
        relationship('hidden', 'authors_view'),
        relationship('public', 'authors'),
      ],
    });

    final authorId = publicTable(parsed, 'books').columns.single;
    expect(authorId.foreignKey?.schema, 'public');
    expect(authorId.foreignKey?.table, 'authors');
  });

  test('a key into a relation the document does not list wins over one into '
      'a view of the document listed ahead of it', () {
    Map<String, dynamic> relationship(
      String referencedSchema,
      String referencedRelation,
    ) => {
      'foreign_key_name': 'books_author_id_fkey',
      'schema': 'public',
      'relation': 'books',
      'columns': ['author_id'],
      'referenced_schema': referencedSchema,
      'referenced_relation': referencedRelation,
      'referenced_columns': ['id'],
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
      ],
      'views': [
        {
          'id': 2,
          'schema': 'public',
          'name': 'authors',
          'comment': null,
          'is_updatable': false,
        },
      ],
      'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
      'relationships': [
        relationship('public', 'authors'),
        relationship('hidden', 'authors'),
      ],
    });

    final authorId = publicTable(parsed, 'books').columns.single;
    expect(authorId.foreignKey?.schema, 'hidden');
    expect(authorId.foreignKey?.table, 'authors');
  });

  test('a view over a table of a schema that is not generated keys into '
      'that table, while its relationships stay between generated '
      'relations', () {
    final reviewReplies = publicTable(schema, 'review_replies');
    final reviewId = reviewReplies.columns.singleWhere(
      (column) => column.name == 'review_id',
    );
    final loans = publicTable(schema, 'loans');
    final bookId = loans.columns.singleWhere(
      (column) => column.name == 'book_id',
    );

    expect(reviewId.foreignKey?.schema, 'restricted');
    expect(reviewId.foreignKey?.table, 'reviews');
    expect(bookId.foreignKey?.schema, 'public');
    expect(bookId.foreignKey?.table, 'books');
    expect(schema.schemaNames, ['inventory', 'public']);
    expect(
      [
        for (final relationship in schema.relationships)
          if (relationship.sourceTable == 'review_replies')
            '${relationship.targetSchema}.${relationship.targetTable}',
      ],
      ['public.reviews'],
    );
  });

  test('collects the relationships between tables of the schema', () {
    final books = schema.relationships.singleWhere(
      (relationship) =>
          relationship.sourceSchema == 'public' &&
          relationship.sourceTable == 'books',
    );

    expect(books.foreignKeyName, 'books_author_id_fkey');
    expect(books.sourceColumns, ['author_id']);
    expect(books.targetSchema, 'public');
    expect(books.targetTable, 'authors');
    expect(books.targetColumns, ['id']);
    expect(books.isOneToOne, isFalse);
  });

  test('keeps relationships into another generated schema', () {
    final stockBook = schema.relationships.singleWhere(
      (relationship) =>
          relationship.foreignKeyName == 'stock_book_id_fkey' &&
          relationship.targetTable == 'books',
    );

    expect(stockBook.sourceSchema, 'inventory');
    expect(stockBook.sourceTable, 'stock');
    expect(stockBook.targetSchema, 'public');
    expect(stockBook.targetTable, 'books');
  });

  test('leaves out relationships into a schema that is not generated', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
      ],
      'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
      'relationships': [
        {
          'foreign_key_name': 'books_author_id_fkey',
          'schema': 'public',
          'relation': 'books',
          'columns': ['author_id'],
          'referenced_schema': 'private',
          'referenced_relation': 'authors',
          'referenced_columns': ['id'],
        },
      ],
    });

    expect(parsed.relationships, isEmpty);
    final authorId = parsed.tables.single.columns.single;
    expect(authorId.foreignKey?.schema, 'private');
    expect(authorId.foreignKey?.table, 'authors');
  });

  test('the first foreign key on a column wins past the sort threshold', () {
    Map<String, dynamic> relationship(int index) => switch (index) {
      0 => {
        'foreign_key_name': 'books_author_id_fkey',
        'schema': 'public',
        'relation': 'books',
        'columns': ['author_id'],
        'referenced_schema': 'public',
        'referenced_relation': 'authors',
        'referenced_columns': ['id'],
      },
      30 => {
        'foreign_key_name': 'books_author_id_editors_fkey',
        'schema': 'public',
        'relation': 'books',
        'columns': ['author_id'],
        'referenced_schema': 'public',
        'referenced_relation': 'editors',
        'referenced_columns': ['id'],
      },
      _ => {
        'foreign_key_name': 'chapters_book_id_fkey',
        'schema': 'public',
        'relation': 'chapters',
        'columns': ['book_id'],
        'referenced_schema': 'public',
        'referenced_relation': index % 3 == 0 ? 'books' : 'book_stats',
        'referenced_columns': ['id'],
      },
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        {'id': 2, 'schema': 'public', 'name': 'authors', 'comment': null},
        {'id': 3, 'schema': 'public', 'name': 'editors', 'comment': null},
      ],
      'columns': [_column(tableId: 1, table: 'books', name: 'author_id')],
      'relationships': [for (var i = 0; i < 34; i++) relationship(i)],
    });

    final authorId = publicTable(parsed, 'books').columns.single;
    expect(authorId.foreignKey?.table, 'authors');
  });

  test('tables of the same name in different schemas stay apart', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
        {'id': 2, 'schema': 'inventory', 'name': 'books', 'comment': null},
      ],
      'columns': [
        _column(tableId: 1, table: 'books', name: 'title'),
        {
          ..._column(tableId: 2, table: 'books', name: 'isbn'),
          'schema': 'inventory',
        },
      ],
    });

    expect(parsed.tables.map((table) => table.qualifiedName), [
      'inventory.books',
      'public.books',
    ]);
    expect(parsed.tables.first.columns.single.name, 'isbn');
    expect(parsed.tables.last.columns.single.name, 'title');
  });

  test('derives type kinds from formats', () {
    final books = publicTable(schema, 'books');
    ColumnTypeKind kindOf(String name) =>
        books.columns.singleWhere((column) => column.name == name).typeKind;

    expect(kindOf('id'), ColumnTypeKind.integer);
    expect(kindOf('title'), ColumnTypeKind.text);
    expect(kindOf('price'), ColumnTypeKind.numeric);
    expect(kindOf('rating'), ColumnTypeKind.floating);
    expect(kindOf('in_print'), ColumnTypeKind.boolean);
    expect(kindOf('mood'), ColumnTypeKind.enumType);
    expect(kindOf('metadata'), ColumnTypeKind.json);
    expect(kindOf('created_at'), ColumnTypeKind.timestampWithTimeZone);
    expect(kindOf('updated_at'), ColumnTypeKind.timestamp);
    expect(kindOf('published_on'), ColumnTypeKind.date);
    expect(kindOf('cover_uuid'), ColumnTypeKind.text);
    expect(kindOf('cover_image'), ColumnTypeKind.binary);
  });

  test('bytea arrays carry binary elements', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'files', 'comment': null},
      ],
      'columns': [
        {
          'table_id': 1,
          'schema': 'public',
          'table': 'files',
          'id': '1.1',
          'ordinal_position': 1,
          'name': 'chunks',
          'default_value': null,
          'data_type': 'ARRAY',
          'format': '_bytea',
          'type_schema': 'pg_catalog',
          'is_identity': false,
          'identity_generation': null,
          'is_generated': false,
          'is_nullable': true,
          'is_updatable': true,
          'is_unique': false,
          'enums': <String>[],
          'check': null,
          'comment': null,
        },
      ],
    });

    final chunks = parsed.tables.single.columns.single;
    expect(chunks.typeKind, ColumnTypeKind.array);
    expect(chunks.elementTypeKind, ColumnTypeKind.binary);
  });

  test('pgvector types written as brackets read as vectors', () {
    Map<String, dynamic> columnOf(String format) => {
      'table_id': 1,
      'schema': 'public',
      'table': 'documents',
      'id': '1.1',
      'ordinal_position': 1,
      'name': 'embedding',
      'default_value': null,
      'data_type': format.startsWith('_') ? 'ARRAY' : 'USER-DEFINED',
      'format': format,
      'type_schema': 'extensions',
      'is_identity': false,
      'identity_generation': null,
      'is_generated': false,
      'is_nullable': true,
      'is_updatable': true,
      'is_unique': false,
      'enums': <String>[],
      'check': null,
      'comment': null,
    };
    ColumnDescription parse(String format) => parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'documents', 'comment': null},
      ],
      'columns': [columnOf(format)],
    }).tables.single.columns.single;

    expect(parse('vector').typeKind, ColumnTypeKind.vector);
    expect(parse('halfvec').typeKind, ColumnTypeKind.vector);
    expect(parse('sparsevec').typeKind, ColumnTypeKind.unknown);
    expect(parse('_vector').typeKind, ColumnTypeKind.array);
    expect(parse('_vector').elementTypeKind, ColumnTypeKind.vector);
  });

  test('types that PostgREST serializes as strings read as text', () {
    Map<String, dynamic> columnOf(String format) => {
      ..._column(tableId: 1, table: 'servers', name: 'value'),
      'data_type': format,
      'format': format,
    };

    const formats = [
      'money',
      'xml',
      'name',
      'pg_snapshot',
      'txid_snapshot',
      'jsonpath',
      'tid',
      'xid',
      'cid',
      'regclass',
      'regtype',
      'regproc',
      'regprocedure',
      'regoper',
      'regoperator',
      'regnamespace',
      'regrole',
      'regconfig',
      'regdictionary',
      'regcollation',
      'aclitem',
      'refcursor',
      'pg_node_tree',
      'pg_ndistinct',
      'pg_dependencies',
      'pg_mcv_list',
      'gtsvector',
      'pg_brin_bloom_summary',
      'pg_brin_minmax_multi_summary',
    ];
    for (final format in formats) {
      final parsed = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'servers', 'comment': null},
        ],
        'columns': [columnOf(format)],
      });
      expect(
        parsed.tables.single.columns.single.typeKind,
        ColumnTypeKind.text,
        reason: '$format should map to text',
      );
    }
  });

  test('integers that PostgREST serializes as strings read as their kinds', () {
    final kinds = {
      'oid': ColumnTypeKind.integerString,
      'xid8': ColumnTypeKind.bigInteger,
    };
    for (final MapEntry(key: format, value: kind) in kinds.entries) {
      final parsed = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'servers', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'servers', name: 'value'),
            'data_type': format,
            'format': format,
          },
        ],
      });
      expect(
        parsed.tables.single.columns.single.typeKind,
        kind,
        reason: '$format should map to ${kind.name}',
      );
    }
  });

  test('types with a value type of their own read as their kinds', () {
    final kinds = {
      'pg_lsn': ColumnTypeKind.logSequenceNumber,
      'macaddr': ColumnTypeKind.macAddress,
      'macaddr8': ColumnTypeKind.macAddress,
      'inet': ColumnTypeKind.networkAddress,
      'cidr': ColumnTypeKind.networkAddress,
      'point': ColumnTypeKind.point,
      'line': ColumnTypeKind.line,
      'lseg': ColumnTypeKind.lineSegment,
      'box': ColumnTypeKind.box,
      'path': ColumnTypeKind.path,
      'polygon': ColumnTypeKind.polygon,
      'circle': ColumnTypeKind.circle,
    };
    for (final MapEntry(key: format, value: kind) in kinds.entries) {
      final parsed = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'servers', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'servers', name: 'value'),
            'data_type': format,
            'format': format,
          },
        ],
      });
      expect(
        parsed.tables.single.columns.single.typeKind,
        kind,
        reason: '$format should map to ${kind.name}',
      );
    }
  });

  test('integer vector types read as their own kind', () {
    for (final format in ['int2vector', 'oidvector']) {
      final parsed = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'servers', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'servers', name: 'value'),
            'data_type': format,
            'format': format,
          },
        ],
      });
      expect(
        parsed.tables.single.columns.single.typeKind,
        ColumnTypeKind.integerVector,
        reason: '$format is a vector of integers',
      );
    }
  });

  test('time and interval formats read as their own kinds', () {
    Map<String, dynamic> columnOf(String format) => {
      'table_id': 1,
      'schema': 'public',
      'table': 'shifts',
      'id': '1.1',
      'ordinal_position': 1,
      'name': 'value',
      'default_value': null,
      'data_type': format,
      'format': format,
      'type_schema': 'pg_catalog',
      'is_identity': false,
      'identity_generation': null,
      'is_generated': false,
      'is_nullable': true,
      'is_updatable': true,
      'is_unique': false,
      'enums': <String>[],
      'check': null,
      'comment': null,
    };

    const kinds = {
      'time': ColumnTypeKind.time,
      'timetz': ColumnTypeKind.time,
      'interval': ColumnTypeKind.interval,
    };
    for (final MapEntry(key: format, value: kind) in kinds.entries) {
      final parsed = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'shifts', 'comment': null},
        ],
        'columns': [columnOf(format)],
      });
      expect(
        parsed.tables.single.columns.single.typeKind,
        kind,
        reason: '$format should map to ${kind.name}',
      );
    }
  });

  test('range types read as ranges with the kind of their bounds', () {
    Map<String, dynamic> columnOf(String format) => {
      'table_id': 1,
      'schema': 'public',
      'table': 'bookings',
      'id': '1.1',
      'ordinal_position': 1,
      'name': 'value',
      'default_value': null,
      'data_type': format,
      'format': format,
      'type_schema': 'pg_catalog',
      'is_identity': false,
      'identity_generation': null,
      'is_generated': false,
      'is_nullable': true,
      'is_updatable': true,
      'is_unique': false,
      'enums': <String>[],
      'check': null,
      'comment': null,
    };
    const bounds = {
      'int4range': ColumnTypeKind.integer,
      'int8range': ColumnTypeKind.integer,
      'numrange': ColumnTypeKind.numeric,
      'daterange': ColumnTypeKind.date,
      'tsrange': ColumnTypeKind.timestamp,
      'tstzrange': ColumnTypeKind.timestampWithTimeZone,
    };
    const multirangeBounds = {
      'int4multirange': ColumnTypeKind.integer,
      'int8multirange': ColumnTypeKind.integer,
      'nummultirange': ColumnTypeKind.numeric,
      'datemultirange': ColumnTypeKind.date,
      'tsmultirange': ColumnTypeKind.timestamp,
      'tstzmultirange': ColumnTypeKind.timestampWithTimeZone,
    };

    for (final MapEntry(key: format, value: boundKind) in {
      ...bounds,
      ...multirangeBounds,
    }.entries) {
      final column = parseGeneratorMetadata({
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'bookings', 'comment': null},
        ],
        'columns': [columnOf(format)],
      }).tables.single.columns.single;

      expect(
        column.typeKind,
        format.contains('multirange')
            ? ColumnTypeKind.multirange
            : ColumnTypeKind.range,
        reason: format,
      );
      expect(column.boundTypeKind, boundKind, reason: format);
    }
  });

  test('a type outside pg_catalog is not the built-in of its name', () {
    ColumnDescription parse(String format) => parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'orders', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'orders', name: 'value'),
          'data_type': format.startsWith('_') ? 'ARRAY' : 'USER-DEFINED',
          'format': format,
          'type_schema': 'public',
        },
      ],
    }).tables.single.columns.single;

    for (final format in ['name', 'money', 'int8', 'date', 'json', 'bytea']) {
      expect(
        parse(format).typeKind,
        ColumnTypeKind.unknown,
        reason: 'public.$format is not the built-in $format',
      );
    }
    expect(parse('tstzrange').typeKind, ColumnTypeKind.unknown);
    expect(parse('tstzrange').boundTypeKind, isNull);
    expect(parse('_name').typeKind, ColumnTypeKind.array);
    expect(parse('_name').elementTypeKind, ColumnTypeKind.unknown);
    expect(parse('money').postgresFormat, 'public.money');
    expect(parse('_name').postgresFormat, 'public._name');
  });

  test('a composite type is not an extension type or array of its name', () {
    ColumnDescription parse(
      String format, {
      String dataType = 'USER-DEFINED',
    }) => parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'shapes', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'shapes', name: 'value'),
          'data_type': dataType,
          'format': format,
          'type_schema': 'public',
        },
      ],
      'types': [
        _type(100, 'vector', relationId: 10),
        _type(101, '_vector', format: 'vector[]'),
        _type(102, 'citext', relationId: 11),
        _type(103, '_meta', relationId: 12, format: '_meta'),
      ],
    }).tables.single.columns.single;

    expect(parse('vector').typeKind, ColumnTypeKind.unknown);
    expect(parse('citext').typeKind, ColumnTypeKind.unknown);
    expect(parse('_vector', dataType: 'ARRAY').typeKind, ColumnTypeKind.array);
    expect(
      parse('_vector', dataType: 'ARRAY').elementTypeKind,
      ColumnTypeKind.unknown,
    );
    expect(parse('_meta').typeKind, ColumnTypeKind.unknown);
    expect(parse('_meta').elementTypeKind, isNull);
  });

  test('extension types read by name in any schema', () {
    ColumnDescription parse(String format, String typeSchema) =>
        parseGeneratorMetadata({
          'tables': [
            {'id': 1, 'schema': 'public', 'name': 'users', 'comment': null},
          ],
          'columns': [
            {
              ..._column(tableId: 1, table: 'users', name: 'value'),
              'data_type': 'USER-DEFINED',
              'format': format,
              'type_schema': typeSchema,
            },
          ],
        }).tables.single.columns.single;

    for (final typeSchema in ['extensions', 'public']) {
      expect(parse('citext', typeSchema).typeKind, ColumnTypeKind.text);
      expect(parse('vector', typeSchema).typeKind, ColumnTypeKind.vector);
    }
  });

  test('collects Postgres enums with their schema qualification', () {
    expect(schema.enums.map((enumType) => enumType.qualifiedName), [
      'inventory.condition',
      'public.mood',
      'public.profiles_status',
    ]);
    final mood = schema.enums[1];
    expect(mood.qualifiedName, 'public.mood');
    expect(mood.schema, 'public');
    expect(mood.name, 'mood');
    expect(mood.values, ['happy', 'very happy', 'sad']);

    final books = publicTable(schema, 'books');
    final moodColumn = books.columns.singleWhere(
      (column) => column.name == 'mood',
    );
    expect(moodColumn.postgresFormat, 'public.mood');
  });

  test('reads a check constraint listing values as an enum', () {
    final status = publicTable(
      schema,
      'profiles',
    ).columns.singleWhere((column) => column.name == 'status');

    expect(status.typeKind, ColumnTypeKind.enumType);
    expect(status.postgresFormat, 'text');
    expect(status.enumValues, ['active', 'suspended', 'on hold']);
    expect(status.enumType?.schema, 'public');
    expect(status.enumType?.name, 'profiles_status');
    expect(status.enumType?.checkedColumn, ('profiles', 'status'));
    expect(schema.enums, contains(same(status.enumType)));
  });

  test('keeps a check constraint apart from an enum of its name', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'books', name: 'status'),
          'check': "status = ANY (ARRAY['a'::text, 'b'::text])",
        },
        {
          ..._column(tableId: 1, table: 'books', name: 'kind'),
          'data_type': 'USER-DEFINED',
          'format': 'books_status',
          'type_schema': 'public',
          'enums': ['x'],
        },
        {
          ..._column(tableId: 1, table: 'books', name: 'note'),
          'check': 'char_length(note) > 2',
        },
      ],
    });

    expect(
      [
        for (final enumType in parsed.enums)
          (enumType.qualifiedName, enumType.checkedColumn),
      ],
      [
        ('public.books_status', null),
        ('public.books_status', ('books', 'status')),
      ],
    );
    expect(parsed.enums.map((enumType) => enumType.values), [
      ['x'],
      ['a', 'b'],
    ]);
    final note = parsed.tables.single.columns.singleWhere(
      (column) => column.name == 'note',
    );
    expect(note.typeKind, ColumnTypeKind.text);
    expect(note.enumType, isNull);
  });

  test('reads the JSON Schema of a pg_jsonschema check constraint', () {
    final columns = publicTable(schema, 'profiles').columns;
    final settings = columns.singleWhere((column) => column.name == 'settings');

    expect(settings.typeKind, ColumnTypeKind.json);
    expect(settings.jsonSchema?.description, 'Preferences the user picked.');
    expect(
      [
        for (final property in settings.jsonSchema!.properties)
          (property.name, property.type.runtimeType, property.isRequired),
      ],
      [
        ('theme', JsonSchemaScalar, true),
        ('font_size', JsonSchemaScalar, false),
        ('notifications', JsonSchemaObject, false),
        ('shortcuts', JsonSchemaArray, false),
        ('extra', JsonSchemaAny, false),
      ],
    );
    expect(
      columns.where((column) => column.jsonSchema != null),
      [same(settings)],
    );
  });

  test('orders check constraints of the same name by their column', () {
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'a_b', 'comment': null},
        {'id': 2, 'schema': 'public', 'name': 'a', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'a_b', name: 'c'),
          'check': "c = ANY (ARRAY['x'::text, 'y'::text])",
        },
        {
          ..._column(tableId: 2, table: 'a', name: 'b_c'),
          'check': "b_c = ANY (ARRAY['x'::text, 'y'::text])",
        },
      ],
    });

    expect(
      [
        for (final enumType in parsed.enums)
          (enumType.qualifiedName, enumType.checkedColumn),
      ],
      [
        ('public.a_b_c', ('a', 'b_c')),
        ('public.a_b_c', ('a_b', 'c')),
      ],
    );
  });

  test('reads enums only from text and varchar check constraints', () {
    Map<String, dynamic> checked(String name, String format) => {
      ..._column(tableId: 1, table: 'books', name: name),
      'format': format,
      'type_schema': format == 'citext' ? 'extensions' : 'pg_catalog',
      'check': "$name = ANY (ARRAY['a'::$format, 'b'::$format])",
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'books', name: 'kind'),
          'format': 'varchar',
          'check':
              "kind::text = ANY (ARRAY['a'::character varying, "
              "'b'::character varying]::text[])",
        },
        checked('label', 'citext'),
        checked('code', 'bpchar'),
      ],
    });

    expect(
      {
        for (final column in parsed.tables.single.columns)
          column.name: column.typeKind,
      },
      {
        'kind': ColumnTypeKind.enumType,
        'label': ColumnTypeKind.text,
        'code': ColumnTypeKind.text,
      },
    );
  });

  test('keeps a NOT NULL column whose JSON Schema allows null opaque', () {
    const settingsSchema =
        '{"type": ["object", "null"], "properties": {"a": {"type": "string"}}}';
    Map<String, dynamic> settings(String name, {required bool isNullable}) => {
      ..._column(tableId: 1, table: 'profiles', name: name),
      'data_type': 'jsonb',
      'format': 'jsonb',
      'is_nullable': isNullable,
      'check': "jsonb_matches_schema('$settingsSchema'::json, $name)",
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'profiles', 'comment': null},
      ],
      'columns': [
        settings('required_settings', isNullable: false),
        settings('optional_settings', isNullable: true),
      ],
    });

    expect(
      {
        for (final column in parsed.tables.single.columns)
          column.name: column.jsonSchema != null,
      },
      {'required_settings': false, 'optional_settings': true},
    );
  });

  test(
    'resolves same-named enums across schemas by the column type_schema',
    () {
      final parsed = parseGeneratorMetadata({
        'version': 1,
        'tables': [
          {'id': 1, 'schema': 'public', 'name': 'reviews', 'comment': null},
        ],
        'columns': [
          {
            ..._column(tableId: 1, table: 'reviews', name: 'mood'),
            'data_type': 'USER-DEFINED',
            'format': 'mood',
            'type_schema': 'internal',
            'enums': ['up', 'down'],
          },
        ],
        'types': [
          {
            'id': 10,
            'schema': 'public',
            'name': 'mood',
            'enums': ['happy', 'sad'],
          },
          {
            'id': 11,
            'schema': 'internal',
            'name': 'mood',
            'enums': ['up', 'down'],
          },
        ],
      });

      final mood = parsed.tables.single.columns.single;
      expect(mood.postgresFormat, 'internal.mood');
      final enumDescription = parsed.enums.single;
      expect(enumDescription.schema, 'internal');
      expect(enumDescription.name, 'mood');
      expect(enumDescription.qualifiedName, 'internal.mood');
      expect(enumDescription.values, ['up', 'down']);
    },
  );

  test('keeps periods in enum schema and type names apart', () {
    final parsed = parseGeneratorMetadata({
      'version': 1,
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'reviews', 'comment': null},
      ],
      'columns': [
        {
          ..._column(tableId: 1, table: 'reviews', name: 'status'),
          'data_type': 'USER-DEFINED',
          'format': 'v1.status',
          'type_schema': 'tenant',
          'enums': ['up', 'down'],
        },
        {
          ..._column(tableId: 1, table: 'reviews', name: 'mood'),
          'id': '1.2',
          'ordinal_position': 2,
          'data_type': 'USER-DEFINED',
          'format': 'status',
          'type_schema': 'tenant.v1',
          'enums': ['happy', 'sad'],
        },
      ],
      'types': [
        {
          'id': 10,
          'schema': 'tenant.v1',
          'name': 'status',
          'enums': ['happy', 'sad'],
        },
        {
          'id': 11,
          'schema': 'tenant',
          'name': 'v1.status',
          'enums': ['up', 'down'],
        },
      ],
    });

    expect(parsed.enums, hasLength(2));
    final [dotted, nested] = parsed.enums;
    expect((dotted.schema, dotted.name), ('tenant', 'v1.status'));
    expect(dotted.values, ['up', 'down']);
    expect((nested.schema, nested.name), ('tenant.v1', 'status'));
    expect(nested.values, ['happy', 'sad']);
    final [status, mood] = parsed.tables.single.columns;
    expect(status.enumType, same(dotted));
    expect(mood.enumType, same(nested));
  });

  test('parses array columns', () {
    final books = publicTable(schema, 'books');
    final tags = books.columns.singleWhere((column) => column.name == 'tags');
    expect(tags.postgresFormat, '_text');
    expect(tags.typeKind, ColumnTypeKind.array);
    expect(tags.elementTypeKind, ColumnTypeKind.text);

    final pageCounts = books.columns.singleWhere(
      (column) => column.name == 'page_counts',
    );
    expect(pageCounts.elementTypeKind, ColumnTypeKind.integer);
  });

  test('keeps column comments', () {
    final books = publicTable(schema, 'books');
    final id = books.columns.singleWhere((column) => column.name == 'id');
    expect(id.comment, isNull);

    final createdAt = books.columns.singleWhere(
      (column) => column.name == 'created_at',
    );
    expect(createdAt.comment, 'When the row was created');
  });

  test('view columns come through like table columns', () {
    final authorStats = schema.tables.singleWhere(
      (table) => table.name == 'author_stats',
    );
    expect(authorStats.columns.map((column) => column.name), [
      'author_id',
      'book_count',
    ]);
    expect(authorStats.columns.first.isNullable, isFalse);
    expect(authorStats.columns.last.isNullable, isTrue);
  });

  test('non-null view columns are not required on insert', () {
    final bookPrices = schema.tables.singleWhere(
      (table) => table.name == 'book_prices',
    );
    final id = bookPrices.columns.singleWhere((column) => column.name == 'id');
    expect(id.isNullable, isFalse);
    expect(id.isRequired, isFalse);
  });

  group('foreign tables', () {
    TableDescription parseForeignTable(List<bool> updatableColumns) =>
        parseGeneratorMetadata({
          'version': 1,
          'tables': <dynamic>[],
          'foreignTables': [
            {
              'id': 1,
              'schema': 'public',
              'name': 'remote_logs',
              'comment': null,
            },
          ],
          'columns': [
            for (final (index, isUpdatable) in updatableColumns.indexed)
              {
                ..._column(tableId: 1, table: 'remote_logs', name: 'c$index'),
                'is_updatable': isUpdatable,
              },
          ],
        }).tables.single;

    test('are insertable and updatable when their wrapper can write', () {
      final remoteLogs = parseForeignTable([true, false]);

      expect(remoteLogs.name, 'remote_logs');
      expect(remoteLogs.isInsertable, isTrue);
      expect(remoteLogs.isUpdatable, isTrue);
    });

    test('are read-only when their wrapper cannot write', () {
      final remoteLogs = parseForeignTable([false, false]);

      expect(remoteLogs.isInsertable, isFalse);
      expect(remoteLogs.isUpdatable, isFalse);
    });
  });

  test('gives the array columns of views nullable elements', () {
    Map<String, dynamic> tags(int tableId, String table) => {
      ..._column(tableId: tableId, table: table, name: 'tags'),
      'data_type': 'ARRAY',
      'format': '_text',
    };
    final parsed = parseGeneratorMetadata({
      'tables': [
        {'id': 1, 'schema': 'public', 'name': 'books', 'comment': null},
      ],
      'views': [
        {
          'id': 2,
          'schema': 'public',
          'name': 'author_tags',
          'is_updatable': false,
          'comment': null,
        },
      ],
      'materializedViews': [
        {'id': 3, 'schema': 'public', 'name': 'tag_cache', 'comment': null},
      ],
      'columns': [
        tags(1, 'books'),
        tags(2, 'author_tags'),
        tags(3, 'tag_cache'),
        _column(tableId: 2, table: 'author_tags', name: 'author'),
      ],
    });

    expect(
      {
        for (final table in parsed.tables)
          for (final column in table.columns)
            '${table.name}.${column.name}': column.hasNullableElements,
      },
      {
        'books.tags': false,
        'author_tags.tags': true,
        'author_tags.author': false,
        'tag_cache.tags': true,
      },
    );
  });

  group('view writability flags', () {
    DatabaseDescription parseView(Map<String, dynamic> view) =>
        parseGeneratorMetadata({
          'version': 1,
          'tables': <dynamic>[],
          'views': [view],
          'columns': [
            _column(tableId: 1, table: view['name'] as String, name: 'title'),
          ],
        });

    test('is_insert_enabled alone makes a view insert-only', () {
      final parsed = parseView({
        'id': 1,
        'schema': 'public',
        'name': 'book_submissions',
        'is_updatable': false,
        'is_insert_enabled': true,
        'is_update_enabled': false,
        'comment': null,
      });

      expect(parsed.tables.single.isInsertable, isTrue);
      expect(parsed.tables.single.isUpdatable, isFalse);
    });

    test('is_update_enabled alone makes a view update-only', () {
      final parsed = parseView({
        'id': 1,
        'schema': 'public',
        'name': 'book_corrections',
        'is_updatable': false,
        'is_insert_enabled': false,
        'is_update_enabled': true,
        'comment': null,
      });

      expect(parsed.tables.single.isInsertable, isFalse);
      expect(parsed.tables.single.isUpdatable, isTrue);
    });

    test('absent flags fall back to is_updatable', () {
      for (final isUpdatable in [true, false]) {
        final parsed = parseView({
          'id': 1,
          'schema': 'public',
          'name': 'book_prices',
          'is_updatable': isUpdatable,
          'comment': null,
        });

        expect(
          parsed.tables.single.isInsertable,
          isUpdatable,
          reason: 'is_updatable: $isUpdatable',
        );
        expect(
          parsed.tables.single.isUpdatable,
          isUpdatable,
          reason: 'is_updatable: $isUpdatable',
        );
      }
    });
  });
  group('computed fields and relationships', () {
    test('parses computed fields from functions taking the row type', () {
      final books = publicTable(schema, 'books');

      expect(books.computedFields.map((field) => field.name), [
        'mood_or_default',
        'title_upper',
      ]);
      final mood = books.computedFields.first;
      expect(mood.typeKind, ColumnTypeKind.enumType);
      expect(mood.postgresFormat, 'public.mood');
      expect(mood.enumType?.qualifiedName, 'public.mood');
      expect(books.computedFields.last.typeKind, ColumnTypeKind.text);
      expect(books.computedFields.last.postgresFormat, 'text');

      final discount = publicTable(schema, 'book_prices').computedFields.single;
      expect(discount.name, 'discount');
      expect(discount.typeKind, ColumnTypeKind.numeric);
    });

    test('a function named like a column is not a computed field', () {
      final books = publicTable(schema, 'books');

      expect(books.columns.map((column) => column.name), contains('title'));
      expect(
        books.computedFields.map((field) => field.name),
        isNot(contains('title')),
      );
    });

    test('parses computed relationships with their direction', () {
      final authors = publicTable(schema, 'authors');

      expect(
        authors.computedRelationships.map(
          (relationship) => (
            relationship.name,
            relationship.targetSchema,
            relationship.targetTable,
            relationship.isToMany,
          ),
        ),
        [
          ('latest_book', 'public', 'books', false),
          ('recent_books', 'public', 'books', true),
        ],
      );
      expect(authors.computedFields, isEmpty);
      expect(publicTable(schema, 'books').computedRelationships, isEmpty);
    });

    test('matches the row argument by type, however it is spelled', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(name: 'unnamed', args: [_arg(_todosType)]),
          _function(
            id: 501,
            name: 'named',
            args: [_arg(_todosType, name: 'todo')],
          ),
          _function(
            id: 502,
            name: 'in_out',
            args: [_arg(_todosType, mode: 'inout')],
          ),
          _function(
            id: 503,
            name: 'with_out',
            args: [
              _arg(_todosType),
              _arg(_textType, name: 'o', mode: 'out'),
            ],
          ),
        ]),
      );

      expect(
        publicTable(parsed, 'todos').computedFields.map((field) => field.name),
        ['unnamed', 'named', 'in_out', 'with_out'],
      );
    });

    test('functions with other input arguments are not computed', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(
            name: 'two',
            args: [
              _arg(_todosType),
              _arg(_textType, name: 'suffix'),
            ],
          ),
          _function(id: 501, name: 'none', args: []),
          _function(id: 502, name: 'scalar', args: [_arg(_textType)]),
        ]),
      );

      expect(publicTable(parsed, 'todos').computedFields, isEmpty);
      expect(publicTable(parsed, 'todos').computedRelationships, isEmpty);
    });

    test('a function of another schema is not a member of the table', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(
            name: 'elsewhere',
            schema: 'private',
            args: [_arg(_todosType)],
          ),
        ]),
      );

      expect(publicTable(parsed, 'todos').computedFields, isEmpty);
    });

    test('a set of scalars is left out', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(
            name: 'labels',
            args: [_arg(_todosType)],
            setReturning: true,
            prorows: 1000,
          ),
        ]),
      );

      expect(publicTable(parsed, 'todos').computedFields, isEmpty);
      expect(publicTable(parsed, 'todos').computedRelationships, isEmpty);
    });

    test('overloads of one name yield one member', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(name: 'label', args: [_arg(_todosType)]),
          _function(id: 501, name: 'label', args: [_arg(_todosType)]),
        ]),
      );

      expect(
        publicTable(parsed, 'todos').computedFields.map((field) => field.name),
        ['label'],
      );
    });

    test('return types resolve like column types', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(name: 'moods', args: [_arg(_todosType)], returnTypeId: 101),
          _function(
            id: 501,
            name: 'tags',
            args: [_arg(_todosType)],
            returnTypeId: 1009,
          ),
          _function(
            id: 502,
            name: 'seen_at',
            args: [_arg(_todosType)],
            returnTypeId: 1184,
          ),
          _function(
            id: 503,
            name: 'mood',
            args: [_arg(_todosType)],
            returnTypeId: 100,
          ),
          _function(
            id: 504,
            name: 'mystery',
            args: [_arg(_todosType)],
            returnTypeId: 424242,
          ),
        ]),
      );
      final fields = {
        for (final field in publicTable(parsed, 'todos').computedFields)
          field.name: field,
      };

      expect(fields['moods']!.typeKind, ColumnTypeKind.array);
      expect(fields['moods']!.elementTypeKind, ColumnTypeKind.enumType);
      expect(fields['moods']!.postgresFormat, 'public._mood');
      expect(fields['moods']!.enumType?.qualifiedName, 'public.mood');
      expect(fields['tags']!.typeKind, ColumnTypeKind.array);
      expect(fields['tags']!.elementTypeKind, ColumnTypeKind.text);
      expect(
        fields['seen_at']!.typeKind,
        ColumnTypeKind.timestampWithTimeZone,
      );
      expect(fields['mood']!.typeKind, ColumnTypeKind.enumType);
      expect(fields['mood']!.postgresFormat, 'public.mood');
      expect(fields['mystery']!.typeKind, ColumnTypeKind.unknown);
      expect(fields['mystery']!.postgresFormat, 'unknown');
      expect(parsed.enums.map((enumType) => enumType.qualifiedName), [
        'public.mood',
      ]);
    });

    test('the direction of a computed relationship follows prorows', () {
      final parsed = parseGeneratorMetadata(
        _functionDocument([
          _function(
            name: 'owner',
            args: [_arg(_todosType)],
            returnTypeId: _usersType,
            returnRelationId: 2,
          ),
          _function(
            id: 501,
            name: 'first_user',
            args: [_arg(_todosType)],
            returnTypeId: _usersType,
            returnRelationId: 2,
            setReturning: true,
            prorows: 1,
          ),
          _function(
            id: 502,
            name: 'users',
            args: [_arg(_todosType)],
            returnTypeId: _usersType,
            returnRelationId: 2,
            setReturning: true,
            prorows: 1000,
          ),
        ]),
      );

      expect(
        publicTable(parsed, 'todos').computedRelationships.map(
          (relationship) => (relationship.name, relationship.isToMany),
        ),
        [('owner', false), ('first_user', false), ('users', true)],
      );
    });

    test('a computed relationship into a relation that is not generated is '
        'left out', () {
      final functionDocument = _functionDocument([
        _function(
          name: 'unknown',
          args: [_arg(_todosType)],
          returnTypeId: 999,
          returnRelationId: 999,
          setReturning: true,
          prorows: 1000,
        ),
        _function(
          id: 501,
          name: 'secrets',
          args: [_arg(_todosType)],
          returnTypeId: _secretsType,
          returnRelationId: 3,
          setReturning: true,
          prorows: 1000,
        ),
      ]);

      final everySchema = parseGeneratorMetadata(functionDocument);
      expect(
        publicTable(everySchema, 'todos').computedRelationships.map(
          (relationship) => relationship.name,
        ),
        ['secrets'],
      );

      final publicOnly = parseGeneratorMetadata(
        functionDocument,
        schemaNames: ['public'],
      );
      expect(publicTable(publicOnly, 'todos').computedRelationships, isEmpty);
    });
  });

  group('functions', () {
    FunctionDescription function(String name) =>
        schema.functions.singleWhere((function) => function.name == name);

    FunctionOverloadDescription overload(String name) =>
        function(name).overloads.single;

    test('lists the functions callable through /rpc by schema and name', () {
      expect(
        schema.functions.map(
          (function) => '${function.schema}.${function.name}',
        ),
        [
          'inventory.restock',
          'public.author_book_counts',
          'public.book_by_id',
          'public.book_titles',
          'public.books_of',
          'public.books_with_tags',
          'public.count_books',
          'public.discount',
          'public.echo',
          'public.latest_book',
          'public.mood_or_default',
          'public.price_label',
          'public.profile_statuses',
          'public.publication_dates',
          'public.recent_books',
          'public.search_books',
          'public.title',
          'public.title_upper',
          'public.touch_book',
        ],
      );
      expect(function('books_of').overloads, hasLength(2));
    });

    test('reads the arguments with their types and defaults', () {
      final arguments = overload('search_books').arguments;

      expect(arguments.map((argument) => argument.name), [
        'max_price',
        'mood',
        'query',
      ]);
      expect(arguments.map((argument) => argument.hasDefault), [
        true,
        true,
        false,
      ]);
      expect(arguments[1].type.typeKind, ColumnTypeKind.enumType);
      expect(arguments[1].type.enumType?.qualifiedName, 'public.mood');
      expect(
        overload('books_with_tags').arguments.single.type.elementTypeKind,
        ColumnTypeKind.text,
      );
      expect(overload('mood_or_default').arguments.single.rowOf, (
        'public',
        'books',
      ));
    });

    test('reads every result shape', () {
      expect(
        overload('search_books').result,
        isA<FunctionTableRowsResult>()
            .having((result) => result.table, 'table', 'books')
            .having((result) => result.isSetReturning, 'isSetReturning', true),
      );
      expect(
        overload('book_by_id').result,
        isA<FunctionTableRowsResult>().having(
          (result) => result.isSetReturning,
          'isSetReturning',
          false,
        ),
      );
      expect(
        overload('author_book_counts').result,
        isA<FunctionColumnsResult>().having(
          (result) => [
            for (final column in result.columns)
              (column.name, column.typeKind, column.isNullable),
          ],
          'columns',
          [
            ('author_name', ColumnTypeKind.text, true),
            ('book_count', ColumnTypeKind.integer, true),
          ],
        ),
      );
      for (final (name, nullability) in [
        (
          'book_titles',
          [('author_name', true), ('id', false), ('title', false)],
        ),
        (
          'profile_statuses',
          [('id', false), ('settings', true), ('status', false)],
        ),
      ]) {
        expect(
          overload(name).result,
          isA<FunctionColumnsResult>().having(
            (result) => [
              for (final column in result.columns)
                (column.name, column.isNullable),
            ],
            'columns',
            nullability,
          ),
          reason: name,
        );
      }
      expect(
        overload('publication_dates').result,
        isA<FunctionValueResult>()
            .having(
              (result) => result.type.typeKind,
              'kind',
              ColumnTypeKind.date,
            )
            .having((result) => result.isSetReturning, 'isSetReturning', true),
      );
      expect(overload('touch_book').result, isA<FunctionNoResult>());
      expect(
        overload('echo').result,
        isA<FunctionValueResult>().having(
          (result) => result.type.typeKind,
          'kind',
          ColumnTypeKind.json,
        ),
      );
    });

    test('keeps the error of an overload PostgREST cannot resolve', () {
      expect(
        function('price_label').overloads.map((overload) => overload.error),
        everyElement(startsWith('Could not choose the best candidate')),
      );
      expect(overload('title_upper').error, isNotNull);
      expect(overload('title_upper').isComputedField, isTrue);
      expect(overload('search_books').error, isNull);
    });

    test('lists the functions of the named schemas only', () {
      final public = parseGeneratorMetadata(document, schemaNames: ['public']);

      expect(
        public.functions.map((function) => function.schema).toSet(),
        {'public'},
      );
    });

    test('reads rows of a relation that is not generated as JSON', () {
      final inventoryOnly = parseGeneratorMetadata(
        document,
        schemaNames: ['inventory'],
      );
      final publicRows = parseGeneratorMetadata(
        {
          ...document,
          'rpcFunctions': [
            for (final entry
                in (document['rpcFunctions'] as List<dynamic>)
                    .cast<Map<String, dynamic>>())
              if (entry['name'] == 'search_books')
                {...entry, 'schema': 'inventory'},
          ],
        },
        schemaNames: ['inventory'],
      );

      expect(inventoryOnly.functions.single.name, 'restock');
      expect(
        publicRows.functions.single.overloads.single.result,
        isA<FunctionValueResult>()
            .having(
              (result) => result.type.typeKind,
              'kind',
              ColumnTypeKind.json,
            )
            .having((result) => result.isSetReturning, 'isSetReturning', true),
      );
    });

    test('reads result columns as nullable without is_nullable', () {
      final parsed = parseGeneratorMetadata({
        ...document,
        'rpcFunctions': [
          for (final entry
              in (document['rpcFunctions'] as List<dynamic>)
                  .cast<Map<String, dynamic>>())
            if (entry['name'] == 'book_titles')
              {
                ...entry,
                'overloads': [
                  for (final overload
                      in (entry['overloads'] as List<dynamic>)
                          .cast<Map<String, dynamic>>())
                    {
                      ...overload,
                      'returns': {
                        ...overload['returns'] as Map<String, dynamic>,
                        'columns': [
                          for (final column
                              in ((overload['returns']
                                          as Map<String, dynamic>)['columns']
                                      as List<dynamic>)
                                  .cast<Map<String, dynamic>>())
                            {...column}..remove('is_nullable'),
                        ],
                      },
                    },
                ],
              },
        ],
      });

      expect(
        parsed.functions.single.overloads.single.result,
        isA<FunctionColumnsResult>().having(
          (result) => result.columns.map((column) => column.isNullable),
          'nullability',
          everyElement(isTrue),
        ),
      );
    });

    test('reads a type outside pg_catalog as unknown, not the built-in', () {
      final parsed = parseGeneratorMetadata(
        {
          ..._functionDocument([]),
          'types': [
            _type(_textType, 'text', schema: 'pg_catalog'),
            _type(200, 'money'),
            _type(201, '_money'),
            _type(202, '_meta', relationId: 4, format: '_meta'),
          ],
          'rpcFunctions': [
            {
              'schema': 'public',
              'name': 'total',
              'overloads': [
                {
                  'function_id': 500,
                  'args': [
                    {
                      'name': 'prices',
                      'mode': 'in',
                      'type_id': 201,
                      'format': '_money',
                      'type_schema': 'public',
                      'has_default': false,
                      'relation_id': null,
                    },
                    {
                      'name': 'meta',
                      'mode': 'in',
                      'type_id': 202,
                      'format': '_meta',
                      'type_schema': 'public',
                      'has_default': false,
                      'relation_id': 4,
                    },
                  ],
                  'returns': {
                    'type_id': 200,
                    'format': 'money',
                    'type_schema': 'public',
                    'relation_id': null,
                    'columns': null,
                  },
                  'is_set_returning': false,
                  'rows_estimate': null,
                  'setof_options': null,
                  'computed_field_of': null,
                  'error': null,
                },
              ],
            },
          ],
        },
        schemaNames: ['public'],
      );

      final overload = parsed.functions.single.overloads.single;
      final [prices, meta] = overload.arguments;
      expect(prices.type.typeKind, ColumnTypeKind.array);
      expect(prices.type.elementTypeKind, ColumnTypeKind.unknown);
      expect(prices.type.postgresFormat, 'public._money');
      expect(meta.type.typeKind, ColumnTypeKind.unknown);
      expect(meta.type.elementTypeKind, isNull);
      expect(
        overload.result,
        isA<FunctionValueResult>().having(
          (result) => result.type.typeKind,
          'kind',
          ColumnTypeKind.unknown,
        ),
      );
    });

    test('collects an enum only a function refers to', () {
      final parsed = parseGeneratorMetadata(
        {
          ...document,
          'tables': <dynamic>[],
          'views': <dynamic>[],
          'materializedViews': <dynamic>[],
        },
        schemaNames: ['public'],
      );

      expect(parsed.enums.map((enumType) => enumType.qualifiedName), [
        'public.mood',
      ]);
    });
  });
}

/// The table [name] of the `public` schema.
TableDescription publicTable(DatabaseDescription database, String name) =>
    database.tables.singleWhere(
      (table) => table.schema == 'public' && table.name == name,
    );

/// A minimal column document of the GeneratorMetadata contract.
Map<String, dynamic> _column({
  required int tableId,
  required String table,
  required String name,
}) => {
  'table_id': tableId,
  'schema': 'public',
  'table': table,
  'id': '$tableId.1',
  'ordinal_position': 1,
  'name': name,
  'default_value': null,
  'data_type': 'text',
  'format': 'text',
  'type_schema': 'pg_catalog',
  'is_identity': false,
  'identity_generation': null,
  'is_generated': false,
  'is_nullable': true,
  'is_updatable': true,
  'is_unique': false,
  'enums': <String>[],
  'check': null,
  'comment': null,
};

const _todosType = 10;
const _usersType = 20;
const _secretsType = 30;
const _textType = 25;

/// A document with the tables `public.todos`, `public.users` and
/// `private.secrets`, their row types, a few scalar types, the `public.mood`
/// enum and [functions].
Map<String, dynamic> _functionDocument(List<Map<String, dynamic>> functions) =>
    {
      'version': 1,
      'schemas': [
        {'name': 'private'},
        {'name': 'public'},
      ],
      'tables': [
        {'id': 3, 'schema': 'private', 'name': 'secrets', 'comment': null},
        {'id': 1, 'schema': 'public', 'name': 'todos', 'comment': null},
        {'id': 2, 'schema': 'public', 'name': 'users', 'comment': null},
      ],
      'foreignTables': <Map<String, dynamic>>[],
      'views': <Map<String, dynamic>>[],
      'materializedViews': <Map<String, dynamic>>[],
      'columns': [
        _column(tableId: 3, table: 'secrets', name: 'id'),
        _column(tableId: 1, table: 'todos', name: 'id'),
        _column(tableId: 2, table: 'users', name: 'id'),
      ],
      'primaryKeys': <Map<String, dynamic>>[],
      'relationships': <Map<String, dynamic>>[],
      'functions': functions,
      'types': [
        _type(_textType, 'text', schema: 'pg_catalog'),
        _type(1009, '_text', schema: 'pg_catalog'),
        _type(1184, 'timestamptz', schema: 'pg_catalog'),
        _type(100, 'mood', enums: ['happy', 'sad']),
        _type(101, '_mood'),
        _type(_todosType, 'todos', relationId: 1),
        _type(_usersType, 'users', relationId: 2),
        _type(_secretsType, 'secrets', schema: 'private', relationId: 3),
      ],
    };

Map<String, dynamic> _type(
  int id,
  String name, {
  String schema = 'public',
  List<String> enums = const [],
  int? relationId,
  String? format,
}) => {
  'id': id,
  'name': name,
  'schema': schema,
  'format': format ?? (name.startsWith('_') ? '${name.substring(1)}[]' : name),
  'enums': enums,
  'attributes': <Map<String, dynamic>>[],
  'comment': null,
  'type_relation_id': relationId,
};

Map<String, dynamic> _function({
  required String name,
  required List<Map<String, dynamic>> args,
  String schema = 'public',
  int id = 500,
  int returnTypeId = _textType,
  int? returnRelationId,
  bool setReturning = false,
  int? prorows,
}) => {
  'id': id,
  'schema': schema,
  'name': name,
  'language': 'sql',
  'definition': '',
  'complete_statement': '',
  'args': args,
  'argument_types': '',
  'identity_argument_types': '',
  'return_type_id': returnTypeId,
  'return_type': 'text',
  'return_type_relation_id': returnRelationId,
  'is_set_returning_function': setReturning,
  'prorows': prorows,
  'behavior': 'STABLE',
  'security_definer': false,
  'config_params': null,
};

Map<String, dynamic> _arg(int typeId, {String name = '', String mode = 'in'}) =>
    {'mode': mode, 'name': name, 'type_id': typeId, 'has_default': false};
