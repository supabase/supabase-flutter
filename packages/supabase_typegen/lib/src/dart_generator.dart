import 'package:collection/collection.dart';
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
    this.dartType,
    this.kind, {
    this.boundKind,
    this.element,
    this.hasNullableElements = false,
    this.isJsonObject = false,
  });

  /// The non-nullable Dart type of the column.
  final String dartType;
  final ColumnTypeKind kind;

  /// The kind of the bounds of a [ColumnTypeKind.range] or
  /// [ColumnTypeKind.multirange] column.
  final ColumnTypeKind? boundKind;

  /// The binding of the elements of a [ColumnTypeKind.array] column.
  final _Binding? element;

  /// Whether the elements of a [ColumnTypeKind.array] column can be `null`.
  final bool hasNullableElements;

  /// Whether [dartType] is a generated JSON Schema object of a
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
  final usesBinaryColumns =
      [
        for (final table in database.tables) ...[
          for (final column in table.columns) _columnShape(column),
          for (final field in table.computedFields) _computedFieldShape(field),
        ],
        for (final function in database.functions) ..._functionShapes(function),
      ].any(
        (shape) =>
            shape.typeKind == ColumnTypeKind.binary ||
            shape.elementTypeKind == ColumnTypeKind.binary,
      );
  final schemasComment = database.schemaNames
      .map((name) => name.replaceAll(_lineTerminators, ' '))
      .join(', ');
  final buffer = StringBuffer();
  final typeNames = _TypeNameRegistry();
  final schemaTypeNames = _SchemaTypeNames();
  final decoders = _DecoderRegistry();
  final omitted = _OmittedSentinel();

  final tables = [
    for (final table in database.tables)
      if (table.columns.isNotEmpty) table,
  ];
  final tableNames = <(String, String), _TableNames>{};
  final claims = [
    for (final table in tables)
      (
        rank: _claimRank(table.schema, table.name),
        claim: () => tableNames[(table.schema, table.name)] = _TableNames.claim(
          table,
          typeNames,
        ),
      ),
    for (final enumDescription in database.enums)
      (
        rank: _claimRank(
          enumDescription.schema,
          enumDescription.name,
          isEnum: true,
          isDerived: enumDescription.checkedColumn != null,
        ),
        claim: () =>
            schemaTypeNames.enums[_enumKey(enumDescription)] = typeNames.claim(
              _typeBaseName(enumDescription.schema, enumDescription.name),
            ),
      ),
  ];
  for (final (:claim, rank: _) in claims.sortedByCompare(
    (entry) => entry.rank,
    (a, b) => a.compareTo(b),
  )) {
    claim();
  }

  for (final enumDescription in database.enums) {
    _writeEnum(
      buffer,
      enumDescription,
      schemaTypeNames.enums[_enumKey(enumDescription)]!,
    );
  }

  for (final table in database.tables) {
    for (final column in table.columns) {
      if (column.jsonSchema case final schema?) {
        _writeJsonObject(
          buffer,
          schema,
          _typeBaseName(table.schema, '${table.name}_${column.name}'),
          '${_displayName(table.schema, table.name)}.${column.name}',
          typeNames,
          schemaTypeNames,
        );
      }
    }
  }

  final tableMembers = {
    for (final table in tables)
      (table.schema, table.name): _TableMembers.claim(
        table,
        typeNames.taken,
      ),
  };
  final relationshipCounts = _relationshipCounts(database);
  final partialRowWriters = <_PartialRowWriter>[];
  for (final table in tables) {
    final writePartialRow = _writeTable(
      buffer,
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
    partialRowWriters.add(writePartialRow);
  }
  final functionsExtension = _writeFunctions(
    buffer,
    database.functions,
    tableNames,
    typeNames,
    schemaTypeNames,
    decoders,
    omitted,
  );
  final partialRowTypes = [
    for (final (index, table) in tables.indexed)
      partialRowWriters[index](
        buffer,
        typeNames.claim('${_typeBaseName(table.schema, table.name)}PartialRow'),
      ),
  ];
  decoders.write(buffer);
  omitted.write(buffer);

  final header = StringBuffer()
    ..writeln(
      '// Generated by supabase_typegen $version from GeneratorMetadata '
      'version ${database.metadataVersion}.',
    )
    ..writeln('// Do not edit by hand.')
    ..writeln('//')
    ..writeln('// Source schemas: $schemasComment');
  if (functionsExtension != null) {
    header
      ..writeln('//')
      ..writeln(
        '// A `show` import of this file has to name the extension holding '
        'the typed',
      )
      ..writeln('// database function calls: $functionsExtension.');
  }
  if (tables.isNotEmpty) {
    final example = tableNames[(tables.first.schema, tables.first.name)]!;
    header
      ..writeln('//')
      ..writeln(
        '// The getters of a partial row are in an extension per table, which '
        'a `show`',
      )
      ..writeln('// import has to name too, such as:')
      ..writeln(
        '// ${partialRowTypes.first} for ${example.namespaceType}.',
      );
  }
  header
    ..writeln()
    ..writeln('// The typed table access API is still experimental.')
    ..writeln('// ignore_for_file: experimental_member_use')
    ..writeln('// ignore_for_file: type=lint')
    ..writeln();
  if (usesBinaryColumns) {
    header
      ..writeln("import 'dart:typed_data';")
      ..writeln();
  }
  header
    ..writeln('import ${_stringLiteral(importUri)};')
    ..writeln()
    ..write(buffer);

  return DartFormatter(
    languageVersion: formatVersion,
  ).format(header.toString());
}

/// The PascalCase base of the type names of a schema object: the object name
/// alone for `public`, prefixed with the schema for any other schema.
String _typeBaseName(String schema, String name) =>
    schema == 'public' ? pascalCase(name) : pascalCase('${schema}_$name');

/// The order in which a table or enum claims its type names, lowest first,
/// so a name goes to the object that naturally owns it, whichever schema
/// objects are generated. An object claiming earlier takes the name from one
/// claiming later, which then gets `\$`.
///
/// Objects of `public` come before those of other schemas, objects with a
/// lowercase name before quoted ones, tables before enums, and check
/// constraint enums, named after their table and column, after all of them.
/// JSON Schema objects claim their names after every rank.
int _claimRank(
  String schema,
  String name, {
  bool isEnum = false,
  bool isDerived = false,
}) =>
    (isDerived ? 8 : 0) +
    (schema == 'public' ? 0 : 4) +
    (_lowercaseName.hasMatch(name) ? 0 : 2) +
    (isEnum ? 1 : 0);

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

