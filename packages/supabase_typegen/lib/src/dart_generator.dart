import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:pub_semver/pub_semver.dart';

import 'generator_metadata_parser.dart';
import 'identifiers.dart';
import 'language_version_io.dart';
import 'sdk_formatter_io.dart';
import 'schema_description.dart';
import 'version.dart';

class _Binding {
  const _Binding(
    this.type,
    this.kind, {
    this.boundKind,
    this.element,
    this.isJsonObject = false,
  });

  /// The non-nullable Dart type of the column.
  final TypeReference type;
  final ColumnTypeKind kind;

  /// The kind of the bounds of a [ColumnTypeKind.range] or
  /// [ColumnTypeKind.multirange] column.
  final ColumnTypeKind? boundKind;

  /// The binding of the elements of a [ColumnTypeKind.array] column.
  final _Binding? element;

  /// Whether [type] is a generated JSON Schema object of a
  /// [ColumnTypeKind.json] column.
  final bool isJsonObject;
}

/// The generated Dart names of the enums and the JSON Schema objects.
class _SchemaTypeNames {
  final enums = <(String, String, (String, String)?), String>{};
  final jsonObjects = Map<JsonSchemaObject, String>.identity();
}

/// The lowest language version the generated code is formatted for.
final minimumLanguageVersion = Version(3, 8, 0);

/// Generates a Dart source file with typed table definitions, row extension
/// types, insert and update value types, column tokens, computed fields,
/// relations, Postgres enums and typed function calls for the schemas of
/// [database].
///
/// Objects of the `public` schema are named after themselves, `books` becomes
/// `Books` and `BooksRow`; objects of any other schema carry the schema as a
/// prefix, so `inventory.books` becomes `InventoryBooks` and
/// `InventoryBooksRow`.
///
/// The generated code depends only on the library at [importUri], which must
/// export the typed table access API of `package:postgrest` (`PostgrestTable`,
/// `PostgrestColumn`, `PostgrestNullableColumn`, `PostgrestVectorColumn`,
/// `PostgrestNullableVectorColumn`, `PostgrestIntegerVectorColumn`,
/// `PostgrestNullableIntegerVectorColumn`, `PostgrestJsonColumn`,
/// `PostgrestNullableJsonColumn`, `PostgrestComputedField`,
/// `PostgrestJsonComputedField`, `PostgrestToOneRelation`,
/// `PostgrestToManyRelation`, `PostgrestRpc`, `PostgrestTypedBuilder`,
/// `PostgrestTypedFilterBuilder`, the Postgres value types such as
/// `PostgresDate` and `PostgresRange`, `postgresBytea` and
/// `postgresVector`); pass the library [packageImportUri] finds for the
/// project the file is written into.
///
/// The code is formatted for [languageVersion], so it uses no syntax a
/// project on that language version rejects; pass the version
/// [packageLanguageVersion] finds for the project the file is written into.
/// It defaults to, and is never lower than, [minimumLanguageVersion]. To
/// match the formatter of a project exactly, pass the result through
/// [formatWithSdk] as well.
String generateDartCode(
  DatabaseDescription database, {
  String importUri = 'package:postgrest/postgrest.dart',
  Version? languageVersion,
}) {
  final formatVersion =
      languageVersion == null || languageVersion < minimumLanguageVersion
      ? minimumLanguageVersion
      : languageVersion;
  final schemasComment = database.schemaNames
      .map((name) => name.replaceAll(_lineTerminators, ' '))
      .join(', ');
  final body = <Spec>[];
  final typeNames = _TypeNameRegistry();
  final schemaTypeNames = _SchemaTypeNames();
  final decoders = _DecoderRegistry();
  final omitted = _OmittedSentinel();

  for (final enumDescription in database.enums) {
    final baseName = _typeBaseName(
      enumDescription.schema,
      enumDescription.name,
    );
    final typeName = typeNames.claim(baseName);
    schemaTypeNames.enums[_enumKey(enumDescription)] = typeName;
    body.add(_enum(enumDescription, typeName));
  }

  for (final table in database.tables) {
    for (final column in table.columns) {
      if (column.jsonSchema case final schema?) {
        _addJsonObject(
          body,
          schema,
          _typeBaseName(table.schema, '${table.name}_${column.name}'),
          '${_displayName(table.schema, table.name)}.${column.name}',
          typeNames,
          schemaTypeNames,
        );
      }
    }
  }

  final tables = [
    for (final table in database.tables)
      if (table.columns.isNotEmpty) table,
  ];
  final tableNames = {
    for (final table in tables)
      (table.schema, table.name): _TableNames.claim(table, typeNames),
  };
  final tableMembers = {
    for (final table in tables)
      (table.schema, table.name): _TableMembers.claim(
        table,
        typeNames.taken,
      ),
  };
  final relationshipCounts = _relationshipCounts(database);
  final partialRowBuilders = <_PartialRowBuilder>[];
  for (final table in tables) {
    final partialRow = _addTable(
      body,
      table,
      tableNames[(table.schema, table.name)]!,
      tableMembers[(table.schema, table.name)]!,
      _relationMembers(
        table,
        database,
        tableNames,
        tableMembers,
        relationshipCounts,
      ),
      typeNames.taken,
      schemaTypeNames,
      decoders,
      omitted,
    );
    partialRowBuilders.add(partialRow);
  }
  final functionsExtension = _addFunctions(
    body,
    database.functions,
    tableNames,
    typeNames,
    schemaTypeNames,
    decoders,
    omitted,
  );
  final partialRowTypes = [
    for (final table in tables)
      typeNames.claim('${_typeBaseName(table.schema, table.name)}PartialRow'),
  ];
  body
    ..addAll([
      for (final (index, name) in partialRowTypes.indexed)
        partialRowBuilders[index](name),
    ])
    ..addAll(decoders.declarations);
  if (omitted.declaration case final declaration?) body.add(declaration);

  final example = tables.isEmpty
      ? null
      : tableNames[(tables.first.schema, tables.first.name)];
  final library = Library(
    (builder) => builder
      ..comments.addAll([
        'Generated by supabase_typegen $version from GeneratorMetadata '
            'version ${database.metadataVersion}.',
        'Do not edit by hand.',
        '',
        'Source schemas: $schemasComment',
        if (functionsExtension != null) ...[
          '',
          'A `show` import of this file has to name the extension holding the '
              'typed',
          'database function calls: $functionsExtension.',
        ],
        if (tables.isNotEmpty) ...[
          '',
          'The getters of a partial row are in an extension per table, which '
              'a `show`',
          'import has to name too, such as:',
          '${partialRowTypes.first} for ${example!.namespaceType}.',
        ],
        '',
        'The typed table access API is still experimental.',
      ])
      ..ignoreForFile.add('experimental_member_use')
      ..directives.add(Directive.import(_escaped(importUri)))
      ..body.addAll([
        for (final (index, declaration) in body.indexed) ...[
          if (index > 0) _blankLine,
          declaration,
        ],
      ]),
  );
  final emitter = DartEmitter(
    allocator: Allocator(),
    orderDirectives: true,
    useNullSafetySyntax: true,
  );
  final source = StringBuffer();
  library.accept(emitter, source);
  return DartFormatter(
    languageVersion: formatVersion,
  ).format(source.toString());
}

/// Separates two top-level declarations, which the emitter writes back to
/// back.
const _blankLine = Code('\n\n');

/// The PascalCase base of the type names of a schema object: the object name
/// alone for `public`, prefixed with the schema for any other schema.
String _typeBaseName(String schema, String name) =>
    schema == 'public' ? pascalCase(name) : pascalCase('${schema}_$name');

/// The name a schema object is referred to by in documentation: bare for
/// `public`, schema-qualified otherwise, with line terminators replaced so
/// it stays on one doc comment line.
String _displayName(String schema, String name) =>
    (schema == 'public' ? name : '$schema.$name').replaceAll(
      _lineTerminators,
      ' ',
    );

/// Hands out unique top level type names.
///
/// Starts out with every identifier the generated source references
/// unqualified, so a schema object named like one of them (for example an
/// enum named `string`) cannot shadow it.
class _TypeNameRegistry {
  final _taken = {
    'String',
    'Object',
    'Map',
    'MapEntry',
    'List',
    'DateTime',
    'Uint8List',
    'BigInt',
    'int',
    'double',
    'num',
    'bool',
    'Never',
    'Function',
    'ArgumentError',
    'PostgrestTable',
    'PostgrestColumn',
    'PostgrestNullableColumn',
    'PostgrestVectorColumn',
    'PostgrestNullableVectorColumn',
    'PostgrestIntegerVectorColumn',
    'PostgrestNullableIntegerVectorColumn',
    'PostgrestJson',
    'PostgrestJsonColumn',
    'PostgrestNullableJsonColumn',
    'PostgrestJsonComputedField',
    'PostgrestComputedField',
    'PostgresRange',
    'PostgresMultirange',
    'PostgresDate',
    'PostgresTime',
    'PostgresInterval',
    'PostgresLogSequenceNumber',
    'PostgresMacAddress',
    'PostgresNetworkAddress',
    'PostgresPoint',
    'PostgresLine',
    'PostgresLineSegment',
    'PostgresBox',
    'PostgresPath',
    'PostgresPolygon',
    'PostgresCircle',
    'PostgresValue',
    'PostgrestRelation',
    'PostgrestToOneRelation',
    'PostgrestToManyRelation',
    'PostgrestPartialRow',
    'PostgrestRpc',
    'PostgrestTypedBuilder',
    'PostgrestTypedFilterBuilder',
  };

  /// Claims [name], suffixed with `\$` until it is free.
  String claim(String name) => _claimName(_taken, name);

  Set<String> get taken => _taken;
}

TypeReference _type(
  String symbol, {
  List<Reference> arguments = const [],
  String? url,
}) => TypeReference(
  (type) => type
    ..symbol = symbol
    ..url = url
    ..types.addAll(arguments),
);

TypeReference _nullable(TypeReference type) =>
    type.rebuild((builder) => builder.isNullable = true);

TypeReference _nonNullable(TypeReference type) =>
    type.rebuild((builder) => builder.isNullable = false);

final _objectType = _type('Object');
final _stringType = _type('String');
final _boolType = _type('bool');
final _jsonMapType = _type(
  'Map',
  arguments: [_stringType, _type('dynamic')],
);
final _dynamicListType = _type('List', arguments: [_type('dynamic')]);

/// A single-quoted string literal of [value].
///
/// `literalString` escapes neither `\` nor `$`, and its raw strings take no
/// single quote.
Expression _literal(String value) =>
    CodeExpression(Code("'${_escaped(value)}'"));

/// [value] escaped for the inside of a single-quoted string literal.
String _escaped(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\r')
    .replaceAll('\t', r'\t')
    .replaceAll('\u2028', r'\u{2028}')
    .replaceAll('\u2029', r'\u{2029}');

/// An expression in syntax code_builder has no spec for, such as a switch
/// expression or a collection `if`: a [String] part is source as it is, and
/// an [Expression] part is emitted in its place.
Expression _source(List<Object> parts) => CodeExpression(
  Block.of([
    for (final part in parts)
      switch (part) {
        final String source => Code(source),
        final Expression expression => expression.code,
        _ => throw ArgumentError.value(part, 'parts'),
      },
  ]),
);

/// A map literal of [elements], each the parts of a [_source], so an element
/// can be a collection `if`, a spread or a null-aware entry, which
/// `literalMap` cannot express.
Expression _map(List<List<Object>> elements) => _source([
  '{',
  for (final element in elements) ...[...element, ', '],
  '}',
]);

List<Object> _entry(String key, Expression value) => [
  _literal(key),
  ': ',
  value,
];

Expression _lambda(List<String> parameters, Expression body) => Method(
  (method) => method
    ..requiredParameters.addAll([
      for (final name in parameters)
        Parameter((parameter) => parameter.name = name),
    ])
    ..lambda = true
    ..body = body.code,
).closure;

extension on Expression {
  /// `this as type`, without the parentheses `asA` adds, which the
  /// `unnecessary_parenthesis` lint flags where nothing follows the cast.
  Expression castTo(Reference type) => switch (asA(type)) {
    ParenthesizedExpression(:final inner) => inner,
    final cast => cast,
  };
}

/// `target.name`, or `target?.name` when [nullSafe].
Expression _member(Expression target, String name, {bool nullSafe = false}) =>
    nullSafe ? target.nullSafeProperty(name) : target.property(name);

Method _getter(
  String name,
  Reference type,
  Expression body, {
  List<String> docs = const [],
}) => Method(
  (method) => method
    ..docs.addAll(docs)
    ..returns = type
    ..type = MethodType.getter
    ..name = name
    ..lambda = true
    ..body = body.code,
);

final _representation = RepresentationDeclaration(
  (representation) => representation
    ..declaredRepresentationType = _jsonMapType
    ..name = '_json',
);

/// `toJson`, returning the decoded map of a row or JSON Schema object.
Method _toJson(String docLine) => Method(
  (method) => method
    ..docs.add('/// $docLine')
    ..returns = _jsonMapType
    ..name = 'toJson'
    ..lambda = true
    ..body = refer('_json').code,
);

Enum _enum(EnumDescription enumDescription, String typeName) {
  final reserved = {
    typeName,
    'index',
    'name',
    'values',
    'wireName',
    'literal',
    'fromWire',
    'toString',
    'hashCode',
    'runtimeType',
    'noSuchMethod',
  };
  final valueNames = _uniqueMemberNames(
    enumDescription.values,
    reserved: reserved,
  );
  final unknownName = _claimName({
    ...reserved,
    ...valueNames.values,
  }, 'unknown');
  final override = refer('override');
  final qualifiedName = enumDescription.qualifiedName.replaceAll(
    _lineTerminators,
    ' ',
  );

  return Enum(
    (enumeration) => enumeration
      ..docs.addAll(
        _docs(switch (enumDescription.checkedColumn) {
          (final table, final column) =>
            'The values the check constraint of '
                '`${_displayName(enumDescription.schema, table)}.'
                '${column.replaceAll(_lineTerminators, ' ')}` allows.',
          null => 'Postgres enum `$qualifiedName`.',
        }),
      )
      ..name = typeName
      ..implements.add(refer('PostgresValue'))
      ..values.addAll([
        for (final value in enumDescription.values)
          EnumValue(
            (enumValue) => enumValue
              ..name = valueNames[value]
              ..arguments.add(_literal(value)),
          ),
        EnumValue(
          (enumValue) => enumValue
            ..docs.addAll(
              _docs(
                'A label this code does not know, such as one a later '
                'migration added. Sending it throws an [ArgumentError].',
                indent: 2,
              ),
            )
            ..name = unknownName
            ..arguments.add(literalNull),
        ),
      ])
      ..constructors.add(
        Constructor(
          (constructor) => constructor
            ..constant = true
            ..requiredParameters.add(
              Parameter(
                (parameter) => parameter
                  ..name = '_wireName'
                  ..toThis = true,
              ),
            ),
        ),
      )
      ..fields.add(
        Field(
          (field) => field
            ..modifier = FieldModifier.final$
            ..type = _nullable(_stringType)
            ..name = '_wireName',
        ),
      )
      ..methods.addAll([
        _getter(
          'wireName',
          _stringType,
          refer('_wireName').ifNullThen(
            refer('ArgumentError')
                .property('value')
                .call([
                  refer('this'),
                  _literal('value'),
                  _literal('An unknown $typeName value cannot be sent'),
                ])
                .thrown
                .parenthesized,
          ),
          docs: [
            '/// The value as stored in the database.',
            '///',
            '/// Throws an [ArgumentError] for [$unknownName].',
          ],
        ),
        _getter(
          'literal',
          _stringType,
          refer('wireName'),
        ).rebuild((method) => method.annotations.add(override)),
        Method(
          (method) => method
            ..docs.addAll([
              '/// Parses the database representation of the enum, reading a',
              '/// label this code does not know as [$unknownName].',
            ])
            ..static = true
            ..returns = refer(typeName)
            ..name = 'fromWire'
            ..requiredParameters.add(
              Parameter(
                (parameter) => parameter
                  ..type = _stringType
                  ..name = 'wireName',
              ),
            )
            ..lambda = true
            ..body = refer('values')
                .property('firstWhere')
                .call(
                  [
                    _lambda(
                      ['value'],
                      refer(
                        'value',
                      ).property('_wireName').equalTo(refer('wireName')),
                    ),
                  ],
                  {'orElse': _lambda([], refer(unknownName))},
                )
                .code,
        ),
        Method(
          (method) => method
            ..annotations.add(override)
            ..returns = _stringType
            ..name = 'toString'
            ..lambda = true
            ..body = refer(
              '_wireName',
            ).ifNullThen(_literal('$typeName.$unknownName')).code,
        ),
      ]),
  );
}

/// The generated type names of one table, claimed in a fixed order so a
/// collision always resolves the same way.
class _TableNames {
  const _TableNames({
    required this.rowType,
    required this.insertType,
    required this.updateType,
    required this.namespaceType,
    required this.displayName,
  });

  factory _TableNames.claim(
    TableDescription table,
    _TypeNameRegistry typeNames,
  ) {
    final baseName = _typeBaseName(table.schema, table.name);
    String claim(String suffix) => typeNames.claim('$baseName$suffix');
    return _TableNames(
      rowType: claim('Row'),
      insertType: table.isInsertable ? claim('Insert') : null,
      updateType: table.isUpdatable ? claim('Update') : null,
      namespaceType: claim(''),
      displayName: _displayName(table.schema, table.name),
    );
  }

  final String rowType;
  final String? insertType;
  final String? updateType;
  final String namespaceType;

  /// The table name as written in documentation comments.
  final String displayName;
}

/// The member identifiers of one table: [rowMembers] for the getters of the
/// row and value types and [columnMembers] for the column constants of the
/// namespace class, both keyed by column name, and [computedFieldMembers] for
/// the computed field constants, keyed by function name.
class _TableMembers {
  const _TableMembers({
    required this.rowMembers,
    required this.columnMembers,
    required this.computedFieldMembers,
  });

  factory _TableMembers.claim(TableDescription table, Set<String> typeNames) {
    final columns = [for (final column in table.columns) column.name];
    final rowMembers = _uniqueMemberNames(
      columns,
      reserved: {...typeNames, 'toJson', ..._codecs},
    );
    final columnMembers = _uniqueMemberNames(
      columns,
      reserved: {'table', ...typeNames},
      existing: rowMembers,
    );
    return _TableMembers(
      rowMembers: rowMembers,
      columnMembers: columnMembers,
      computedFieldMembers: _uniqueMemberNames(
        [for (final field in table.computedFields) field.name],
        reserved: {'table', ...typeNames, ...columnMembers.values},
      ),
    );
  }

  final Map<String, String> rowMembers;
  final Map<String, String> columnMembers;
  final Map<String, String> computedFieldMembers;
}

class _RelationMember {
  const _RelationMember({
    required this.baseName,
    required this.disambiguatedName,
    required this.type,
    required this.targetRowType,
    required this.isToMany,
    required this.embedName,
    required this.ambiguous,
    required this.columns,
    required this.referencedTable,
    required this.referencedColumns,
    required this.docLine,
    this.isComputed = false,
  });

  /// A computed relationship: the function called [embedName] takes a row of
  /// this table and returns rows of [referencedTable].
  factory _RelationMember.computed(
    ComputedRelationshipDescription relationship,
    _TableNames source,
    _TableNames target,
  ) {
    final name = memberIdentifier(relationship.name);
    return _RelationMember(
      baseName: name,
      disambiguatedName: name,
      type: _type(
        relationship.isToMany
            ? 'PostgrestToManyRelation'
            : 'PostgrestToOneRelation',
        arguments: [refer(source.rowType), refer(target.rowType)],
      ),
      targetRowType: target.rowType,
      isToMany: relationship.isToMany,
      embedName: relationship.name,
      ambiguous: false,
      columns: const [],
      referencedTable: relationship.targetTable,
      referencedColumns: const [],
      docLine:
          'The `${target.displayName}` '
          '${relationship.isToMany ? 'rows' : 'row'} computed by '
          '`${relationship.name}`.',
      isComputed: true,
    );
  }

  /// The name used when nothing else in the namespace claims it.
  final String baseName;

  /// The name used when [baseName] collides, spelling out the foreign key
  /// columns.
  final String disambiguatedName;

  /// `PostgrestToOneRelation<SourceRow, TargetRow>` or the to-many kind.
  final TypeReference type;

  /// The row type of the table the relation points at.
  final String targetRowType;

  /// Whether the relation reads as a list of rows rather than one row.
  final bool isToMany;

  /// The name PostgREST addresses the embed by: the table name, with a
  /// foreign key hint when the plain name would be ambiguous, or the
  /// function name of a computed relationship.
  final String embedName;

  /// Whether the relation is a computed relationship rather than a foreign
  /// key, so it joins on no columns.
  final bool isComputed;

  /// The key the embedded rows come back under when the embed is not
  /// aliased: the table name, or the function name of a computed
  /// relationship.
  String get key => isComputed ? embedName : referencedTable;

  /// Whether PostgREST sees another relationship between the same two
  /// tables, so the embed carries a hint. A hinted embed is always aliased;
  /// one whose [key] is a column or computed field name is aliased too.
  final bool ambiguous;

  /// The column constants of this table the relation joins on.
  final List<String> columns;

  /// The name of the table the relation points at.
  final String referencedTable;

  /// The column constants of the referenced table, qualified with its
  /// namespace class.
  final List<Expression> referencedColumns;

  final String docLine;
}

/// The relation members of [table]: one to-one member per foreign key it
/// holds, and one to-many (or to-one, for a unique key) member per foreign
/// key pointing at it.
///
/// A self-referential key produces no member. PostgREST cannot tell the two
/// directions of such an embed apart and needs a computed relationship, so a
/// generated member could never be requested. A key into another schema
/// produces no member either: PostgREST resolves embeds within the schema of
/// the request only.
///
/// The computed relationships of [table] follow the foreign keys, one member
/// each, for every function whose return table is generated. A computed
/// relationship named like the table of a plain foreign key embed replaces
/// that embed: PostgREST resolves the unhinted name to the function, so the
/// foreign key gets no member of its own.
List<_RelationMember> _relationMembers(
  TableDescription table,
  DatabaseDescription database,
  Map<(String, String), _TableNames> tableNames,
  Map<(String, String), _TableMembers> tableMembers,
  Map<_TablePair, int> relationshipCounts,
) {
  final members = <_RelationMember>[];
  for (final relationship in database.relationships) {
    final sourceKey = (relationship.sourceSchema, relationship.sourceTable);
    final targetKey = (relationship.targetSchema, relationship.targetTable);
    final source = tableNames[sourceKey];
    final target = tableNames[targetKey];
    if (source == null || target == null) continue;
    if (sourceKey == targetKey) continue;
    if (relationship.sourceSchema != relationship.targetSchema) continue;
    final sourceColumns = _columnConstants(
      relationship.sourceColumns,
      source.displayName,
      tableMembers[sourceKey]!.columnMembers,
      keyDescription: 'the foreign key "${relationship.foreignKeyName}"',
    );
    final targetColumns = _columnConstants(
      relationship.targetColumns,
      target.displayName,
      tableMembers[targetKey]!.columnMembers,
      keyDescription: 'the foreign key "${relationship.foreignKeyName}"',
    );
    final columns = relationship.sourceColumns.join('_');
    final byColumns = 'By${pascalCase(columns)}';
    final viaColumns = 'Via${pascalCase(columns)}';
    final ambiguous = relationshipCounts[_tablePair(sourceKey, targetKey)]! > 1;

    if (sourceKey == (table.schema, table.name)) {
      final targetName = memberIdentifier(relationship.targetTable);
      members.add(
        _RelationMember(
          baseName: ambiguous ? '$targetName$byColumns' : targetName,
          disambiguatedName: '$targetName$byColumns',
          type: _type(
            'PostgrestToOneRelation',
            arguments: [refer(source.rowType), refer(target.rowType)],
          ),
          targetRowType: target.rowType,
          isToMany: false,
          embedName: ambiguous
              ? '${relationship.targetTable}!${relationship.foreignKeyName}'
              : relationship.targetTable,
          ambiguous: ambiguous,
          columns: sourceColumns,
          referencedTable: relationship.targetTable,
          referencedColumns: [
            for (final column in targetColumns)
              refer(target.namespaceType).property(column),
          ],
          docLine:
              'The `${target.displayName}` row referenced by '
              '`$columns`.',
        ),
      );
    }
    if (targetKey == (table.schema, table.name)) {
      final sourceName = memberIdentifier(relationship.sourceTable);
      members.add(
        _RelationMember(
          baseName: ambiguous ? '$sourceName$viaColumns' : sourceName,
          disambiguatedName: '$sourceName$viaColumns',
          type: _type(
            relationship.isOneToOne
                ? 'PostgrestToOneRelation'
                : 'PostgrestToManyRelation',
            arguments: [refer(target.rowType), refer(source.rowType)],
          ),
          targetRowType: source.rowType,
          isToMany: !relationship.isOneToOne,
          embedName: ambiguous
              ? '${relationship.sourceTable}!${relationship.foreignKeyName}'
              : relationship.sourceTable,
          ambiguous: ambiguous,
          columns: targetColumns,
          referencedTable: relationship.sourceTable,
          referencedColumns: [
            for (final column in sourceColumns)
              refer(source.namespaceType).property(column),
          ],
          docLine:
              'The `${source.displayName}` '
              '${relationship.isOneToOne ? 'row' : 'rows'} referencing this '
              'row through `$columns`.',
        ),
      );
    }
  }
  final overriddenEmbeds = {
    for (final relationship in table.computedRelationships) relationship.name,
  };
  members.removeWhere(
    (member) =>
        !member.ambiguous && overriddenEmbeds.contains(member.embedName),
  );
  final source = tableNames[(table.schema, table.name)]!;
  for (final relationship in table.computedRelationships) {
    final target =
        tableNames[(relationship.targetSchema, relationship.targetTable)];
    if (target == null) continue;
    members.add(_RelationMember.computed(relationship, source, target));
  }
  return members;
}

/// Two tables in a fixed order, so both directions share one key.
typedef _TablePair = ((String, String), (String, String));

_TablePair _tablePair((String, String) first, (String, String) second) {
  final schemaOrder = first.$1.compareTo(second.$1);
  final inOrder =
      schemaOrder < 0 ||
      (schemaOrder == 0 && first.$2.compareTo(second.$2) <= 0);
  return inOrder ? (first, second) : (second, first);
}

/// The number of relationships PostgREST sees between each pair of tables:
/// the foreign keys in either direction, and the many-to-many relationships
/// through a junction table whose primary key covers a foreign key to each
/// of the two.
Map<_TablePair, int> _relationshipCounts(DatabaseDescription database) {
  final counts = <_TablePair, int>{};
  void count(_TablePair pair) =>
      counts.update(pair, (count) => count + 1, ifAbsent: () => 1);
  for (final relationship in database.relationships) {
    count(
      _tablePair(
        (relationship.sourceSchema, relationship.sourceTable),
        (relationship.targetSchema, relationship.targetTable),
      ),
    );
  }
  for (final junction in database.tables) {
    final primaryKey = junction.primaryKey.toSet();
    final keys = [
      for (final relationship in database.relationships)
        if (relationship.sourceSchema == junction.schema &&
            relationship.sourceTable == junction.name &&
            relationship.targetSchema == junction.schema &&
            relationship.targetTable != junction.name &&
            primaryKey.containsAll(relationship.sourceColumns))
          relationship,
    ];
    for (final (index, first) in keys.indexed) {
      for (final second in keys.skip(index + 1)) {
        count(
          _tablePair(
            (first.targetSchema, first.targetTable),
            (second.targetSchema, second.targetTable),
          ),
        );
      }
    }
  }
  return counts;
}

/// The column constants of [columns] in the namespace of [table].
///
/// A key over a column the document does not list for its table is a
/// malformed document rather than something to generate around: dropping the
/// column would silently change which rows the key identifies.
List<String> _columnConstants(
  List<String> columns,
  String table,
  Map<String, String> columnNames, {
  required String keyDescription,
}) => [
  for (final column in columns)
    columnNames[column] ??
        (throw GeneratorMetadataFormatException(
          '$keyDescription names the '
          'column "$column", which the document does not list for the '
          'table "$table".',
        )),
];

/// Builds the extension on a partial row of a table, named [extensionName].
typedef _PartialRowBuilder = Extension Function(String extensionName);

/// Adds the row, value and namespace types of [table] to [body] and returns
/// the builder of its partial row extension, whose name is claimed last.
_PartialRowBuilder _addTable(
  List<Spec> body,
  TableDescription table,
  _TableNames names,
  _TableMembers members,
  List<_RelationMember> relations,
  Set<String> typeNames,
  _SchemaTypeNames schemaTypeNames,
  _DecoderRegistry decoders,
  _OmittedSentinel omitted,
) {
  final _TableNames(:insertType, :updateType) = names;

  final memberNames = members.rowMembers;
  final bindings = {
    for (final column in table.columns)
      column.name: _bindingFor(_columnShape(column), schemaTypeNames),
  };
  final computedFieldBindings = {
    for (final field in table.computedFields)
      field.name: _bindingFor(_computedFieldShape(field), schemaTypeNames),
  };
  final relationNames = _relationNames({
    'table',
    ...typeNames,
    ...members.columnMembers.values,
    ...members.computedFieldMembers.values,
  }, relations);
  final relationAliases = _embedAliases(table, relations, relationNames);

  body.add(
    _row(
      table,
      names.rowType,
      memberNames,
      bindings,
      decoders,
      docLine:
          'A row of the `${names.displayName}` table, as `select()` reads it '
          'with every column.',
    ),
  );
  if (insertType != null) {
    body.addAll(
      _values(
        table,
        insertType,
        memberNames,
        bindings,
        omitted,
        requireRequiredColumns: true,
        docLine:
            'Values for inserting a row into `${names.displayName}`. Columns '
            'that are nullable, identity, or covered by a database default '
            'are optional; a column left out gets its database default, and '
            '`null` inserts SQL NULL. Columns the database always generates '
            'itself are left out entirely.',
      ),
    );
  }
  if (updateType != null) {
    body.addAll(
      _values(
        table,
        updateType,
        memberNames,
        bindings,
        omitted,
        requireRequiredColumns: false,
        docLine:
            'Values for updating rows of `${names.displayName}`. All columns '
            'are optional; a column left out keeps its value, and `null` '
            'writes SQL NULL.',
      ),
    );
  }
  body.add(
    _namespace(
      table,
      names,
      members,
      bindings,
      computedFieldBindings,
      relations,
      relationNames,
      relationAliases,
      decoders,
    ),
  );
  return (extensionName) => _partialRow(
    table,
    names,
    extensionName,
    members,
    bindings,
    computedFieldBindings,
    relations,
    relationNames,
    typeNames,
  );
}

/// The Dart names of [relations] next to the names in [used], which claiming
/// them adds to.
List<String> _relationNames(
  Set<String> used,
  List<_RelationMember> relations,
) {
  final baseNameCounts = <String, int>{};
  for (final relation in relations) {
    baseNameCounts.update(
      relation.baseName,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
  }
  return [
    for (final relation in relations)
      _claimName(
        used,
        used.contains(relation.baseName) ||
                baseNameCounts[relation.baseName]! > 1
            ? relation.disambiguatedName
            : relation.baseName,
      ),
  ];
}

/// The aliases of [relations], or `null` for a relation that comes back under
/// its plain key: the table name for a foreign key embed, the function name
/// for a computed relationship.
///
/// A hinted embed is aliased to its member name in snake case, and so is an
/// embed whose plain key is also the name of a column or computed field of
/// [table], which would otherwise come back under the same key. Aliases are
/// kept apart from every other key of the table.
List<String?> _embedAliases(
  TableDescription table,
  List<_RelationMember> relations,
  List<String> relationNames,
) {
  final fieldNames = {
    for (final column in table.columns) column.name,
    for (final field in table.computedFields) field.name,
  };
  bool needsAlias(_RelationMember relation) =>
      relation.ambiguous || fieldNames.contains(relation.key);
  final used = {
    ...fieldNames,
    for (final relation in relations)
      if (!needsAlias(relation)) relation.key,
  };
  return [
    for (final (index, relation) in relations.indexed)
      needsAlias(relation)
          ? _claimAlias(used, snakeCase(relationNames[index]))
          : null,
  ];
}

/// Adds [candidate] to [used], numbered from `_2` up until no earlier alias
/// matches, and returns the alias added.
String _claimAlias(Set<String> used, String candidate) {
  var alias = candidate;
  for (var number = 2; !used.add(alias); number++) {
    alias = '${candidate}_$number';
  }
  return alias;
}

ExtensionType _row(
  TableDescription table,
  String rowType,
  Map<String, String> memberNames,
  Map<String, _Binding> bindings,
  _DecoderRegistry decoders, {
  required String docLine,
}) => ExtensionType(
  (extensionType) => extensionType
    ..docs.addAll([..._docs(docLine), ..._docs(table.comment)])
    ..constant = true
    ..name = rowType
    ..representationDeclaration = _representation
    ..implements.add(_objectType)
    ..methods.addAll([
      for (final column in table.columns)
        _getter(
          memberNames[column.name]!,
          _getterType(column, bindings[column.name]!),
          _readExpression(column, bindings[column.name]!, decoders),
          docs: _docs(column.comment, indent: 2),
        ),
      _toJson('The row as decoded from the response.'),
    ]),
);

/// The value type [typeName] of the writable columns of [table], and the
/// type its constructor redirects to when a column may be left out.
List<ExtensionType> _values(
  TableDescription table,
  String typeName,
  Map<String, String> memberNames,
  Map<String, _Binding> bindings,
  _OmittedSentinel omitted, {
  required bool requireRequiredColumns,
  required String docLine,
}) {
  bool isRequired(ColumnDescription column) =>
      requireRequiredColumns && column.isRequired;
  TypeReference parameterType(ColumnDescription column) {
    final type = bindings[column.name]!.type;
    return column.isNullable ? _nullable(type) : type;
  }

  Parameter parameter(ColumnDescription column) => Parameter(
    (parameter) => parameter
      ..named = true
      ..required = isRequired(column)
      ..type = parameterType(column)
      ..name = memberNames[column.name]!,
  );

  final writableColumns = [
    for (final column in table.columns)
      if (!column.isReadOnly) column,
  ];
  final type = refer(typeName);
  final targetName = '_$typeName';
  final redirects = writableColumns.any((column) => !isRequired(column));

  final constructor = Constructor((builder) {
    if (redirects) {
      builder
        ..factory = true
        ..optionalParameters.addAll(writableColumns.map(parameter))
        ..redirect = refer(targetName);
      return;
    }
    builder
      ..optionalParameters.addAll(writableColumns.map(parameter))
      ..initializers.add(
        refer('this').property('_').call([
          literalMap({
            for (final column in writableColumns)
              _literal(column.name): _writeExpression(
                memberNames[column.name]!,
                bindings[column.name]!,
                nullable: false,
              ),
          }),
        ]).code,
      );
  });
  final copyWith = writableColumns.isEmpty
      ? Method(
          (method) => method
            ..docs.addAll(
              _docs(
                'Returns this value, which has no columns to replace.',
                indent: 2,
              ),
            )
            ..returns = type
            ..name = 'copyWith'
            ..lambda = true
            ..body = refer('this').code,
        )
      : _copyWith(
          type,
          writableColumns,
          memberNames,
          bindings,
          omitted,
          parameterType: parameterType,
        );

  return [
    ExtensionType(
      (extensionType) => extensionType
        ..docs.addAll(_docs(docLine))
        ..constant = true
        ..name = typeName
        ..primaryConstructorName = '_'
        ..representationDeclaration = _representation
        ..implements.add(_objectType)
        ..constructors.add(constructor)
        ..methods.addAll([
          copyWith,
          Method(
            (method) => method
              ..docs.addAll(
                _docs(
                  'The values as they are sent, in a map that cannot be '
                  'changed. Compare two values through this map with deep '
                  'equality, since `==` compares map identity.',
                  indent: 2,
                ),
              )
              ..returns = _jsonMapType
              ..name = 'toJson'
              ..lambda = true
              ..body = refer(
                'Map',
              ).property('unmodifiable').call([refer('_json')]).code,
          ),
        ]),
    ),
    if (redirects)
      ExtensionType(
        (extensionType) => extensionType
          ..constant = true
          ..name = targetName
          ..primaryConstructorName = '_'
          ..representationDeclaration = _representation
          ..implements.add(type)
          ..constructors.add(
            Constructor(
              (builder) => builder
                ..optionalParameters.addAll([
                  for (final column in writableColumns)
                    isRequired(column)
                        ? parameter(column)
                        : omitted.parameter(
                            column.isNullable
                                ? _nullable(_objectType)
                                : _objectType,
                            memberNames[column.name]!,
                          ),
                ])
                ..initializers.add(
                  refer('_json')
                      .assign(
                        _map([
                          for (final column in writableColumns)
                            if (isRequired(column))
                              _entry(
                                column.name,
                                _writeExpression(
                                  memberNames[column.name]!,
                                  bindings[column.name]!,
                                  nullable: false,
                                ),
                              )
                            else
                              omitted.entry(
                                memberNames[column.name]!,
                                column.name,
                                _writeExpression(
                                  memberNames[column.name]!,
                                  bindings[column.name]!,
                                  nullable: column.isNullable,
                                  cast: true,
                                ),
                              ),
                        ]),
                      )
                      .code,
                ),
            ),
          ),
      ),
  ];
}

/// `copyWith` as a getter returning a function, so that its parameters can
/// default to the sentinel that tells a column left out apart from one
/// passed as null, which a method of an extension type cannot do.
Method _copyWith(
  Reference type,
  List<ColumnDescription> writableColumns,
  Map<String, String> memberNames,
  Map<String, _Binding> bindings,
  _OmittedSentinel omitted, {
  required TypeReference Function(ColumnDescription column) parameterType,
}) {
  final writesNull = writableColumns.any((column) => column.isNullable);
  return Method(
    (method) => method
      ..docs.addAll(
        _docs(
          'Returns a copy with the given columns replaced. A column left out '
          'keeps its current value'
          '${writesNull ? ', and `null` writes SQL NULL' : ''}.',
          indent: 2,
        ),
      )
      ..returns = FunctionType(
        (function) => function
          ..returnType = type
          ..namedParameters.addAll({
            for (final column in writableColumns)
              memberNames[column.name]!: parameterType(column),
          }),
      )
      ..type = MethodType.getter
      ..name = 'copyWith'
      ..lambda = true
      ..body = Method(
        (closure) => closure
          ..optionalParameters.addAll([
            for (final column in writableColumns)
              omitted.parameter(
                column.isNullable ? _nullable(_objectType) : _objectType,
                memberNames[column.name]!,
              ),
          ])
          ..lambda = true
          ..body = type.newInstanceNamed('_', [
            _map([
              ['...', refer('_json')],
              for (final column in writableColumns)
                omitted.entry(
                  memberNames[column.name]!,
                  column.name,
                  _writeExpression(
                    memberNames[column.name]!,
                    bindings[column.name]!,
                    nullable: column.isNullable,
                    cast: true,
                  ),
                ),
            ]),
          ]).code,
      ).closure.code,
  );
}

Class _namespace(
  TableDescription table,
  _TableNames names,
  _TableMembers members,
  Map<String, _Binding> bindings,
  Map<String, _Binding> computedFieldBindings,
  List<_RelationMember> relations,
  List<String> relationNames,
  List<String?> relationAliases,
  _DecoderRegistry decoders,
) {
  final _TableNames(:rowType, :insertType, :updateType, :namespaceType) = names;
  final _TableMembers(:columnMembers, :computedFieldMembers) = members;

  final primaryKey = _columnConstants(
    table.primaryKey,
    names.displayName,
    columnMembers,
    keyDescription: 'the primary key',
  );
  final row = refer(rowType);
  final never = refer('Never');
  final tableField = _constant(
    'table',
    _type(
      'PostgrestTable',
      arguments: [
        row,
        if (insertType != null) refer(insertType) else never,
        if (updateType != null) refer(updateType) else never,
      ],
    ).call(
      [_literal(table.name), row.property('new')],
      {
        'schema': _literal(table.schema),
        'primaryKey': _references(primaryKey),
        if (relations.isNotEmpty) 'relations': _references(relationNames),
        if (table.computedFields.isNotEmpty)
          'computedFields': _references([
            for (final field in table.computedFields)
              computedFieldMembers[field.name]!,
          ]),
      },
    ),
    docs: const ['/// Table definition for [PostgrestClient.table].'],
  );
  final columnTokens = _columnTokens(
    table.columns,
    row,
    columnMembers,
    bindings,
    decoders,
  );
  final computedFields = [
    for (final field in table.computedFields)
      _computedField(
        field,
        computedFieldMembers[field.name]!,
        row,
        computedFieldBindings[field.name]!,
        decoders,
      ),
  ];
  final relationFields = [
    for (final (index, relation) in relations.indexed)
      _constant(
        relationNames[index],
        _relation(relation, relationAliases[index]),
        docs: _docs(relation.docLine, indent: 2),
      ),
  ];

  return Class(
    (namespace) => namespace
      ..docs.addAll(_docs('Typed access to the `${names.displayName}` table.'))
      ..name = namespaceType
      ..constructors.add(_privateConstructor)
      ..fields.addAll([
        tableField,
        ...columnTokens,
        ...computedFields,
        ...relationFields,
      ]),
  );
}

Expression _relation(_RelationMember relation, String? alias) {
  final positional = [_literal(relation.embedName)];
  final named = {
    if (!relation.isComputed) 'columns': _references(relation.columns),
    'referencedTable': _literal(relation.referencedTable),
    if (!relation.isComputed)
      'referencedColumns': literalList(relation.referencedColumns),
    if (alias != null) 'alias': _literal(alias),
  };
  return relation.isComputed
      ? relation.type.newInstanceNamed('computed', positional, named)
      : relation.type.call(positional, named);
}

final _privateConstructor = Constructor(
  (constructor) => constructor
    ..constant = true
    ..name = '_',
);

Expression _references(List<String> names) =>
    literalList([for (final name in names) refer(name)]);

Field _constant(
  String name,
  Expression value, {
  List<String> docs = const [],
}) => Field(
  (field) => field
    ..docs.addAll(docs)
    ..static = true
    ..modifier = FieldModifier.constant
    ..name = name
    ..assignment = value.code,
);

Field _computedField(
  ComputedFieldDescription field,
  String member,
  Reference row,
  _Binding binding,
  _DecoderRegistry decoders,
) {
  final decoder = decoders.claim(binding);
  final type = field.typeKind == ColumnTypeKind.json
      ? _type('PostgrestJsonComputedField', arguments: [row])
      : _type('PostgrestComputedField', arguments: [row, binding.type]);
  return _constant(
    member,
    type.call(
      [_literal(field.name)],
      {if (decoder != null) 'fromJson': refer(decoder)},
    ),
    docs: _docs(
      'The `${field.name}` computed field, selected by name; `select()` '
      'leaves it out.',
      indent: 2,
    ),
  );
}

/// The extension on a partial row of [table] with a getter per column,
/// computed field and relation, each reading its entry of the namespace
/// class.
///
/// The column getters take the names of the row getters, and the computed
/// field and relation getters are named like the namespace constants would
/// be next to them, unless a member of `PostgrestPartialRow` has the name.
Extension _partialRow(
  TableDescription table,
  _TableNames names,
  String extensionName,
  _TableMembers members,
  Map<String, _Binding> bindings,
  Map<String, _Binding> computedFieldBindings,
  List<_RelationMember> relations,
  List<String> relationMembers,
  Set<String> typeNames,
) {
  final _TableNames(:rowType, :namespaceType) = names;
  final namespace = refer(namespaceType);
  Expression read(String member) =>
      refer('read').call([namespace.property(member)]);
  final used = {
    ...typeNames,
    ..._codecs,
    'read',
    'toRow',
    'toJson',
    'toString',
    'hashCode',
    'runtimeType',
    'noSuchMethod',
  };
  final columnGetters = [
    for (final column in table.columns)
      _partialColumnGetter(
        column,
        bindings[column.name]!,
        _claimName(used, members.rowMembers[column.name]!),
        read(members.columnMembers[column.name]!),
      ),
  ];
  final computedFieldNames = _uniqueMemberNames(
    [for (final field in table.computedFields) field.name],
    reserved: used,
  );
  used.addAll(computedFieldNames.values);
  final relationGetters = _relationNames(used, relations);

  TypeReference partialRowOf(String targetRowType) =>
      _type('PostgrestPartialRow', arguments: [refer(targetRowType)]);

  return Extension(
    (extension) => extension
      ..docs.addAll(
        _docs(
          'The values of a partial row of `${names.displayName}`, as '
          '`selectOnly` returns it. A getter throws a [StateError] when the '
          '`select` list did not ask for its entry.',
        ),
      )
      ..name = extensionName
      ..on = partialRowOf(rowType)
      ..methods.addAll([
        ...columnGetters,
        for (final field in table.computedFields)
          _getter(
            computedFieldNames[field.name]!,
            field.typeKind == ColumnTypeKind.json
                ? _nullable(_type('PostgrestJson'))
                : _nullable(computedFieldBindings[field.name]!.type),
            read(members.computedFieldMembers[field.name]!),
          ),
        for (final (index, relation) in relations.indexed)
          _getter(
            relationGetters[index],
            relation.isToMany
                ? _type(
                    'List',
                    arguments: [partialRowOf(relation.targetRowType)],
                  )
                : _nullable(partialRowOf(relation.targetRowType)),
            read(relationMembers[index]),
            docs: _docs(relation.docLine, indent: 2),
          ),
      ]),
  );
}

Method _partialColumnGetter(
  ColumnDescription column,
  _Binding binding,
  String name,
  Expression read,
) {
  final type = _getterType(column, binding);
  return _getter(
    name,
    type,
    binding.isJsonObject ? read.castTo(type) : read,
    docs: _docs(column.comment, indent: 2),
  );
}

/// A column token constant of the row type [row] for each of [columns].
List<Field> _columnTokens(
  List<ColumnDescription> columns,
  Reference row,
  Map<String, String> columnMembers,
  Map<String, _Binding> bindings,
  _DecoderRegistry decoders,
) => [
  for (final column in columns)
    _columnToken(
      column,
      row,
      columnMembers[column.name]!,
      bindings[column.name]!,
      decoders,
    ),
];

Field _columnToken(
  ColumnDescription column,
  Reference row,
  String member,
  _Binding binding,
  _DecoderRegistry decoders,
) {
  final columnType = switch ((binding.kind, column.isNullable)) {
    (ColumnTypeKind.vector, true) => _type(
      'PostgrestNullableVectorColumn',
      arguments: [row],
    ),
    (ColumnTypeKind.vector, false) => _type(
      'PostgrestVectorColumn',
      arguments: [row],
    ),
    (ColumnTypeKind.integerVector, true) => _type(
      'PostgrestNullableIntegerVectorColumn',
      arguments: [row],
    ),
    (ColumnTypeKind.integerVector, false) => _type(
      'PostgrestIntegerVectorColumn',
      arguments: [row],
    ),
    _ when column.typeKind == ColumnTypeKind.json => _type(
      column.isNullable ? 'PostgrestNullableJsonColumn' : 'PostgrestJsonColumn',
      arguments: [row],
    ),
    (_, true) => _type(
      'PostgrestNullableColumn',
      arguments: [row, binding.type],
    ),
    (_, false) => _type('PostgrestColumn', arguments: [row, binding.type]),
  };
  final decoder =
      binding.kind == ColumnTypeKind.vector ||
          binding.kind == ColumnTypeKind.integerVector ||
          binding.kind == ColumnTypeKind.json
      ? null
      : decoders.claim(binding);
  return _constant(
    member,
    columnType.call(
      [_literal(column.name)],
      {if (decoder != null) 'fromJson': refer(decoder)},
    ),
  );
}

/// The private top-level functions the column tokens decode their values
/// with, one per Dart type that differs from its JSON representation, shared
/// by every column of that type.
class _DecoderRegistry {
  /// The decoder name by the type it produces and the body producing it.
  final Map<(String, String), String> _names = {};
  final Map<String, Method> _declarations = {};
  final Set<String> _claimed = {};

  /// The name of the decoder for [binding], or `null` when the decoded JSON
  /// is the value and the column token needs none.
  String? claim(_Binding binding) {
    final body = _decoderBody(binding, refer('json'), this);
    if (body == null) return null;
    return _names.putIfAbsent((_emitted(binding.type), _emitted(body)), () {
      final name = _claimName(_claimed, _decoderName(binding.type));
      _declarations[name] = Method(
        (method) => method
          ..returns = binding.type
          ..name = name
          ..requiredParameters.add(
            Parameter(
              (parameter) => parameter
                ..type = _objectType
                ..name = 'json',
            ),
          )
          ..lambda = true
          ..body = body.code,
      );
      return name;
    });
  }

  /// The decoders claimed so far, sorted by name.
  Iterable<Method> get declarations => [
    for (final name in _declarations.keys.toList()..sort())
      _declarations[name]!,
  ];
}

String _emitted(Spec spec) {
  final source = StringBuffer();
  spec.accept(DartEmitter(useNullSafetySyntax: true), source);
  return source.toString();
}

/// The sentinel default of the parameters a caller may leave out, which
/// tells a parameter left out apart from one passed as `null`. Its class is
/// declared once, and only when a parameter uses it.
class _OmittedSentinel {
  static final _type = refer('_Omitted');

  bool _used = false;

  /// The optional named parameter [name] of [type].
  Parameter parameter(Reference type, String name) {
    _used = true;
    return Parameter(
      (parameter) => parameter
        ..named = true
        ..type = type
        ..name = name
        ..defaultTo = _type.constInstance([]).code,
    );
  }

  /// The map entry of [key] and [value], present when the caller passed the
  /// parameter [name].
  List<Object> entry(String name, String key, Expression value) => [
    'if (',
    refer(name).isNotA(_type),
    ') ',
    ..._entry(key, value),
  ];

  Class? get declaration => _used
      ? Class(
          (sentinel) => sentinel
            ..docs.add('/// The default of a parameter the caller left out.')
            ..modifier = ClassModifier.final$
            ..name = '_Omitted'
            ..constructors.add(
              Constructor((constructor) => constructor.constant = true),
            ),
        )
      : null;
}

/// `_dateTimeFromJson` for `DateTime`, `_intListFromJson` for `List<int>`
/// and `_postgresRangeOfIntFromJson` for `PostgresRange<int>`.
String _decoderName(TypeReference type) {
  String words(TypeReference reference) => [
    reference.symbol,
    for (final argument in reference.types)
      'Of${_capitalized(words(argument.type as TypeReference))}',
  ].join();
  final word = words(type).replaceAll(RegExp(r'\W'), '');
  final base = word.startsWith('ListOf')
      ? '${word.substring('ListOf'.length)}List'
      : word;
  if (base.isEmpty) return '_fromJson';
  return '_${base[0].toLowerCase()}${base.substring(1)}FromJson';
}

String _capitalized(String word) =>
    '${word[0].toUpperCase()}${word.substring(1)}';

/// The expression converting [json], one decoded present JSON value bound to
/// [binding], into its Dart type, or `null` when the decoded value is used
/// as it is and the column token needs no decoder.
Expression? _decoderBody(
  _Binding binding,
  Expression json,
  _DecoderRegistry decoders,
) {
  if (binding.kind == ColumnTypeKind.floating) {
    return _source([
      'switch (',
      json,
      ') { final num number => number.toDouble(), ',
      'final other => double.parse(other as String) }',
    ]);
  }
  if (binding.kind == ColumnTypeKind.numeric) {
    return _source([
      'switch (',
      json,
      ') { final num number => number, ',
      'final other => num.parse(other as String) }',
    ]);
  }
  if (binding.kind == ColumnTypeKind.array) {
    return _listConversion(
      json.castTo(_dynamicListType).parenthesized,
      _readConversion(binding.element!, refer('element'), decoders),
    );
  }
  return _readConversion(binding, json, decoders);
}

/// [list] with each element converted by [conversion] of `element`, or cast
/// when the elements need no conversion.
Expression _listConversion(
  Expression list,
  Expression? conversion, {
  bool nullSafe = false,
}) => conversion == null
    ? _member(list, 'cast', nullSafe: nullSafe).call([])
    : _member(list, 'map', nullSafe: nullSafe)
          .call([
            _lambda(['element'], conversion),
          ])
          .property('toList')
          .call([]);

/// What decides the Dart type of a value: the type kinds and enum of a
/// column or a computed field, with its [name] for error messages.
typedef _TypeShape = ({
  String name,
  ColumnTypeKind typeKind,
  ColumnTypeKind? elementTypeKind,
  ColumnTypeKind? boundTypeKind,
  EnumDescription? enumType,
  JsonSchemaObject? jsonSchema,
});

_TypeShape _columnShape(ColumnDescription column) => (
  name: column.name,
  typeKind: column.typeKind,
  elementTypeKind: column.elementTypeKind,
  boundTypeKind: column.boundTypeKind,
  enumType: column.enumType,
  jsonSchema: column.jsonSchema,
);

_TypeShape _computedFieldShape(ComputedFieldDescription field) => (
  name: field.name,
  typeKind: field.typeKind,
  elementTypeKind: field.elementTypeKind,
  boundTypeKind: field.boundTypeKind,
  enumType: field.enumType,
  jsonSchema: null,
);

_Binding _bindingFor(
  _TypeShape shape,
  _SchemaTypeNames schemaTypeNames,
) {
  if (shape.typeKind == ColumnTypeKind.array) {
    final element = _elementBindingFor(shape, schemaTypeNames);
    return _Binding(
      _type('List', arguments: [element.type]),
      ColumnTypeKind.array,
      element: element,
    );
  }
  return _scalarBindingFor(shape.typeKind, shape, schemaTypeNames);
}

/// The binding of a scalar of [kind], resolving an enum or the range bounds
/// through [shape].
_Binding _scalarBindingFor(
  ColumnTypeKind kind,
  _TypeShape shape,
  _SchemaTypeNames schemaTypeNames,
) => switch (kind) {
  ColumnTypeKind.enumType => _Binding(
    _type(_enumTypeName(shape, schemaTypeNames)),
    kind,
  ),
  ColumnTypeKind.integer || ColumnTypeKind.integerString => _Binding(
    _type('int'),
    kind,
  ),
  ColumnTypeKind.bigInteger => _Binding(_type('BigInt'), kind),
  ColumnTypeKind.floating => _Binding(_type('double'), kind),
  ColumnTypeKind.numeric => _Binding(_type('num'), kind),
  ColumnTypeKind.boolean => _Binding(_boolType, kind),
  ColumnTypeKind.date => _Binding(_type('PostgresDate'), kind),
  ColumnTypeKind.time => _Binding(_type('PostgresTime'), kind),
  ColumnTypeKind.interval => _Binding(_type('PostgresInterval'), kind),
  ColumnTypeKind.logSequenceNumber => _Binding(
    _type('PostgresLogSequenceNumber'),
    kind,
  ),
  ColumnTypeKind.macAddress => _Binding(_type('PostgresMacAddress'), kind),
  ColumnTypeKind.networkAddress => _Binding(
    _type('PostgresNetworkAddress'),
    kind,
  ),
  ColumnTypeKind.point => _Binding(_type('PostgresPoint'), kind),
  ColumnTypeKind.line => _Binding(_type('PostgresLine'), kind),
  ColumnTypeKind.lineSegment => _Binding(_type('PostgresLineSegment'), kind),
  ColumnTypeKind.box => _Binding(_type('PostgresBox'), kind),
  ColumnTypeKind.path => _Binding(_type('PostgresPath'), kind),
  ColumnTypeKind.polygon => _Binding(_type('PostgresPolygon'), kind),
  ColumnTypeKind.circle => _Binding(_type('PostgresCircle'), kind),
  ColumnTypeKind.timestamp ||
  ColumnTypeKind.timestampWithTimeZone => _Binding(_type('DateTime'), kind),
  ColumnTypeKind.text => _Binding(_stringType, kind),
  ColumnTypeKind.binary => _Binding(
    _type('Uint8List', url: 'dart:typed_data'),
    kind,
  ),
  ColumnTypeKind.vector => _Binding(
    _type('List', arguments: [_type('double')]),
    kind,
  ),
  ColumnTypeKind.integerVector => _Binding(
    _type('List', arguments: [_type('int')]),
    kind,
  ),
  ColumnTypeKind.range => _Binding(
    _type('PostgresRange', arguments: [_boundDartType(shape.boundTypeKind)]),
    kind,
    boundKind: shape.boundTypeKind,
  ),
  ColumnTypeKind.multirange => _Binding(
    _type(
      'PostgresMultirange',
      arguments: [_boundDartType(shape.boundTypeKind)],
    ),
    kind,
    boundKind: shape.boundTypeKind,
  ),
  ColumnTypeKind.json when shape.jsonSchema != null => _Binding(
    _type(schemaTypeNames.jsonObjects[shape.jsonSchema]!),
    ColumnTypeKind.json,
    isJsonObject: true,
  ),
  ColumnTypeKind.json ||
  ColumnTypeKind.array ||
  ColumnTypeKind.unknown => _Binding(_objectType, ColumnTypeKind.json),
};

/// The binding of the elements of the array [shape], which convert like a
/// scalar of the same kind.
///
/// pgvector elements stay in their wire representation: the filter renderer
/// could not tell a `List<double>` element from a nested array. Nested arrays,
/// integer vector elements, which arrive as nested arrays, and JSON elements
/// are `Object`.
_Binding _elementBindingFor(
  _TypeShape shape,
  _SchemaTypeNames schemaTypeNames,
) => switch (shape.elementTypeKind) {
  ColumnTypeKind.vector => _Binding(_stringType, ColumnTypeKind.text),
  ColumnTypeKind.integerVector ||
  null => _Binding(_objectType, ColumnTypeKind.json),
  final kind => _scalarBindingFor(kind, shape, schemaTypeNames),
};

/// The generated Dart enum of the enum column or computed field [shape],
/// resolved by the schema and name of its Postgres enum rather than by a
/// qualified string, which could not tell `tenant.v1`.`status` from
/// `tenant`.`v1.status`.
String _enumTypeName(
  _TypeShape shape,
  _SchemaTypeNames schemaTypeNames,
) {
  final enumType = shape.enumType;
  if (enumType == null) {
    throw ArgumentError.value(
      shape.name,
      'name',
      'An enum column has to name its enum type.',
    );
  }
  return schemaTypeNames.enums[_enumKey(enumType)] ??
      (throw ArgumentError.value(
        shape.name,
        'name',
        'The enum ${enumType.qualifiedName} is not among the described enums.',
      ));
}

TypeReference _boundDartType(ColumnTypeKind? boundTypeKind) =>
    switch (boundTypeKind) {
      ColumnTypeKind.integer => _type('int'),
      ColumnTypeKind.numeric => _type('num'),
      ColumnTypeKind.date => _type('PostgresDate'),
      ColumnTypeKind.timestamp ||
      ColumnTypeKind.timestampWithTimeZone => _type('DateTime'),
      ColumnTypeKind.integerString ||
      ColumnTypeKind.bigInteger ||
      ColumnTypeKind.time ||
      ColumnTypeKind.interval ||
      ColumnTypeKind.logSequenceNumber ||
      ColumnTypeKind.macAddress ||
      ColumnTypeKind.networkAddress ||
      ColumnTypeKind.point ||
      ColumnTypeKind.line ||
      ColumnTypeKind.lineSegment ||
      ColumnTypeKind.box ||
      ColumnTypeKind.path ||
      ColumnTypeKind.polygon ||
      ColumnTypeKind.circle ||
      ColumnTypeKind.floating ||
      ColumnTypeKind.boolean ||
      ColumnTypeKind.text ||
      ColumnTypeKind.binary ||
      ColumnTypeKind.vector ||
      ColumnTypeKind.integerVector ||
      ColumnTypeKind.json ||
      ColumnTypeKind.enumType ||
      ColumnTypeKind.array ||
      ColumnTypeKind.range ||
      ColumnTypeKind.multirange ||
      ColumnTypeKind.unknown ||
      null => _stringType,
    };

/// The function that reads one bound of a range literal.
Expression _boundParser(ColumnTypeKind? boundTypeKind) =>
    switch (boundTypeKind) {
      ColumnTypeKind.integer ||
      ColumnTypeKind.numeric ||
      ColumnTypeKind.date => _boundDartType(boundTypeKind).property('parse'),
      ColumnTypeKind.timestamp || ColumnTypeKind.timestampWithTimeZone => refer(
        'postgresTimestamp',
      ).property('decode'),
      ColumnTypeKind.integerString ||
      ColumnTypeKind.bigInteger ||
      ColumnTypeKind.time ||
      ColumnTypeKind.interval ||
      ColumnTypeKind.logSequenceNumber ||
      ColumnTypeKind.macAddress ||
      ColumnTypeKind.networkAddress ||
      ColumnTypeKind.point ||
      ColumnTypeKind.line ||
      ColumnTypeKind.lineSegment ||
      ColumnTypeKind.box ||
      ColumnTypeKind.path ||
      ColumnTypeKind.polygon ||
      ColumnTypeKind.circle ||
      ColumnTypeKind.floating ||
      ColumnTypeKind.boolean ||
      ColumnTypeKind.text ||
      ColumnTypeKind.binary ||
      ColumnTypeKind.vector ||
      ColumnTypeKind.integerVector ||
      ColumnTypeKind.json ||
      ColumnTypeKind.enumType ||
      ColumnTypeKind.array ||
      ColumnTypeKind.range ||
      ColumnTypeKind.multirange ||
      ColumnTypeKind.unknown ||
      null => _lambda(['bound'], refer('bound')),
    };

/// Whether [column] is a `json` or `jsonb` column without a JSON Schema,
/// read as a `PostgrestJson`.
bool _isPlainJson(ColumnDescription column, _Binding binding) =>
    column.typeKind == ColumnTypeKind.json && !binding.isJsonObject;

TypeReference _getterType(ColumnDescription column, _Binding binding) {
  if (_isPlainJson(column, binding)) return _nullable(_type('PostgrestJson'));
  if (binding.kind == ColumnTypeKind.json && !binding.isJsonObject) {
    return _nullable(_objectType);
  }
  return column.isNullable ? _nullable(binding.type) : binding.type;
}

/// The expression a getter of the row reads [column] with.
Expression _readExpression(
  ColumnDescription column,
  _Binding binding,
  _DecoderRegistry decoders,
) {
  final access = refer('_json').index(_literal(column.name));
  if (_isPlainJson(column, binding)) {
    return _source([
      'switch (',
      access,
      ') { null => null, final Object value => ',
      refer('PostgrestJson').call([refer('value')]),
      ' }',
    ]);
  }
  if (binding.kind == ColumnTypeKind.json && !binding.isJsonObject) {
    return access.castTo(_nullable(_objectType));
  }
  if (binding.kind == ColumnTypeKind.array) {
    return _listConversion(
      access
          .castTo(
            column.isNullable ? _nullable(_dynamicListType) : _dynamicListType,
          )
          .parenthesized,
      _readConversion(binding.element!, refer('element'), decoders),
      nullSafe: column.isNullable,
    );
  }
  final conversion = _readConversion(
    binding,
    column.isNullable ? refer('value') : access,
    decoders,
  );
  if (conversion == null) {
    return access.castTo(
      column.isNullable ? _nullable(binding.type) : binding.type,
    );
  }
  if (!column.isNullable) return conversion;
  return _source([
    'switch (',
    access,
    ') { null => null, final Object value => ',
    conversion,
    ' }',
  ]);
}

/// The expression converting [value], one decoded JSON value bound to
/// [binding], into its Dart type, or `null` when the decoded value is used
/// as it is.
Expression? _readConversion(
  _Binding binding,
  Expression value,
  _DecoderRegistry decoders,
) {
  final string = value.castTo(_stringType);
  Expression fromString(Expression target, String member) =>
      target.property(member).call([string]);
  return switch (binding.kind) {
    ColumnTypeKind.json when binding.isJsonObject =>
      binding.type.property('fromJson').call([value.castTo(_jsonMapType)]),
    ColumnTypeKind.floating || ColumnTypeKind.numeric => refer(
      decoders.claim(binding)!,
    ).call([value]),
    ColumnTypeKind.integerString => fromString(refer('int'), 'parse'),
    ColumnTypeKind.bigInteger => fromString(refer('BigInt'), 'parse'),
    ColumnTypeKind.timestamp ||
    ColumnTypeKind.timestampWithTimeZone => fromString(
      refer('postgresTimestamp'),
      'decode',
    ),
    ColumnTypeKind.date ||
    ColumnTypeKind.time ||
    ColumnTypeKind.interval ||
    ColumnTypeKind.logSequenceNumber ||
    ColumnTypeKind.macAddress ||
    ColumnTypeKind.networkAddress ||
    ColumnTypeKind.point ||
    ColumnTypeKind.line ||
    ColumnTypeKind.lineSegment ||
    ColumnTypeKind.box ||
    ColumnTypeKind.path ||
    ColumnTypeKind.polygon ||
    ColumnTypeKind.circle => fromString(binding.type, 'parse'),
    ColumnTypeKind.enumType => fromString(binding.type, 'fromWire'),
    ColumnTypeKind.binary => fromString(refer('postgresBytea'), 'decode'),
    ColumnTypeKind.vector => fromString(refer('postgresVector'), 'decode'),
    ColumnTypeKind.integerVector => _source([
      '[for (final element in ',
      value.castTo(_dynamicListType),
      ') switch (element) { final int number => number, ',
      '_ => int.parse(element as String) }]',
    ]),
    ColumnTypeKind.range => refer(
      'PostgresRange',
    ).property('parse').call([string, _boundParser(binding.boundKind)]),
    ColumnTypeKind.multirange => refer(
      'PostgresMultirange',
    ).property('parse').call([string, _boundParser(binding.boundKind)]),
    ColumnTypeKind.integer ||
    ColumnTypeKind.boolean ||
    ColumnTypeKind.text ||
    ColumnTypeKind.array ||
    ColumnTypeKind.json ||
    ColumnTypeKind.unknown => null,
  };
}

/// The expression rendering [parameterName], bound to [binding], for the
/// wire. With [cast], the parameter is declared as `Object` or `Object?`: a
/// value sent as it is needs no cast, and any other is cast to the type of
/// [binding] first, a list to `List<Object?>` with its elements cast lazily.
Expression _writeExpression(
  String parameterName,
  _Binding binding, {
  required bool nullable,
  bool cast = false,
}) {
  final parameter = refer(parameterName);
  final rendering = _rendering(binding);
  if (rendering == null) return parameter;
  final type = binding.type;
  final listElement = cast && type.symbol == 'List' ? type.types.single : null;
  Expression castElements(Expression list, {bool nullSafe = false}) =>
      listElement == null
      ? list
      : _member(list, 'cast', nullSafe: nullSafe).call(
          [],
          {},
          [if (rendering.chained) listElement],
        );
  final castType = listElement == null
      ? type
      : _type('List', arguments: [_nullable(_objectType)]);
  final castsParameter = cast && type.symbol != 'Object';
  final scrutinee = castsParameter
      ? parameter.castTo(nullable ? _nullable(castType) : castType)
      : parameter;
  final receiver = castsParameter ? scrutinee.parenthesized : parameter;
  if (!nullable) return rendering.apply(castElements(receiver));
  if (rendering.chained) {
    return listElement == null
        ? rendering.apply(receiver, nullSafe: true)
        : rendering.apply(castElements(receiver, nullSafe: true));
  }
  return _source([
    'switch (',
    scrutinee,
    ') { null => null, final value => ',
    rendering.apply(castElements(refer('value'))),
    ' }',
  ]);
}

/// A rendering of a Dart value for the wire, see [_rendering].
class _Rendering {
  /// A rendering that passes the value to a function.
  _Rendering.call(Expression Function(Expression value) render)
    : _render = ((value, _) => render(value)),
      chained = false;

  /// A rendering that accesses [member] of the value, called with
  /// [arguments] when given, followed by [rest].
  _Rendering.chain(
    String member, {
    List<Expression>? arguments,
    Expression Function(Expression access) rest = _identity,
  }) : _render = ((value, nullSafe) {
         final access = _member(value, member, nullSafe: nullSafe);
         return rest(arguments == null ? access : access.call(arguments));
       }),
       chained = true;

  final Expression Function(Expression value, bool nullSafe) _render;

  /// Whether the rendering is a member chain on the value, which a nullable
  /// value reaches through `?.` instead of a null switch.
  final bool chained;

  /// The rendering of [value], reaching the first member of a chain through
  /// `?.` when [nullSafe].
  Expression apply(Expression value, {bool nullSafe = false}) =>
      _render(value, nullSafe);
}

Expression _identity(Expression expression) => expression;

/// How a Dart value bound to [binding] is rendered into what the column
/// takes on the wire, or `null` when the value is sent as it is.
_Rendering? _rendering(_Binding binding) {
  final timestamp = refer('postgresTimestamp').property('encode');
  return switch (binding.kind) {
    ColumnTypeKind.date ||
    ColumnTypeKind.time ||
    ColumnTypeKind.interval ||
    ColumnTypeKind.logSequenceNumber ||
    ColumnTypeKind.macAddress ||
    ColumnTypeKind.networkAddress ||
    ColumnTypeKind.point ||
    ColumnTypeKind.line ||
    ColumnTypeKind.lineSegment ||
    ColumnTypeKind.box ||
    ColumnTypeKind.path ||
    ColumnTypeKind.polygon ||
    ColumnTypeKind.circle => _Rendering.chain('literal'),
    ColumnTypeKind.timestamp => _Rendering.call(
      (value) => timestamp.call([value]),
    ),
    ColumnTypeKind.timestampWithTimeZone => _Rendering.call(
      (value) => timestamp.call([value.property('toUtc').call([])]),
    ),
    ColumnTypeKind.enumType => _Rendering.chain('wireName'),
    ColumnTypeKind.bigInteger => _Rendering.chain('toString', arguments: []),
    ColumnTypeKind.integerVector => _Rendering.chain(
      'join',
      arguments: [_literal(' ')],
    ),
    ColumnTypeKind.binary => _Rendering.call(
      (value) => refer('postgresBytea').property('encode').call([value]),
    ),
    ColumnTypeKind.vector => _Rendering.call(
      (value) => refer('postgresVector').property('encode').call([value]),
    ),
    ColumnTypeKind.range ||
    ColumnTypeKind.multirange => switch (binding.boundKind) {
      ColumnTypeKind.timestamp => _Rendering.chain(
        'render',
        arguments: [timestamp],
      ),
      ColumnTypeKind.timestampWithTimeZone => _Rendering.chain(
        'render',
        arguments: [
          _lambda(
            ['bound'],
            timestamp.call([refer('bound').property('toUtc').call([])]),
          ),
        ],
      ),
      ColumnTypeKind.date ||
      ColumnTypeKind.time ||
      ColumnTypeKind.interval ||
      ColumnTypeKind.logSequenceNumber ||
      ColumnTypeKind.macAddress ||
      ColumnTypeKind.networkAddress ||
      ColumnTypeKind.point ||
      ColumnTypeKind.line ||
      ColumnTypeKind.lineSegment ||
      ColumnTypeKind.box ||
      ColumnTypeKind.path ||
      ColumnTypeKind.polygon ||
      ColumnTypeKind.circle ||
      ColumnTypeKind.integer ||
      ColumnTypeKind.integerString ||
      ColumnTypeKind.bigInteger ||
      ColumnTypeKind.numeric ||
      ColumnTypeKind.floating ||
      ColumnTypeKind.boolean ||
      ColumnTypeKind.text ||
      ColumnTypeKind.binary ||
      ColumnTypeKind.vector ||
      ColumnTypeKind.integerVector ||
      ColumnTypeKind.json ||
      ColumnTypeKind.enumType ||
      ColumnTypeKind.array ||
      ColumnTypeKind.range ||
      ColumnTypeKind.multirange ||
      ColumnTypeKind.unknown ||
      null => _Rendering.chain('literal'),
    },
    ColumnTypeKind.array => switch (_rendering(binding.element!)) {
      null => null,
      final element => _Rendering.chain(
        'map',
        arguments: [
          _lambda(['element'], element.apply(refer('element'))),
        ],
        rest: (mapped) => mapped.property('toList').call([]),
      ),
    },
    ColumnTypeKind.integer ||
    ColumnTypeKind.integerString ||
    ColumnTypeKind.floating ||
    ColumnTypeKind.numeric ||
    ColumnTypeKind.boolean ||
    ColumnTypeKind.text ||
    ColumnTypeKind.json ||
    ColumnTypeKind.unknown => null,
  };
}

/// Maps raw database names to unique Dart member identifiers.
///
/// [reserved] seeds identifiers that must not be produced. When [existing] is
/// given, names are kept identical to it where possible so that, for example,
/// column tokens and row getters share their spelling.
///
/// Of several names converting to the same identifier, one in lowercase keeps
/// it and every other gets `\$` and its own spelling, `name\$Name` for a
/// column `Name` next to `name`, so adding a column never moves the getter of
/// a lowercase one. Names are claimed in sorted order, so the result does not
/// depend on their order in the schema.
Map<String, String> _uniqueMemberNames(
  List<String> names, {
  Set<String> reserved = const {},
  Map<String, String>? existing,
}) {
  final identifiers = {
    for (final name in names) name: existing?[name] ?? memberIdentifier(name),
  };
  final counts = <String, int>{};
  for (final identifier in identifiers.values) {
    counts[identifier] = (counts[identifier] ?? 0) + 1;
  }
  final used = {...reserved};
  final claimed = {
    for (final name in [...names]..sort())
      name: _claimName(
        used,
        counts[identifiers[name]]! > 1 && !_lowercaseName.hasMatch(name)
            ? '${identifiers[name]}\$${_suffix(name)}'
            : identifiers[name]!,
      ),
  };
  return {for (final name in names) name: claimed[name]!};
}

final _lowercaseName = RegExp(r'^[a-z_][a-z0-9_]*$');

String _suffix(String name) => name.replaceAll(RegExp('[^a-zA-Z0-9]'), r'$');

/// Adds [candidate] to [used], suffixed with `\$` until no earlier name
/// matches, and returns the name added.
String _claimName(Set<String> used, String candidate) {
  var name = candidate;
  while (!used.add(name)) {
    name = '$name\$';
  }
  return name;
}

/// The lines of a doc comment of [comment], wrapped to fit 80 columns at
/// [indent].
List<String> _docs(String? comment, {int indent = 0}) {
  if (comment == null) return const [];
  final width = 80 - indent - '/// '.length;
  return [
    for (final line in comment.trim().split(_lineTerminators))
      for (final wrapped in _wrap(line.trim(), width)) '/// $wrapped',
  ];
}

/// Every Dart source line terminator: a comment line broken on LF alone
/// would let a CR or U+2028/U+2029 end the generated `///` comment early and
/// turn the remainder into source code.
final _lineTerminators = RegExp('\\r\\n?|[\\n\\u2028\\u2029]');

/// Greedily wraps [text] into lines of at most [width] characters, keeping
/// words longer than [width] on their own line.
Iterable<String> _wrap(String text, int width) sync* {
  final words = text.split(' ').where((word) => word.isNotEmpty);
  final line = StringBuffer();
  for (final word in words) {
    if (line.isNotEmpty && line.length + 1 + word.length > width) {
      yield line.toString();
      line.clear();
    }
    if (line.isNotEmpty) line.write(' ');
    line.write(word);
  }
  if (line.isNotEmpty) yield line.toString();
}

_TypeShape _valueShape(String name, ValueTypeDescription type) => (
  name: name,
  typeKind: type.typeKind,
  elementTypeKind: type.elementTypeKind,
  boundTypeKind: type.boundTypeKind,
  enumType: type.enumType,
  jsonSchema: null,
);

/// The members of [PostgrestRpc] a generated method may not be named like,
/// since an instance member wins over an extension member, and the names the
/// generated method bodies refer to.
const _rpcMembers = {'call', 'rows', 'value'};

/// The top-level codecs the generated conversions call unqualified.
const _codecs = {'postgresBytea', 'postgresTimestamp', 'postgresVector'};

/// One overload of a function that gets a generated method.
class _FunctionMethod {
  const _FunctionMethod(this.function, this.overload, this.name);

  final FunctionDescription function;
  final FunctionOverloadDescription overload;
  final String name;
}

/// Why the generated code cannot call [overload], or `null` when it can.
///
/// PostgREST passes an unnamed parameter only when it is the sole parameter
/// and of type `json` or `jsonb`, as the whole request body; a sole unnamed
/// `text` one needs a body of its own content type, and a sole unnamed row
/// parameter is not callable under `/rpc` at all.
String? _unsupportedReason(FunctionOverloadDescription overload) {
  if (overload.error case final error?) return error;
  final unnamed = overload.arguments.where((argument) => argument.name == '');
  if (unnamed.isEmpty) return null;
  if (overload.arguments case [final argument]
      when argument.rowOf == null &&
          argument.type.typeKind == ColumnTypeKind.json) {
    return null;
  }
  return 'PostgREST only passes an unnamed parameter that is the sole one and '
      'of type json or jsonb; call it through `client.rpc` instead';
}

/// The method names of the callable overloads of [functions], unique among
/// each other and apart from the members of `PostgrestRpc` and the [reserved]
/// names the generated method bodies refer to.
///
/// A function with one callable overload is named after the function, with
/// the schema as a prefix outside `public`. Of several overloads, the first
/// one with the fewest arguments keeps that name and every other one spells
/// out its arguments, `booksOfWithAuthorNameAndMaxPrice`, or `body` for the
/// unnamed one.
List<_FunctionMethod> _functionMethods(
  List<FunctionDescription> functions, {
  required Set<String> reserved,
}) {
  final used = {..._rpcMembers, ...reserved};
  final methods = <_FunctionMethod>[];
  for (final function in functions) {
    final callable = [
      for (final overload in function.overloads)
        if (_unsupportedReason(overload) == null) overload,
    ];
    if (callable.isEmpty) continue;
    final baseName = memberIdentifier(
      function.schema == 'public'
          ? function.name
          : '${function.schema}_${function.name}',
    );
    final plain = callable.reduce(
      (fewest, overload) => overload.arguments.length < fewest.arguments.length
          ? overload
          : fewest,
    );
    for (final overload in callable) {
      final argumentNames = overload.arguments.map(
        (argument) => argument.name.isEmpty ? 'body' : argument.name,
      );
      final name = identical(overload, plain)
          ? baseName
          : '${baseName}With${pascalCase(argumentNames.join('_and_'))}';
      methods.add(_FunctionMethod(function, overload, _claimName(used, name)));
    }
  }
  return methods;
}

/// The generated names of the rows a `RETURNS TABLE` function returns.
class _ResultRowNames {
  const _ResultRowNames({
    required this.rowType,
    required this.namespaceType,
    required this.rowMembers,
    required this.columnMembers,
  });

  final String rowType;
  final String namespaceType;
  final Map<String, String> rowMembers;
  final Map<String, String> columnMembers;
}

/// Adds the typed calls of [functions] to [body] and returns the name of the
/// extension holding them, or `null` when it holds no method.
String? _addFunctions(
  List<Spec> body,
  List<FunctionDescription> functions,
  Map<(String, String), _TableNames> tableNames,
  _TypeNameRegistry typeNames,
  _SchemaTypeNames schemaTypeNames,
  _DecoderRegistry decoders,
  _OmittedSentinel omitted,
) {
  final methods = _functionMethods(
    functions,
    reserved: {...typeNames.taken, ..._codecs},
  );
  final unsupported = [
    for (final function in functions)
      for (final overload in function.overloads)
        if (!overload.isComputedField)
          if (_unsupportedReason(overload) case final reason?)
            (function, overload, reason),
  ];
  if (methods.isEmpty && unsupported.isEmpty) return null;

  final resultRows = <_FunctionMethod, _ResultRowNames>{};
  for (final method in methods) {
    if (method.overload.result case FunctionColumnsResult(:final columns)) {
      final baseName = pascalCase(method.name);
      final rowType = typeNames.claim('${baseName}Row');
      final namespaceType = typeNames.claim(baseName);
      final names = [for (final column in columns) column.name];
      final rowMembers = _uniqueMemberNames(
        names,
        reserved: {...typeNames.taken, 'toJson', ..._codecs},
      );
      resultRows[method] = _ResultRowNames(
        rowType: rowType,
        namespaceType: namespaceType,
        rowMembers: rowMembers,
        columnMembers: _uniqueMemberNames(
          names,
          reserved: typeNames.taken,
          existing: rowMembers,
        ),
      );
    }
  }
  for (final MapEntry(key: method, value: names) in resultRows.entries) {
    body.addAll(_resultRows(method, names, schemaTypeNames, decoders));
  }

  final extensionName = typeNames.claim('DatabaseFunctions');
  body.add(
    Extension(
      (extension) => extension
        ..docs.addAll(
          _docs(
            'Typed calls of the database functions, '
            '`client.rpc.functionName(…)`.',
          ),
        )
        ..docs.addAll([
          for (final (function, overload, reason) in unsupported) ...[
            '///',
            ..._docs(
              '`${_displayName(function.schema, function.name)}'
                      '(${_signature(overload)})` has no method: $reason'
                  .replaceAll(_lineTerminators, ' '),
            ),
          ],
        ])
        ..name = extensionName
        ..on = refer('PostgrestRpc')
        ..methods.addAll([
          for (final method in methods)
            _functionMethod(
              method,
              tableNames,
              typeNames.taken,
              resultRows[method],
              schemaTypeNames,
              decoders,
              omitted,
            ),
        ]),
    ),
  );
  return methods.isEmpty ? null : extensionName;
}

/// The Postgres argument list of [overload], as documentation shows it.
String _signature(FunctionOverloadDescription overload) => overload.arguments
    .map(
      (argument) => argument.name.isEmpty
          ? argument.type.postgresFormat
          : '${argument.name} ${argument.type.postgresFormat}',
    )
    .join(', ');

/// The row type and the column tokens of the rows the `RETURNS TABLE`
/// function of [method] returns.
List<Spec> _resultRows(
  _FunctionMethod method,
  _ResultRowNames names,
  _SchemaTypeNames schemaTypeNames,
  _DecoderRegistry decoders,
) {
  final function = method.function;
  final columns = (method.overload.result as FunctionColumnsResult).columns;
  final bindings = {
    for (final column in columns)
      column.name: _bindingFor(_columnShape(column), schemaTypeNames),
  };
  final displayName = _displayName(function.schema, function.name);
  return [
    _row(
      TableDescription(
        schema: function.schema,
        name: function.name,
        columns: columns,
      ),
      names.rowType,
      names.rowMembers,
      bindings,
      decoders,
      docLine: 'A row returned by the `$displayName` function.',
    ),
    Class(
      (namespace) => namespace
        ..docs.addAll(
          _docs(
            'Column tokens of the rows the `$displayName` function returns, '
            'for filtering and ordering them.',
          ),
        )
        ..name = names.namespaceType
        ..constructors.add(_privateConstructor)
        ..fields.addAll(
          _columnTokens(
            columns,
            refer(names.rowType),
            names.columnMembers,
            bindings,
            decoders,
          ),
        ),
    ),
  ];
}

Method _functionMethod(
  _FunctionMethod method,
  Map<(String, String), _TableNames> tableNames,
  Set<String> typeNames,
  _ResultRowNames? resultRows,
  _SchemaTypeNames schemaTypeNames,
  _DecoderRegistry decoders,
  _OmittedSentinel omitted,
) {
  final _FunctionMethod(:function, :overload) = method;
  final arguments = overload.arguments;
  final takesGet = arguments.every(_isQueryParameter);
  final parameterNames = _uniqueMemberNames(
    [for (final argument in arguments) argument.name],
    reserved: {...typeNames, ..._rpcMembers, ..._codecs, if (takesGet) 'get'},
  );

  Parameter named(
    String name,
    Reference type, {
    bool required = false,
    Expression? defaultTo,
  }) => Parameter(
    (parameter) => parameter
      ..named = true
      ..required = required
      ..type = type
      ..name = name
      ..defaultTo = defaultTo?.code,
  );

  Parameter? positional;
  final requiredTypes = <String, Reference>{};
  final optionalTypes = <String, Reference>{};
  final parameters = <Parameter>[];
  final targetParameters = <Parameter>[];
  final entries = <List<Object>>[];
  Expression? requestBody;
  for (final argument in arguments) {
    if (argument.name == '') {
      positional = Parameter(
        (parameter) => parameter
          ..type = _nullable(_objectType)
          ..name = 'body',
      );
      requestBody = refer('body');
      continue;
    }
    final rowType = switch (argument.rowOf) {
      final relation? => tableNames[relation]?.rowType,
      null => null,
    };
    final binding = _bindingFor(
      _valueShape(argument.name, argument.type),
      schemaTypeNames,
    );
    final TypeReference type = rowType != null
        ? _type(rowType)
        : binding.kind == ColumnTypeKind.json
        ? _objectType
        : binding.type;
    final name = parameterNames[argument.name]!;
    final parameter = refer(name);
    if (argument.hasDefault) {
      optionalTypes[name] = _nullable(type);
      parameters.add(named(name, _nullable(type)));
      targetParameters.add(omitted.parameter(_nullable(_objectType), name));
      entries.add(
        omitted.entry(
          name,
          argument.name,
          rowType == null
              ? _writeExpression(name, binding, nullable: true, cast: true)
              : parameter
                    .castTo(_nullable(type))
                    .parenthesized
                    .nullSafeProperty('toJson')
                    .call([]),
        ),
      );
    } else {
      requiredTypes[name] = type;
      parameters.add(named(name, type, required: true));
      targetParameters.add(named(name, type, required: true));
      entries.add(
        _entry(
          argument.name,
          rowType == null
              ? _writeExpression(name, binding, nullable: false)
              : parameter.property('toJson').call([]),
        ),
      );
    }
  }
  final redirects = optionalTypes.isNotEmpty;
  if (takesGet) {
    parameters.add(
      named('get', _boolType, defaultTo: redirects ? null : literalFalse),
    );
    targetParameters.add(named('get', _boolType, defaultTo: literalFalse));
    optionalTypes['get'] = _boolType;
  }
  final argumentsValue =
      requestBody ?? (entries.isEmpty ? null : _map(entries));

  final call = _functionCall(
    method,
    tableNames,
    resultRows,
    schemaTypeNames,
    decoders,
  );
  final invocation = refer(call.method).call(
    [_literal(function.name)],
    {
      'arguments': ?argumentsValue,
      call.converter.$1: call.converter.$2,
      'schema': _literal(function.schema),
      if (takesGet) 'get': refer('get'),
    },
  );
  final displayName = _displayName(function.schema, function.name);
  final nullArgument = redirects ? ', or that is passed as `null`,' : ',';
  final filterLikeDocumentation = arguments.isEmpty
      ? ''
      : ' An argument that starts like a filter, such as '
            '`eq.foo`$nullArgument keeps it a `POST`, which is not retried '
            'and may write.';
  final getDocumentation = takesGet
      ? ' When [get] is set, it is called with a `GET` request in read-only '
            'access mode, so that it is retried like a select, and fails if '
            'the function writes.'
            '$filterLikeDocumentation'
      : '';
  final docs = _docs(
    'Calls the `$displayName` function'
    '${call.description.isEmpty ? '' : ', ${call.description}'}.'
    '$getDocumentation',
    indent: 2,
  );

  if (!redirects) {
    return Method(
      (builder) => builder
        ..docs.addAll(docs)
        ..returns = call.returnType
        ..name = method.name
        ..requiredParameters.addAll([?positional])
        ..optionalParameters.addAll(parameters)
        ..lambda = true
        ..body = invocation.code,
    );
  }
  return Method(
    (builder) => builder
      ..docs.addAll(docs)
      ..returns = FunctionType(
        (functionType) => functionType
          ..returnType = call.returnType
          ..namedRequiredParameters.addAll(requiredTypes)
          ..namedParameters.addAll(optionalTypes),
      )
      ..type = MethodType.getter
      ..name = method.name
      ..lambda = true
      ..body = Method(
        (closure) => closure
          ..optionalParameters.addAll(targetParameters)
          ..lambda = true
          ..body = invocation.code,
      ).closure.code,
  );
}

/// Whether [argument] can be sent as a query parameter, as a read-only call
/// sends its arguments: it is named, PostgREST does not read the name as a
/// query option or embed path, and it is neither a row, `json` nor an array,
/// which a read-only call sends as a `POST` body.
bool _isQueryParameter(FunctionArgumentDescription argument) {
  final name = argument.name;
  return name.isNotEmpty &&
      !name.contains('.') &&
      !_reservedQueryParameters.contains(name) &&
      argument.rowOf == null &&
      !const {
        ColumnTypeKind.json,
        ColumnTypeKind.unknown,
        ColumnTypeKind.array,
      }.contains(argument.type.typeKind);
}

/// The query parameters PostgREST reads as options of the request rather than
/// as arguments of a function.
const _reservedQueryParameters = {
  'select',
  'columns',
  'on_conflict',
  'order',
  'limit',
  'offset',
  'and',
  'or',
};

/// How the generated method of a function calls `PostgrestRpc`: the type it
/// returns, the `rows` or `value` method it calls with the named converter
/// argument for it, and what the result is in its documentation, empty when
/// the return type says it all.
typedef _FunctionCall = ({
  TypeReference returnType,
  String method,
  (String, Expression) converter,
  String description,
});

/// The [_FunctionCall] of the generated method of [method].
_FunctionCall _functionCall(
  _FunctionMethod method,
  Map<(String, String), _TableNames> tableNames,
  _ResultRowNames? resultRows,
  _SchemaTypeNames schemaTypeNames,
  _DecoderRegistry decoders,
) {
  final json = refer('json');
  final jsonList = json.nullChecked.castTo(_dynamicListType);

  _FunctionCall rows(String rowType, String description) => (
    returnType: _type(
      'PostgrestTypedFilterBuilder',
      arguments: [
        refer(rowType),
        _type('List', arguments: [refer(rowType)]),
      ],
    ),
    method: 'rows',
    converter: ('rowFromJson', refer(rowType).property('new')),
    description: description,
  );

  _FunctionCall value(
    TypeReference type,
    Expression fromJson, [
    String description = '',
  ]) => (
    returnType: _type('PostgrestTypedBuilder', arguments: [type]),
    method: 'value',
    converter: ('fromJson', fromJson),
    description: description,
  );

  final castList = _lambda([
    'json',
  ], jsonList.parenthesized.property('cast').call([]));

  _FunctionCall untyped(bool isSetReturning) => isSetReturning
      ? value(
          _type('List', arguments: [_nullable(_objectType)]),
          castList,
        )
      : value(_nullable(_objectType), _lambda(['json'], json));

  switch (method.overload.result) {
    case FunctionNoResult():
      return value(
        _type('void'),
        Method(
          (closure) => closure
            ..requiredParameters.add(
              Parameter((parameter) => parameter.name = '_'),
            )
            ..body = const Code(''),
        ).closure,
      );
    case FunctionColumnsResult():
      return rows(
        resultRows!.rowType,
        'which returns rows filterable through `${resultRows.namespaceType}`',
      );
    case FunctionTableRowsResult(
      :final schema,
      :final table,
      :final isSetReturning,
    ):
      final names = tableNames[(schema, table)];
      if (names == null) return untyped(isSetReturning);
      final rowType = names.rowType;
      if (isSetReturning) {
        return rows(
          rowType,
          'which returns rows of `${names.displayName}` filterable through '
          '`${names.namespaceType}`',
        );
      }
      return value(
        _nullable(_type(rowType)),
        _lambda(
          ['json'],
          _source([
            'switch (json) { final Map<String, dynamic> row ',
            'when row.values.any((value) => value != null) => ',
            refer(rowType).call([refer('row')]),
            ', _ => null }',
          ]),
        ),
        'which returns a row of `${names.displayName}`, or `null` when it '
        'finds none',
      );
    case FunctionValueResult(:final type, :final isSetReturning):
      final binding = _bindingFor(
        _valueShape(method.function.name, type),
        schemaTypeNames,
      );
      if (binding.kind == ColumnTypeKind.json) return untyped(isSetReturning);
      final dartType = _nullable(binding.type);
      final decoder = decoders.claim(binding);
      Expression decoded(Expression value) => value
          .equalTo(literalNull)
          .conditional(literalNull, refer(decoder!).call([value]));
      if (isSetReturning) {
        return value(
          _type('List', arguments: [dartType]),
          decoder == null
              ? castList
              : _lambda(
                  ['json'],
                  _source([
                    '[for (final element in ',
                    jsonList,
                    ') ',
                    decoded(refer('element')),
                    ']',
                  ]),
                ),
        );
      }
      return value(
        dartType,
        _lambda([
          'json',
        ], decoder == null ? json.castTo(dartType) : decoded(json)),
      );
  }
}

(String, String, (String, String)?) _enumKey(EnumDescription description) =>
    (description.schema, description.name, description.checkedColumn);

/// Adds the extension type of the JSON Schema [object], named after
/// [baseName], to [body], after those of the objects nested in it, and
/// returns its name.
///
/// The type wraps the decoded JSON map, so it is sent as it is, and
/// implements `PostgrestJson`, so it is an operand of the column's filters.
/// [location] names the column, or the property of an enclosing object, in
/// the documentation.
String _addJsonObject(
  List<Spec> body,
  JsonSchemaObject object,
  String baseName,
  String location,
  _TypeNameRegistry typeNames,
  _SchemaTypeNames schemaTypeNames,
) {
  final typeName = typeNames.claim(baseName);
  schemaTypeNames.jsonObjects[object] = typeName;
  final memberNames = _uniqueMemberNames(
    [for (final property in object.properties) property.name],
    reserved: {
      ...typeNames.taken,
      'fromJson',
      'toJson',
      'toString',
      'hashCode',
      'runtimeType',
      'noSuchMethod',
    },
  );

  TypeReference dartType(JsonSchemaType type, String typeBase, String path) =>
      switch (type) {
        JsonSchemaObject() => _type(
          _addJsonObject(
            body,
            type,
            typeBase,
            path,
            typeNames,
            schemaTypeNames,
          ),
        ),
        JsonSchemaArray(:final items) => _type(
          'List',
          arguments: [
            _nullableJsonType(
              dartType(items, '${typeBase}Item', '$path[]'),
              items.isNullable,
            ),
          ],
        ),
        JsonSchemaScalar(kind: JsonSchemaScalarKind.string) => _stringType,
        JsonSchemaScalar(kind: JsonSchemaScalarKind.integer) => _type('int'),
        JsonSchemaScalar(kind: JsonSchemaScalarKind.number) => _type('num'),
        JsonSchemaScalar(kind: JsonSchemaScalarKind.boolean) => _boolType,
        JsonSchemaAny() => _objectType,
      };

  final properties = [
    for (final property in object.properties)
      (
        property: property,
        member: memberNames[property.name]!,
        dartType: dartType(
          property.type,
          '$baseName${pascalCase(property.name)}',
          '$location.${property.name}',
        ),
        isNullable: property.type.isNullable || !property.isRequired,
      ),
  ];

  final type = refer(typeName);
  body.add(
    ExtensionType(
      (extensionType) => extensionType
        ..docs.addAll([
          ..._docs(
            'The JSON Schema of '
            '`${location.replaceAll(_lineTerminators, ' ')}`.',
          ),
          ..._docs(object.description),
        ])
        ..constant = true
        ..name = typeName
        ..primaryConstructorName = 'fromJson'
        ..representationDeclaration = _representation
        ..implements.add(refer('PostgrestJson'))
        ..constructors.add(
          Constructor(
            (constructor) => constructor
              ..factory = true
              ..optionalParameters.addAll([
                for (final (:property, :member, :dartType, isNullable: _)
                    in properties)
                  Parameter(
                    (parameter) => parameter
                      ..named = true
                      ..required = property.isRequired
                      ..type = _nullableJsonType(
                        dartType,
                        !property.isRequired || property.type.isNullable,
                      )
                      ..name = member,
                  ),
              ])
              ..lambda = true
              ..body = type.newInstanceNamed('fromJson', [
                _map([
                  for (final (:property, :member, dartType: _, isNullable: _)
                      in properties)
                    property.isRequired
                        ? _entry(property.name, refer(member))
                        : [_literal(property.name), ': ?', refer(member)],
                ]),
              ]).code,
          ),
        )
        ..methods.addAll([
          for (final (:property, :member, :dartType, :isNullable) in properties)
            _getter(
              member,
              _nullableJsonType(dartType, isNullable),
              _jsonRead(
                property.type,
                dartType,
                refer('_json').index(_literal(property.name)),
                nullable: isNullable,
              ),
              docs: _docs(property.type.description, indent: 2),
            ),
          _toJson('The object as decoded from the response.'),
        ]),
    ),
  );
  return typeName;
}

/// [type], or `Object?` for an `Object`, made nullable when [nullable].
TypeReference _nullableJsonType(TypeReference type, bool nullable) =>
    nullable || (type.symbol == 'Object' && type.types.isEmpty)
    ? _nullable(type)
    : type;

/// The expression reading [value], decoded JSON of the schema [type], as
/// [dartType], which is nullable when [nullable].
Expression _jsonRead(
  JsonSchemaType type,
  TypeReference dartType,
  Expression value, {
  required bool nullable,
  int depth = 1,
}) {
  TypeReference orNull(TypeReference reference) =>
      nullable ? _nullable(reference) : reference;
  switch (type) {
    case JsonSchemaAny():
      return value.castTo(_nullable(_objectType));
    case JsonSchemaScalar(kind: JsonSchemaScalarKind.integer):
      return _member(
        value.castTo(orNull(_type('num'))).parenthesized,
        'toInt',
        nullSafe: nullable,
      ).call([]);
    case JsonSchemaScalar():
      return value.castTo(orNull(dartType));
    case JsonSchemaObject():
      if (!nullable) {
        return dartType.property('fromJson').call([value.castTo(_jsonMapType)]);
      }
      return _source([
        'switch (',
        value,
        ') { null => null, final Object value => ',
        dartType.property('fromJson').call([
          refer('value').castTo(_jsonMapType),
        ]),
        ' }',
      ]);
    case JsonSchemaArray(:final items):
      final elementType = dartType.types.single.type as TypeReference;
      final list = value.castTo(orNull(_dynamicListType)).parenthesized;
      if (items is JsonSchemaObject ||
          items is JsonSchemaArray ||
          items is JsonSchemaScalar &&
              items.kind == JsonSchemaScalarKind.integer) {
        final name = depth == 1 ? 'element' : 'element$depth';
        final element = _jsonRead(
          items,
          items.isNullable ? _nonNullable(elementType) : elementType,
          refer(name),
          nullable: items.isNullable,
          depth: depth + 1,
        );
        return _member(list, 'map', nullSafe: nullable)
            .call([
              _lambda([name], element),
            ])
            .property('toList')
            .call([]);
      }
      return _member(
        list,
        'cast',
        nullSafe: nullable,
      ).call([], {}, [elementType]);
  }
}