void _writeEnum(
  StringBuffer buffer,
  EnumDescription enumDescription,
  String typeName,
) {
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

  _writeDocComment(
    buffer,
    switch (enumDescription.checkedColumn) {
      (final table, final column) =>
        'The values the check constraint of '
            '`${_displayName(enumDescription.schema, table)}.'
            '${column.replaceAll(_lineTerminators, ' ')}` allows.',
      null =>
        'Postgres enum `'
            '${enumDescription.qualifiedName.replaceAll(_lineTerminators, ' ')}'
            '`.',
    },
  );
  buffer.writeln('enum $typeName implements PostgresValue {');
  for (final value in enumDescription.values) {
    buffer.writeln("  ${valueNames[value]}(${_stringLiteral(value)}),");
  }
  _writeDocComment(
    buffer,
    'A label this code does not know, such as one a later migration added. '
    'Sending it throws an [ArgumentError].',
    indent: '  ',
  );
  buffer
    ..writeln('  $unknownName(null);')
    ..writeln()
    ..writeln('  const $typeName(this._wireName);')
    ..writeln()
    ..writeln('  final String? _wireName;')
    ..writeln()
    ..writeln('  /// The value as stored in the database.')
    ..writeln('  ///')
    ..writeln('  /// Throws an [ArgumentError] for [$unknownName].')
    ..writeln('  String get wireName =>')
    ..writeln('      _wireName ??')
    ..writeln('      (throw ArgumentError.value(')
    ..writeln('        this,')
    ..writeln("        'value',")
    ..writeln(
      '        ${_stringLiteral('An unknown $typeName value cannot be sent')},',
    )
    ..writeln('      ));')
    ..writeln()
    ..writeln('  @override\n  String get literal => wireName;')
    ..writeln()
    ..writeln('  /// Parses the database representation of the enum, reading a')
    ..writeln('  /// label this code does not know as [$unknownName].')
    ..writeln('  static $typeName fromWire(String wireName) =>')
    ..writeln('      values.firstWhere(')
    ..writeln('        (value) => value._wireName == wireName,')
    ..writeln('        orElse: () => $unknownName,')
    ..writeln('      );')
    ..writeln()
    ..writeln(
      '  @override\n  String toString() => '
      '_wireName ?? ${_stringLiteral('$typeName.$unknownName')};',
    )
    ..writeln('}')
    ..writeln();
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
    final kind = relationship.isToMany
        ? 'PostgrestToManyRelation'
        : 'PostgrestToOneRelation';
    return _RelationMember(
      baseName: name,
      disambiguatedName: name,
      type: '$kind<${source.rowType}, ${target.rowType}>.computed',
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
  final String type;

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
  final List<String> referencedColumns;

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
          type: 'PostgrestToOneRelation<${source.rowType}, ${target.rowType}>',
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
              '${target.namespaceType}.$column',
          ],
          docLine:
              'The `${target.displayName}` row referenced by '
              '`$columns`.',
        ),
      );
    }
    if (targetKey == (table.schema, table.name)) {
      final sourceName = memberIdentifier(relationship.sourceTable);
      final kind = relationship.isOneToOne
          ? 'PostgrestToOneRelation'
          : 'PostgrestToManyRelation';
      members.add(
        _RelationMember(
          baseName: ambiguous ? '$sourceName$viaColumns' : sourceName,
          disambiguatedName: '$sourceName$viaColumns',
          type: '$kind<${target.rowType}, ${source.rowType}>',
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
              '${source.namespaceType}.$column',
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

/// Writes the extension on a partial row of a table, named [extensionName],
/// and returns the name.
typedef _PartialRowWriter =
    String Function(StringBuffer buffer, String extensionName);

/// Writes the row, value and namespace types of [table] and returns the
/// writer of its partial row extension, whose name is claimed last.
_PartialRowWriter _writeTable(
  StringBuffer buffer,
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

  _writeRow(
    buffer,
    table,
    names.rowType,
    memberNames,
    bindings,
    decoders,
    docLine:
        'A row of the `${names.displayName}` table, as `select()` reads it '
        'with every column.',
  );
  if (insertType != null) {
    _writeValues(
      buffer,
      table,
      insertType,
      memberNames,
      bindings,
      omitted,
      requireRequiredColumns: true,
      docLine:
          'Values for inserting a row into `${names.displayName}`. Columns '
          'that are nullable, identity, or covered by a database default are '
          'optional; a column left out gets its database default, and '
          '`null` inserts SQL NULL. Columns the database always generates '
          'itself are left out entirely.',
    );
  }
  if (updateType != null) {
    _writeValues(
      buffer,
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
    );
  }
  _writeNamespace(
    buffer,
    table,
    names,
    members,
    bindings,
    computedFieldBindings,
    relations,
    relationNames,
    relationAliases,
    decoders,
  );
  return (partialRowBuffer, extensionName) {
    _writePartialRow(
      partialRowBuffer,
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
    return extensionName;
  };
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

void _writeRow(
  StringBuffer buffer,
  TableDescription table,
  String rowType,
  Map<String, String> memberNames,
  Map<String, _Binding> bindings,
  _DecoderRegistry decoders, {
  required String docLine,
}) {
  _writeDocComment(buffer, docLine);
  _writeDocComment(buffer, table.comment);
  buffer
    ..writeln('extension type const $rowType(Map<String, dynamic> _json)')
    ..writeln('    implements Object {');
  for (final column in table.columns) {
    final binding = bindings[column.name]!;
    _writeDocComment(buffer, column.comment, indent: '  ');
    buffer.writeln(
      '  ${_getterType(column, binding)} get ${memberNames[column.name]} => '
      '${_readExpression(column, binding, decoders)};',
    );
  }
  buffer
    ..writeln()
    ..writeln('  /// The row as decoded from the response.')
    ..writeln('  Map<String, dynamic> toJson() => _json;')
    ..writeln('}')
    ..writeln();
}

void _writeValues(
  StringBuffer buffer,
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
  String parameterType(ColumnDescription column) {
    final dartType = bindings[column.name]!.dartType;
    return column.isNullable ? '$dartType?' : dartType;
  }

  final writableColumns = [
    for (final column in table.columns)
      if (!column.isReadOnly) column,
  ];
  final targetName = '_$typeName';
  final redirects = writableColumns.any((column) => !isRequired(column));

  _writeDocComment(buffer, docLine);
  buffer
    ..writeln('extension type const $typeName._(Map<String, dynamic> _json)')
    ..writeln('    implements Object {');
  if (writableColumns.isEmpty) {
    buffer.writeln('  $typeName() : this._({});');
  } else {
    buffer.writeln('  ${redirects ? 'factory ' : ''}$typeName({');
    for (final column in writableColumns) {
      final name = memberNames[column.name]!;
      final required = isRequired(column) ? 'required ' : '';
      buffer.writeln('    $required${parameterType(column)} $name,');
    }
    if (redirects) {
      buffer.writeln('  }) = $targetName;');
    } else {
      buffer.writeln('  }) : this._({');
      for (final column in writableColumns) {
        final name = memberNames[column.name]!;
        final value = _writeExpression(
          name,
          bindings[column.name]!,
          nullable: false,
        );
        buffer.writeln('         ${_stringLiteral(column.name)}: $value,');
      }
      buffer.writeln('       });');
    }
  }
  buffer.writeln();
  if (writableColumns.isEmpty) {
    _writeDocComment(
      buffer,
      'Returns this value, which has no columns to replace.',
      indent: '  ',
    );
    buffer.writeln('  $typeName copyWith() => this;');
  } else {
    _writeCopyWith(
      buffer,
      typeName,
      writableColumns,
      memberNames,
      bindings,
      omitted,
      parameterType: parameterType,
    );
  }
  buffer.writeln();
  _writeDocComment(
    buffer,
    'The values as they are sent, in a map that cannot be changed. Compare '
    'two values through this map with deep equality, since `==` compares map '
    'identity.',
    indent: '  ',
  );
  buffer
    ..writeln('  Map<String, dynamic> toJson() => Map.unmodifiable(_json);')
    ..writeln('}')
    ..writeln();
  if (!redirects) return;

  buffer
    ..writeln(
      'extension type const $targetName._(Map<String, dynamic> _json)',
    )
    ..writeln('    implements $typeName {')
    ..writeln('  $targetName({');
  for (final column in writableColumns) {
    final name = memberNames[column.name]!;
    if (isRequired(column)) {
      buffer.writeln('    required ${parameterType(column)} $name,');
    } else {
      final type = column.isNullable ? 'Object?' : 'Object';
      buffer.writeln('    ${omitted.parameter(type, name)},');
    }
  }
  buffer.writeln('  }) : _json = {');
  for (final column in writableColumns) {
    final binding = bindings[column.name]!;
    final name = memberNames[column.name]!;
    final key = _stringLiteral(column.name);
    if (isRequired(column)) {
      final value = _writeExpression(name, binding, nullable: false);
      buffer.writeln('         $key: $value,');
    } else {
      final value = _writeExpression(
        name,
        binding,
        nullable: column.isNullable,
        cast: true,
      );
      buffer.writeln('         if (${omitted.isSet(name)}) $key: $value,');
    }
  }
  buffer
    ..writeln('       };')
    ..writeln('}')
    ..writeln();
}

/// Writes `copyWith` as a getter returning a function, so that its parameters
/// can default to the sentinel that tells a column left out apart from one
/// passed as null, which a method of an extension type cannot do.
void _writeCopyWith(
  StringBuffer buffer,
  String typeName,
  List<ColumnDescription> writableColumns,
  Map<String, String> memberNames,
  Map<String, _Binding> bindings,
  _OmittedSentinel omitted, {
  required String Function(ColumnDescription column) parameterType,
}) {
  final writesNull = writableColumns.any((column) => column.isNullable);
  _writeDocComment(
    buffer,
    'Returns a copy with the given columns replaced. A column left out keeps '
    'its current value${writesNull ? ', and `null` writes SQL NULL' : ''}.',
    indent: '  ',
  );
  final types = [
    for (final column in writableColumns)
      '${parameterType(column)} ${memberNames[column.name]}',
  ];
  final parameters = [
    for (final column in writableColumns)
      omitted.parameter(
        column.isNullable ? 'Object?' : 'Object',
        memberNames[column.name]!,
      ),
  ];
  buffer
    ..writeln('  $typeName Function({${types.join(', ')}}) get copyWith =>')
    ..writeln('      ({${parameters.join(', ')}}) => $typeName._({')
    ..writeln('        ..._json,');
  for (final column in writableColumns) {
    final name = memberNames[column.name]!;
    final value = _writeExpression(
      name,
      bindings[column.name]!,
      nullable: column.isNullable,
      cast: true,
    );
    buffer.writeln(
      '        if (${omitted.isSet(name)}) '
      '${_stringLiteral(column.name)}: $value,',
    );
  }
  buffer.writeln('      });');
}

void _writeNamespace(
  StringBuffer buffer,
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
  _writeDocComment(buffer, 'Typed access to the `${names.displayName}` table.');
  buffer
    ..writeln('class $namespaceType {')
    ..writeln('  const $namespaceType._();')
    ..writeln()
    ..writeln('  /// Table definition for [PostgrestClient.table].')
    ..writeln(
      '  static const table = PostgrestTable<$rowType, '
      '${insertType ?? 'Never'}, ${updateType ?? 'Never'}>(',
    )
    ..writeln('    ${_stringLiteral(table.name)},')
    ..writeln('    $rowType.new,')
    ..writeln('    schema: ${_stringLiteral(table.schema)},')
    ..writeln('    primaryKey: [${primaryKey.join(', ')}],');
  if (relations.isNotEmpty) {
    buffer.writeln('    relations: [${relationNames.join(', ')}],');
  }
  if (table.computedFields.isNotEmpty) {
    final fields = [
      for (final field in table.computedFields)
        computedFieldMembers[field.name],
    ];
    buffer.writeln('    computedFields: [${fields.join(', ')}],');
  }
  buffer
    ..writeln('  );')
    ..writeln();
  _writeColumnTokens(
    buffer,
    table.columns,
    rowType,
    columnMembers,
    bindings,
    decoders,
  );
  for (final field in table.computedFields) {
    final binding = computedFieldBindings[field.name]!;
    final decoder = decoders.claim(binding);
    final arguments = decoder == null ? '' : ', fromJson: $decoder';
    buffer.writeln();
    _writeDocComment(
      buffer,
      'The `${field.name}` computed field, selected by name; `select()` '
      'leaves it out.',
      indent: '  ',
    );
    final fieldType = field.typeKind == ColumnTypeKind.json
        ? 'PostgrestJsonComputedField<$rowType>'
        : 'PostgrestComputedField<$rowType, ${binding.dartType}>';
    buffer.writeln(
      '  static const ${computedFieldMembers[field.name]} = '
      '$fieldType(${_stringLiteral(field.name)}$arguments);',
    );
  }
  for (final (index, relation) in relations.indexed) {
    buffer.writeln();
    _writeDocComment(buffer, relation.docLine, indent: '  ');
    buffer
      ..writeln(
        '  static const ${relationNames[index]} = ${relation.type}(',
      )
      ..writeln('    ${_stringLiteral(relation.embedName)},');
    if (!relation.isComputed) {
      buffer.writeln('    columns: [${relation.columns.join(', ')}],');
    }
    buffer.writeln(
      '    referencedTable: ${_stringLiteral(relation.referencedTable)},',
    );
    if (!relation.isComputed) {
      buffer.writeln(
        '    referencedColumns: [${relation.referencedColumns.join(', ')}],',
      );
    }
    if (relationAliases[index] case final alias?) {
      buffer.writeln('    alias: ${_stringLiteral(alias)},');
    }
    buffer.writeln('  );');
  }
  buffer
    ..writeln('}')
    ..writeln();
}

/// Writes the extension on a partial row of [table] with a getter per column,
/// computed field and relation, each reading its entry of the namespace
/// class.
///
/// The column getters take the names of the row getters, and the computed
/// field and relation getters are named like the namespace constants would
/// be next to them, unless a member of `PostgrestPartialRow` has the name.
void _writePartialRow(
  StringBuffer buffer,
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
  _writeDocComment(
    buffer,
    'The values of a partial row of `${names.displayName}`, as `selectOnly` '
    'returns it. A getter throws a [StateError] when the `select` list did '
    'not ask for its entry.',
  );
  buffer.writeln(
    'extension $extensionName on PostgrestPartialRow<$rowType> {',
  );
  for (final column in table.columns) {
    final binding = bindings[column.name]!;
    final entry = '$namespaceType.${members.columnMembers[column.name]}';
    final name = _claimName(used, members.rowMembers[column.name]!);
    final type = _getterType(column, binding);
    final body = binding.isJsonObject
        ? 'read($entry) as $type'
        : 'read($entry)';
    _writeDocComment(buffer, column.comment, indent: '  ');
    buffer.writeln('  $type get $name => $body;');
  }
  final computedFieldNames = _uniqueMemberNames(
    [for (final field in table.computedFields) field.name],
    reserved: used,
  );
  used.addAll(computedFieldNames.values);
  for (final field in table.computedFields) {
    final binding = computedFieldBindings[field.name]!;
    final type = field.typeKind == ColumnTypeKind.json
        ? 'PostgrestJson?'
        : '${binding.dartType}?';
    buffer.writeln(
      '  $type get ${computedFieldNames[field.name]} => '
      'read($namespaceType.${members.computedFieldMembers[field.name]});',
    );
  }
  final relationGetters = _relationNames(used, relations);
  for (final (index, relation) in relations.indexed) {
    final target = 'PostgrestPartialRow<${relation.targetRowType}>';
    final type = relation.isToMany ? 'List<$target>' : '$target?';
    _writeDocComment(buffer, relation.docLine, indent: '  ');
    buffer.writeln(
      '  $type get ${relationGetters[index]} => '
      'read($namespaceType.${relationMembers[index]});',
    );
  }
  buffer
    ..writeln('}')
    ..writeln();
}

/// Writes a column token constant of the row type [rowType] for each of
/// [columns].
void _writeColumnTokens(
  StringBuffer buffer,
  List<ColumnDescription> columns,
  String rowType,
  Map<String, String> columnMembers,
  Map<String, _Binding> bindings,
  _DecoderRegistry decoders,
) {
  for (final column in columns) {
    final binding = bindings[column.name]!;
    final columnType = switch ((binding.kind, column.isNullable)) {
      (ColumnTypeKind.vector, true) =>
        'PostgrestNullableVectorColumn<$rowType>',
      (ColumnTypeKind.vector, false) => 'PostgrestVectorColumn<$rowType>',
      (ColumnTypeKind.integerVector, true) =>
        'PostgrestNullableIntegerVectorColumn<$rowType>',
      (ColumnTypeKind.integerVector, false) =>
        'PostgrestIntegerVectorColumn<$rowType>',
      _ when column.typeKind == ColumnTypeKind.json =>
        column.isNullable
            ? 'PostgrestNullableJsonColumn<$rowType>'
            : 'PostgrestJsonColumn<$rowType>',
      (_, true) => 'PostgrestNullableColumn<$rowType, ${binding.dartType}>',
      (_, false) => 'PostgrestColumn<$rowType, ${binding.dartType}>',
    };
    final decoder =
        binding.kind == ColumnTypeKind.vector ||
            binding.kind == ColumnTypeKind.integerVector ||
            binding.kind == ColumnTypeKind.json
        ? null
        : decoders.claim(binding);
    final arguments = decoder == null ? '' : ', fromJson: $decoder';
    buffer.writeln(
      '  static const ${columnMembers[column.name]} = '
      '$columnType(${_stringLiteral(column.name)}$arguments);',
    );
  }
}

/// The private top-level functions the column tokens decode their values
/// with, one per Dart type that differs from its JSON representation, shared
/// by every column of that type.
class _DecoderRegistry {
  /// The decoder name by the type it produces and the body producing it.
  final Map<(String, String), String> _names = {};
  final Set<String> _claimed = {};

  /// The name of the decoder for [binding], or `null` when the decoded JSON
  /// is the value and the column token needs none.
  String? claim(_Binding binding) {
    final body = _decoderBody(binding, 'json', this);
    if (body == null) return null;
    return _names.putIfAbsent(
      (binding.dartType, body),
      () => _claimName(_claimed, _decoderName(binding)),
    );
  }

  /// Writes the decoders claimed so far, sorted by name.
  void write(StringBuffer buffer) {
    final entries = _names.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    for (final MapEntry(key: (type, body), value: name) in entries) {
      buffer
        ..writeln('$type $name(Object? json) => $body;')
        ..writeln();
    }
  }
}

/// The sentinel default of the parameters a caller may leave out, which
/// tells a parameter left out apart from one passed as `null`. Its class is
/// written once, and only when a parameter uses it.
class _OmittedSentinel {
  bool _used = false;

  /// The declaration of the optional named parameter [name] of [type].
  String parameter(String type, String name) {
    _used = true;
    return '$type $name = const _Omitted()';
  }

  /// The condition under which the caller passed the parameter [name].
  String isSet(String name) => '$name is! _Omitted';

  void write(StringBuffer buffer) {
    if (!_used) return;
    buffer
      ..writeln('/// The default of a parameter the caller left out.')
      ..writeln('final class _Omitted {')
      ..writeln('  const _Omitted();')
      ..writeln('}')
      ..writeln();
  }
}

/// `_dateTimeFromJson` for `DateTime`, `_intListFromJson` for `List<int>`
/// and `_postgresRangeOfIntFromJson` for `PostgresRange<int>`.
String _decoderName(_Binding binding) {
  var words = binding.dartType.replaceAllMapped(
    RegExp(r'([\w$]+)\?'),
    (match) => 'Nullable${_capitalized(match[1]!)}',
  );
  final argument = RegExp(r'<([^<>]+)>');
  while (argument.hasMatch(words)) {
    words = words.replaceAllMapped(
      argument,
      (match) => 'Of${_capitalized(match[1]!)}',
    );
  }
  words = words.replaceAll(RegExp(r'\W'), '');
  final base = words.startsWith('ListOf')
      ? '${words.substring('ListOf'.length)}List'
      : words;
  if (base.isEmpty) return '_fromJson';
  return '_${base[0].toLowerCase()}${base.substring(1)}FromJson';
}

String _capitalized(String word) =>
    '${word[0].toUpperCase()}${word.substring(1)}';

/// The expression converting [json], one decoded present JSON value bound to
/// [binding], into its Dart type, or `null` when the decoded value is used
/// as it is and the column token needs no decoder.
String? _decoderBody(
  _Binding binding,
  String json,
  _DecoderRegistry decoders,
) {
  if (binding.kind == ColumnTypeKind.floating) {
    return 'switch ($json) { final num number => number.toDouble(), '
        'final other => double.parse(other as String) }';
  }
  if (binding.kind == ColumnTypeKind.numeric) {
    return 'switch ($json) { final num number => number, '
        'final other => num.parse(other as String) }';
  }
  if (binding.kind == ColumnTypeKind.array) {
    return _arrayRead(binding, '($json as List<dynamic>)', decoders);
  }
  return _readConversion(binding, json, decoders);
}

/// What decides the Dart type of a value: the type kinds and enum of a
/// column or a computed field, with its [name] for error messages.
typedef _TypeShape = ({
  String name,
  ColumnTypeKind typeKind,
  ColumnTypeKind? elementTypeKind,
  ColumnTypeKind? boundTypeKind,
  EnumDescription? enumType,
  JsonSchemaObject? jsonSchema,
  bool hasNullableElements,
});

_TypeShape _columnShape(ColumnDescription column) => (
  name: column.name,
  typeKind: column.typeKind,
  elementTypeKind: column.elementTypeKind,
  boundTypeKind: column.boundTypeKind,
  enumType: column.enumType,
  jsonSchema: column.jsonSchema,
  hasNullableElements: column.hasNullableElements,
);

_TypeShape _computedFieldShape(ComputedFieldDescription field) => (
  name: field.name,
  typeKind: field.typeKind,
  elementTypeKind: field.elementTypeKind,
  boundTypeKind: field.boundTypeKind,
  enumType: field.enumType,
  jsonSchema: null,
  hasNullableElements: true,
);

_Binding _bindingFor(
  _TypeShape shape,
  _SchemaTypeNames schemaTypeNames,
) {
  if (shape.typeKind == ColumnTypeKind.array) {
    final element = _elementBindingFor(shape, schemaTypeNames);
    final elementType = shape.hasNullableElements
        ? '${element.dartType}?'
        : element.dartType;
    return _Binding(
      'List<$elementType>',
      ColumnTypeKind.array,
      element: element,
      hasNullableElements: shape.hasNullableElements,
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
    _enumTypeName(shape, schemaTypeNames),
    ColumnTypeKind.enumType,
  ),
  ColumnTypeKind.integer => const _Binding('int', ColumnTypeKind.integer),
  ColumnTypeKind.integerString => const _Binding(
    'int',
    ColumnTypeKind.integerString,
  ),
  ColumnTypeKind.bigInteger => const _Binding(
    'BigInt',
    ColumnTypeKind.bigInteger,
  ),
  ColumnTypeKind.floating => const _Binding('double', ColumnTypeKind.floating),
  ColumnTypeKind.numeric => const _Binding('num', ColumnTypeKind.numeric),
  ColumnTypeKind.boolean => const _Binding('bool', ColumnTypeKind.boolean),
  ColumnTypeKind.date => const _Binding('PostgresDate', ColumnTypeKind.date),
  ColumnTypeKind.time => const _Binding('PostgresTime', ColumnTypeKind.time),
  ColumnTypeKind.interval => const _Binding(
    'PostgresInterval',
    ColumnTypeKind.interval,
  ),
  ColumnTypeKind.logSequenceNumber => const _Binding(
    'PostgresLogSequenceNumber',
    ColumnTypeKind.logSequenceNumber,
  ),
  ColumnTypeKind.macAddress => const _Binding(
    'PostgresMacAddress',
    ColumnTypeKind.macAddress,
  ),
  ColumnTypeKind.networkAddress => const _Binding(
    'PostgresNetworkAddress',
    ColumnTypeKind.networkAddress,
  ),
  ColumnTypeKind.point => const _Binding('PostgresPoint', ColumnTypeKind.point),
  ColumnTypeKind.line => const _Binding('PostgresLine', ColumnTypeKind.line),
  ColumnTypeKind.lineSegment => const _Binding(
    'PostgresLineSegment',
    ColumnTypeKind.lineSegment,
  ),
  ColumnTypeKind.box => const _Binding('PostgresBox', ColumnTypeKind.box),
  ColumnTypeKind.path => const _Binding('PostgresPath', ColumnTypeKind.path),
  ColumnTypeKind.polygon => const _Binding(
    'PostgresPolygon',
    ColumnTypeKind.polygon,
  ),
  ColumnTypeKind.circle => const _Binding(
    'PostgresCircle',
    ColumnTypeKind.circle,
  ),
  ColumnTypeKind.timestamp => const _Binding(
    'DateTime',
    ColumnTypeKind.timestamp,
  ),
  ColumnTypeKind.timestampWithTimeZone => const _Binding(
    'DateTime',
    ColumnTypeKind.timestampWithTimeZone,
  ),
  ColumnTypeKind.text => const _Binding('String', ColumnTypeKind.text),
  ColumnTypeKind.binary => const _Binding('Uint8List', ColumnTypeKind.binary),
  ColumnTypeKind.vector => const _Binding(
    'List<double>',
    ColumnTypeKind.vector,
  ),
  ColumnTypeKind.integerVector => const _Binding(
    'List<int>',
    ColumnTypeKind.integerVector,
  ),
  ColumnTypeKind.range => _Binding(
    'PostgresRange<${_boundDartType(shape.boundTypeKind)}>',
    ColumnTypeKind.range,
    boundKind: shape.boundTypeKind,
  ),
  ColumnTypeKind.multirange => _Binding(
    'PostgresMultirange<${_boundDartType(shape.boundTypeKind)}>',
    ColumnTypeKind.multirange,
    boundKind: shape.boundTypeKind,
  ),
  ColumnTypeKind.json when shape.jsonSchema != null => _Binding(
    schemaTypeNames.jsonObjects[shape.jsonSchema]!,
    ColumnTypeKind.json,
    isJsonObject: true,
  ),
  ColumnTypeKind.json ||
  ColumnTypeKind.array ||
  ColumnTypeKind.unknown => const _Binding('Object', ColumnTypeKind.json),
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
  ColumnTypeKind.vector => const _Binding('String', ColumnTypeKind.text),
  ColumnTypeKind.integerVector ||
  null => const _Binding('Object', ColumnTypeKind.json),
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

String _boundDartType(ColumnTypeKind? boundTypeKind) => switch (boundTypeKind) {
  ColumnTypeKind.integer => 'int',
  ColumnTypeKind.numeric => 'num',
  ColumnTypeKind.date => 'PostgresDate',
  ColumnTypeKind.timestamp ||
  ColumnTypeKind.timestampWithTimeZone => 'DateTime',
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
  null => 'String',
};

/// The function that reads one bound of a range literal.
String _boundParser(ColumnTypeKind? boundTypeKind) => switch (boundTypeKind) {
  ColumnTypeKind.integer ||
  ColumnTypeKind.numeric ||
  ColumnTypeKind.date => '${_boundDartType(boundTypeKind)}.parse',
  ColumnTypeKind.timestamp ||
  ColumnTypeKind.timestampWithTimeZone => 'postgresTimestamp.decode',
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
  null => '(bound) => bound',
};

/// Whether [column] is a `json` or `jsonb` column without a JSON Schema,
/// read as a `PostgrestJson`.
bool _isPlainJson(ColumnDescription column, _Binding binding) =>
    column.typeKind == ColumnTypeKind.json && !binding.isJsonObject;

String _getterType(ColumnDescription column, _Binding binding) {
  if (_isPlainJson(column, binding)) return 'PostgrestJson?';
  if (binding.kind == ColumnTypeKind.json && !binding.isJsonObject) {
    return 'Object?';
  }
  return column.isNullable ? '${binding.dartType}?' : binding.dartType;
}

String _readExpression(
  ColumnDescription column,
  _Binding binding,
  _DecoderRegistry decoders,
) {
  final access = "_json[${_stringLiteral(column.name)}]";
  final suffix = column.isNullable ? '?' : '';
  if (_isPlainJson(column, binding)) {
    return 'switch ($access) { null => null, '
        'final Object value => PostgrestJson(value) }';
  }
  if (binding.kind == ColumnTypeKind.json && !binding.isJsonObject) {
    return '$access as Object?';
  }
  if (binding.kind == ColumnTypeKind.array) {
    return _arrayRead(
      binding,
      '($access as List<dynamic>$suffix)$suffix',
      decoders,
    );
  }
  final conversion = _readConversion(
    binding,
    column.isNullable ? 'value' : access,
    decoders,
  );
  if (conversion == null) return '$access as ${binding.dartType}$suffix';
  if (!column.isNullable) return conversion;
  return 'switch ($access) { null => null, final Object value => '
      '$conversion }';
}

/// The expression converting [list], the decoded JSON list of the array
/// bound to [binding], into its Dart type.
String _arrayRead(_Binding binding, String list, _DecoderRegistry decoders) {
  final conversion = _readConversion(binding.element!, 'element', decoders);
  if (conversion == null) return '$list.cast()';
  final element = binding.hasNullableElements
      ? 'element == null ? null : $conversion'
      : conversion;
  return '$list.map((element) => $element).toList()';
}

/// The expression converting [value], one decoded JSON value bound to
/// [binding], into its Dart type, or `null` when the decoded value is used
/// as it is.
String? _readConversion(
  _Binding binding,
  String value,
  _DecoderRegistry decoders,
) => switch (binding.kind) {
  ColumnTypeKind.json when binding.isJsonObject =>
    '${binding.dartType}.fromJson($value as Map<String, dynamic>)',
  ColumnTypeKind.floating ||
  ColumnTypeKind.numeric => '${decoders.claim(binding)}($value)',
  ColumnTypeKind.integerString => 'int.parse($value as String)',
  ColumnTypeKind.bigInteger => 'BigInt.parse($value as String)',
  ColumnTypeKind.timestamp || ColumnTypeKind.timestampWithTimeZone =>
    'postgresTimestamp.decode($value as String)',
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
  ColumnTypeKind.circle => '${binding.dartType}.parse($value as String)',
  ColumnTypeKind.enumType => '${binding.dartType}.fromWire($value as String)',
  ColumnTypeKind.binary => 'postgresBytea.decode($value as String)',
  ColumnTypeKind.vector => 'postgresVector.decode($value as String)',
  ColumnTypeKind.integerVector =>
    '[for (final element in $value as List<dynamic>) '
        'switch (element) { final int number => number, '
        '_ => int.parse(element as String) }]',
  ColumnTypeKind.range =>
    'PostgresRange.parse($value as String, '
        '${_boundParser(binding.boundKind)})',
  ColumnTypeKind.multirange =>
    'PostgresMultirange.parse($value as String, '
        '${_boundParser(binding.boundKind)})',
  ColumnTypeKind.integer ||
  ColumnTypeKind.boolean ||
  ColumnTypeKind.text ||
  ColumnTypeKind.array ||
  ColumnTypeKind.json ||
  ColumnTypeKind.unknown => null,
};

/// The expression rendering [parameterName], bound to [binding], for the
/// wire. With [cast], the parameter is declared as `Object` or `Object?`: a
/// value sent as it is needs no cast, and any other is cast to the type of
/// [binding] first, a list to `List<Object?>` with its elements cast lazily.
String _writeExpression(
  String parameterName,
  _Binding binding, {
  required bool nullable,
  bool cast = false,
}) {
  final dartType = binding.dartType;
  final chained = _writeConversion(binding, 'value')?.chained;
  if (chained == null) return parameterName;
  final listElement = cast && dartType.startsWith('List<')
      ? dartType.substring('List<'.length, dartType.length - 1)
      : null;
  final elementCast = listElement == null
      ? ''
      : chained
      ? '.cast<$listElement>()'
      : '.cast()';
  final rendering = _writeConversion(binding, 'value$elementCast')!;
  final castType = listElement == null ? dartType : 'List<Object?>';
  final scrutinee = cast && dartType != 'Object'
      ? '$parameterName as $castType${nullable ? '?' : ''}'
      : parameterName;
  final receiver = scrutinee == parameterName ? scrutinee : '($scrutinee)';
  if (!nullable) {
    return _writeConversion(binding, '$receiver$elementCast')!.expression;
  }
  final expression = rendering.expression;
  if (chained) {
    final members = expression.substring('value$elementCast'.length);
    return '$receiver?$elementCast$members';
  }
  return 'switch ($scrutinee) { null => null, final value => $expression }';
}

/// A rendering of a Dart value for the wire, see [_writeConversion]: the
/// [expression], and whether it is a member chain on the value, which a
/// nullable value reaches through `?.` instead of a null switch.
typedef _Rendering = ({String expression, bool chained});

/// How a Dart [value] bound to [binding] is rendered into what the column
/// takes on the wire, or `null` when the value is sent as it is.
_Rendering? _writeConversion(_Binding binding, String value) {
  _Rendering chain(String members) => (
    expression: '$value$members',
    chained: true,
  );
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
    ColumnTypeKind.circle => chain('.literal'),
    ColumnTypeKind.timestamp => (
      expression: 'postgresTimestamp.encode($value)',
      chained: false,
    ),
    ColumnTypeKind.timestampWithTimeZone => (
      expression: 'postgresTimestamp.encode($value.toUtc())',
      chained: false,
    ),
    ColumnTypeKind.enumType => chain('.wireName'),
    ColumnTypeKind.bigInteger => chain('.toString()'),
    ColumnTypeKind.integerVector => chain(".join(' ')"),
    ColumnTypeKind.binary => (
      expression: 'postgresBytea.encode($value)',
      chained: false,
    ),
    ColumnTypeKind.vector => (
      expression: 'postgresVector.encode($value)',
      chained: false,
    ),
    ColumnTypeKind.range ||
    ColumnTypeKind.multirange => switch (binding.boundKind) {
      ColumnTypeKind.timestamp => chain('.render(postgresTimestamp.encode)'),
      ColumnTypeKind.timestampWithTimeZone => chain(
        '.render((bound) => postgresTimestamp.encode(bound.toUtc()))',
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
      null => chain('.literal'),
    },
    ColumnTypeKind.array => switch (_writeConversion(
      binding.element!,
      'element',
    )) {
      null => null,
      (chained: true, expression: _) when binding.hasNullableElements => chain(
        '.map((element) => '
        '${_writeConversion(binding.element!, 'element?')!.expression})'
        '.toList()',
      ),
      (:final expression, chained: _) when binding.hasNullableElements => chain(
        '.map((element) => element == null ? null : $expression).toList()',
      ),
      (:final expression, chained: _) => chain(
        '.map((element) => $expression).toList()',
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

void _writeDocComment(
  StringBuffer buffer,
  String? comment, {
  String indent = '',
}) {
  if (comment == null) return;
  final width = 80 - indent.length - '/// '.length;
  for (final line in comment.trim().split(_lineTerminators)) {
    for (final wrapped in _wrap(line.trim(), width)) {
      buffer.writeln('$indent/// $wrapped');
    }
  }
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

String _stringLiteral(String value) {
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t')
      .replaceAll('\u2028', r'\u{2028}')
      .replaceAll('\u2029', r'\u{2029}');
  return "'$escaped'";
}

_TypeShape _valueShape(
  String name,
  ValueTypeDescription type, {
  required bool isResult,
}) => (
  name: name,
  typeKind: type.typeKind,
  elementTypeKind: type.elementTypeKind,
  boundTypeKind: type.boundTypeKind,
  enumType: type.enumType,
  jsonSchema: null,
  hasNullableElements: isResult,
);

/// The shapes of every argument and result type of [function].
Iterable<_TypeShape> _functionShapes(FunctionDescription function) sync* {
  for (final overload in function.overloads) {
    for (final argument in overload.arguments) {
      yield _valueShape(argument.name, argument.type, isResult: false);
    }
    switch (overload.result) {
      case FunctionValueResult(:final type):
        yield _valueShape(function.name, type, isResult: true);
      case FunctionColumnsResult(:final columns):
        yield* columns.map(_columnShape);
      case FunctionNoResult() || FunctionTableRowsResult():
        break;
    }
  }
}

/// The members of [PostgrestRpc] a generated method may not be named like,
/// since an instance member wins over an extension member, and the names the
/// generated method bodies refer to.
const _reservedRpcMembers = {'call', 'rows', 'value', 'withExecutor'};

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
  final used = {..._reservedRpcMembers, ...reserved};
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

/// Writes the typed calls of [functions] and returns the name of the
/// extension holding them, or `null` when it holds no method.
String? _writeFunctions(
  StringBuffer buffer,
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
    _writeResultRows(
      buffer,
      method,
      names,
      schemaTypeNames,
      decoders,
    );
  }

  final extensionName = typeNames.claim('DatabaseFunctions');
  _writeDocComment(
    buffer,
    'Typed calls of the database functions, `client.rpc.functionName(…)`.',
  );
  for (final (function, overload, reason) in unsupported) {
    final signature = overload.arguments
        .map(
          (argument) => argument.name.isEmpty
              ? argument.type.postgresFormat
              : '${argument.name} ${argument.type.postgresFormat}',
        )
        .join(', ');
    buffer.writeln('///');
    _writeDocComment(
      buffer,
      '`${_displayName(function.schema, function.name)}($signature)` has no '
              'method: $reason'
          .replaceAll(_lineTerminators, ' '),
    );
  }
  buffer.writeln('extension $extensionName on PostgrestRpc {');
  for (final (index, method) in methods.indexed) {
    if (index > 0) buffer.writeln();
    _writeFunctionMethod(
      buffer,
      method,
      tableNames,
      typeNames.taken,
      resultRows[method],
      schemaTypeNames,
      decoders,
      omitted,
    );
  }
  buffer
    ..writeln('}')
    ..writeln();
  return methods.isEmpty ? null : extensionName;
}

/// Writes the row type and the column tokens of the rows the
/// `RETURNS TABLE` function of [method] returns.
void _writeResultRows(
  StringBuffer buffer,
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
  _writeRow(
    buffer,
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
  );
  _writeDocComment(
    buffer,
    'Column tokens of the rows the `$displayName` function returns, for '
    'filtering and ordering them.',
  );
  buffer
    ..writeln('class ${names.namespaceType} {')
    ..writeln('  const ${names.namespaceType}._();')
    ..writeln();
  _writeColumnTokens(
    buffer,
    columns,
    names.rowType,
    names.columnMembers,
    bindings,
    decoders,
  );
  buffer
    ..writeln('}')
    ..writeln();
}

void _writeFunctionMethod(
  StringBuffer buffer,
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
    reserved: {
      ...typeNames,
      ..._reservedRpcMembers,
      ..._codecs,
      if (takesGet) 'get',
    },
  );

  String? rowTypeOf(FunctionArgumentDescription argument) =>
      switch (argument.rowOf) {
        final relation? => tableNames[relation]?.rowType,
        null => null,
      };

  final requiredParameters = <String>[];
  final optionalParameters = <String>[];
  final targetParameters = <String>[];
  final entries = <String>[];
  String? body;
  for (final argument in arguments) {
    final rowType = rowTypeOf(argument);
    final binding = _bindingFor(
      _valueShape(argument.name, argument.type, isResult: false),
      schemaTypeNames,
    );
    final dartType =
        rowType ??
        (binding.kind == ColumnTypeKind.json ? 'Object' : binding.dartType);
    if (argument.name == '') {
      requiredParameters.add('Object? body');
      body = 'body';
      continue;
    }
    final name = parameterNames[argument.name]!;
    final key = _stringLiteral(argument.name);
    if (argument.hasDefault) {
      optionalParameters.add('$dartType? $name');
      targetParameters.add(omitted.parameter('Object?', name));
      final value = rowType == null
          ? _writeExpression(name, binding, nullable: true, cast: true)
          : '($name as $rowType?)?.toJson()';
      entries.add('if (${omitted.isSet(name)}) $key: $value');
    } else {
      requiredParameters.add('required $dartType $name');
      targetParameters.add('required $dartType $name');
      final value = rowType == null
          ? _writeExpression(name, binding, nullable: false)
          : '$name.toJson()';
      entries.add('$key: $value');
    }
  }
  final redirects = optionalParameters.isNotEmpty;
  final parameters = [
    ...requiredParameters,
    ...optionalParameters,
    if (takesGet) redirects ? 'bool get' : 'bool get = false',
  ];
  if (takesGet) targetParameters.add('bool get = false');
  final unnamed = arguments.isNotEmpty && arguments.first.name == '';
  String parameterListOf(List<String> declarations) => declarations.isEmpty
      ? ''
      : unnamed
      ? declarations.single
      : '{${declarations.join(', ')}}';
  final parameterList = parameterListOf(parameters);
  final argumentsValue =
      body ?? (entries.isEmpty ? null : '{${entries.join(', ')}}');

  final call = _functionCall(
    method,
    tableNames,
    resultRows,
    schemaTypeNames,
    decoders,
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
  _writeDocComment(
    buffer,
    'Calls the `$displayName` function'
    '${call.description.isEmpty ? '' : ', ${call.description}'}.'
    '$getDocumentation',
    indent: '  ',
  );
  if (!redirects) {
    buffer.writeln('  ${call.returnType} ${method.name}($parameterList) =>');
  } else {
    buffer
      ..writeln(
        '  ${call.returnType} Function($parameterList) get ${method.name} =>',
      )
      ..writeln('      (${parameterListOf(targetParameters)}) =>');
  }
  buffer
    ..writeln('      ${call.method}(')
    ..writeln('        ${_stringLiteral(function.name)},');
  if (argumentsValue != null) {
    buffer.writeln('        arguments: $argumentsValue,');
  }
  buffer
    ..writeln('        ${call.converter},')
    ..writeln('        schema: ${_stringLiteral(function.schema)},');
  if (takesGet) {
    buffer.writeln('        get: get,');
  }
  buffer.writeln('      );');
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
/// returns, the `rows` or `value` method it calls with the converter argument
/// for it, and what the result is in its documentation, empty when the
/// return type says it all.
typedef _FunctionCall = ({
  String returnType,
  String method,
  String converter,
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
  _FunctionCall rows(String rowType, String description) => (
    returnType: 'PostgrestTypedFilterBuilder<$rowType, List<$rowType>>',
    method: 'rows',
    converter: 'rowFromJson: $rowType.new',
    description: description,
  );

  _FunctionCall value(
    String type,
    String fromJson, [
    String description = '',
  ]) => (
    returnType: 'PostgrestTypedBuilder<$type>',
    method: 'value',
    converter: 'fromJson: $fromJson',
    description: description,
  );

  _FunctionCall json(bool isSetReturning) => isSetReturning
      ? value('List<Object?>', '(json) => (json! as List<dynamic>).cast()')
      : value('Object?', '(json) => json');

  switch (method.overload.result) {
    case FunctionNoResult():
      return value('void', '(_) {}');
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
      if (names == null) return json(isSetReturning);
      final rowType = names.rowType;
      if (isSetReturning) {
        return rows(
          rowType,
          'which returns rows of `${names.displayName}` filterable through '
          '`${names.namespaceType}`',
        );
      }
      return value(
        '$rowType?',
        '(json) => switch (json) { final Map<String, dynamic> row '
            'when row.values.any((value) => value != null) => $rowType(row), '
            '_ => null }',
        'which returns a row of `${names.displayName}`, or `null` when it '
            'finds none',
      );
    case FunctionValueResult(:final type, :final isSetReturning):
      final binding = _bindingFor(
        _valueShape(method.function.name, type, isResult: true),
        schemaTypeNames,
      );
      if (binding.kind == ColumnTypeKind.json) return json(isSetReturning);
      final dartType = '${binding.dartType}?';
      final decoder = decoders.claim(binding);
      if (isSetReturning) {
        return value(
          'List<$dartType>',
          decoder == null
              ? '(json) => (json! as List<dynamic>).cast()'
              : '(json) => [for (final element in json! as List<dynamic>) '
                    'element == null ? null : $decoder(element)]',
        );
      }
      return value(
        dartType,
        decoder == null
            ? '(json) => json as $dartType'
            : '(json) => json == null ? null : $decoder(json)',
      );
  }
}

(String, String, (String, String)?) _enumKey(EnumDescription description) =>
    (description.schema, description.name, description.checkedColumn);

/// Writes the extension type of the JSON Schema [object], named after
/// [baseName], and those of the objects nested in it, and returns its name.
///
/// The type wraps the decoded JSON map, so it is sent as it is, and
/// implements `PostgrestJson`, so it is an operand of the column's filters.
/// [location] names the column, or the property of an enclosing object, in
/// the documentation.
String _writeJsonObject(
  StringBuffer buffer,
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

  String dartType(JsonSchemaType type, String typeBase, String path) =>
      switch (type) {
        JsonSchemaObject() => _writeJsonObject(
          buffer,
          type,
          typeBase,
          path,
          typeNames,
          schemaTypeNames,
        ),
        JsonSchemaArray(:final items) => switch (dartType(
          items,
          '${typeBase}Item',
          '$path[]',
        )) {
          final element =>
            'List<${_nullableJsonType(element, items.isNullable)}>',
        },
        JsonSchemaScalar(kind: JsonSchemaScalarKind.string) => 'String',
        JsonSchemaScalar(kind: JsonSchemaScalarKind.integer) => 'int',
        JsonSchemaScalar(kind: JsonSchemaScalarKind.number) => 'num',
        JsonSchemaScalar(kind: JsonSchemaScalarKind.boolean) => 'bool',
        JsonSchemaAny() => 'Object',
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

  _writeDocComment(
    buffer,
    'The JSON Schema of '
    '`${location.replaceAll(_lineTerminators, ' ')}`.',
  );
  _writeDocComment(buffer, object.description);
  buffer
    ..writeln(
      'extension type const $typeName.fromJson(Map<String, dynamic> _json)',
    )
    ..writeln('    implements PostgrestJson {')
    ..writeln('  factory $typeName({');
  for (final (:property, :member, :dartType, isNullable: _) in properties) {
    final type = _nullableJsonType(dartType, property.type.isNullable);
    buffer.writeln(
      property.isRequired
          ? '    required $type $member,'
          : '    ${_nullableJsonType(dartType, true)} $member,',
    );
  }
  buffer.writeln('  }) => $typeName.fromJson({');
  for (final (:property, :member, dartType: _, isNullable: _) in properties) {
    final key = _stringLiteral(property.name);
    buffer.writeln(
      property.isRequired ? '    $key: $member,' : '    $key: ?$member,',
    );
  }
  buffer
    ..writeln('  });')
    ..writeln();
  for (final (:property, :member, :dartType, :isNullable) in properties) {
    _writeDocComment(buffer, property.type.description, indent: '  ');
    final access = '_json[${_stringLiteral(property.name)}]';
    buffer.writeln(
      '  ${_nullableJsonType(dartType, isNullable)} get $member => '
      '${_jsonRead(property.type, dartType, access, nullable: isNullable)};',
    );
  }
  buffer
    ..writeln()
    ..writeln('  /// The object as decoded from the response.')
    ..writeln('  Map<String, dynamic> toJson() => _json;')
    ..writeln('}')
    ..writeln();
  return typeName;
}

/// [dartType], or `Object?` for an `Object`, made nullable when [nullable].
String _nullableJsonType(String dartType, bool nullable) =>
    nullable || dartType == 'Object' ? '$dartType?' : dartType;

/// The expression reading [value], decoded JSON of the schema [type], as
/// [dartType], which is nullable when [nullable].
String _jsonRead(
  JsonSchemaType type,
  String dartType,
  String value, {
  required bool nullable,
  int depth = 1,
}) {
  final suffix = nullable ? '?' : '';
  switch (type) {
    case JsonSchemaAny():
      return '$value as Object?';
    case JsonSchemaScalar(kind: JsonSchemaScalarKind.integer):
      return '($value as num$suffix)$suffix.toInt()';
    case JsonSchemaScalar():
      return '$value as $dartType$suffix';
    case JsonSchemaObject():
      final conversion = '$dartType.fromJson($value as Map<String, dynamic>)';
      if (!nullable) return conversion;
      return 'switch ($value) { null => null, final Object value => '
          '$dartType.fromJson(value as Map<String, dynamic>) }';
    case JsonSchemaArray(:final items):
      final elementType = dartType.substring(
        'List<'.length,
        dartType.length - 1,
      );
      final list = '($value as List<dynamic>$suffix)$suffix';
      if (items is JsonSchemaObject ||
          items is JsonSchemaArray ||
          items is JsonSchemaScalar &&
              items.kind == JsonSchemaScalarKind.integer) {
        final name = depth == 1 ? 'element' : 'element$depth';
        final element = _jsonRead(
          items,
          items.isNullable
              ? elementType.substring(0, elementType.length - 1)
              : elementType,
          name,
          nullable: items.isNullable,
          depth: depth + 1,
        );
        return '$list.map(($name) => $element).toList()';
      }
      return '$list.cast<$elementType>()';
  }
}
