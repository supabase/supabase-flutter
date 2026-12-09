@Tags(['integration'])
library;

import 'package:iceberg/iceberg.dart';
import 'package:test/test.dart';

/// The Apache Iceberg reference REST catalog, started as described in
/// AGENTS.md.
const _catalogUrl = 'http://127.0.0.1:14430';

const _fields = [
  TableField(id: 1, name: 'id', type: PrimitiveType('long'), required: true),
  TableField(
    id: 2,
    name: 'created_at',
    type: PrimitiveType('timestamptz'),
    required: false,
  ),
  TableField(
    id: 3,
    name: 'price',
    type: PrimitiveType('decimal(10, 2)'),
    required: false,
    documentation: 'Price in euros',
  ),
  TableField(
    id: 4,
    name: 'tags',
    type: ListType(
      elementId: 7,
      element: PrimitiveType('string'),
      elementRequired: true,
    ),
    required: false,
  ),
  TableField(
    id: 5,
    name: 'attributes',
    type: MapType(
      keyId: 8,
      key: PrimitiveType('string'),
      valueId: 9,
      value: PrimitiveType('int'),
      valueRequired: false,
    ),
    required: false,
  ),
  TableField(
    id: 6,
    name: 'location',
    type: StructType(
      fields: [
        TableField(
          id: 10,
          name: 'latitude',
          type: PrimitiveType('double'),
          required: true,
        ),
        TableField(
          id: 11,
          name: 'longitude',
          type: PrimitiveType('double'),
          required: true,
        ),
      ],
    ),
    required: false,
  ),
];

const _schema = TableSchema(
  schemaId: 0,
  identifierFieldIds: [1],
  fields: _fields,
);

void main() {
  late IcebergRestCatalog catalog;
  final runId = DateTime.now().millisecondsSinceEpoch;
  var counter = 0;

  String uniqueName(String prefix) => '${prefix}_${runId}_${counter++}';

  setUp(() {
    catalog = IcebergRestCatalog(baseUrl: _catalogUrl);
    addTearDown(catalog.dispose);
  });

  Future<List<String>> createNamespace([
    Map<String, String>? properties,
  ]) async {
    final namespace = [uniqueName('namespace')];
    await catalog.createNamespace(namespace, properties: properties);
    return namespace;
  }

  group('namespaces', () {
    test('create, inspect, update and drop a namespace', () async {
      final namespace = await createNamespace({
        'owner': 'sdk',
        'stale': 'yes',
      });

      expect(await catalog.namespaceExists(namespace), isTrue);
      expect(
        await catalog.loadNamespaceMetadata(namespace),
        allOf(containsPair('owner', 'sdk'), containsPair('stale', 'yes')),
      );
      expect(
        (await catalog.listNamespaces()).namespaces,
        contains(equals(namespace)),
      );

      final result = await catalog.updateNamespaceProperties(
        namespace,
        updates: {'owner': 'flutter'},
        removals: ['stale', 'absent'],
      );
      expect(result.updated, ['owner']);
      expect(result.removed, ['stale']);
      expect(result.missing, ['absent']);
      expect(
        await catalog.loadNamespaceMetadata(namespace),
        allOf(containsPair('owner', 'flutter'), isNot(contains('stale'))),
      );

      await catalog.dropNamespace(namespace);
      expect(await catalog.namespaceExists(namespace), isFalse);
    });

    test('createNamespaceIfNotExists returns null when it exists', () async {
      final namespace = [uniqueName('namespace')];
      addTearDown(() => catalog.dropNamespace(namespace));

      expect(await catalog.createNamespaceIfNotExists(namespace), namespace);
      expect(await catalog.createNamespaceIfNotExists(namespace), isNull);
    });

    test('creating an existing namespace throws a conflict', () async {
      final namespace = await createNamespace();
      addTearDown(() => catalog.dropNamespace(namespace));

      await expectLater(
        catalog.createNamespace(namespace),
        throwsA(isA<IcebergConflictException>()),
      );
    });

    test('loading a missing namespace throws not found', () async {
      await expectLater(
        catalog.loadNamespaceMetadata([uniqueName('missing')]),
        throwsA(isA<IcebergNotFoundException>()),
      );
    });
  });

  group('tables', () {
    late List<String> namespace;

    setUp(() async {
      namespace = await createNamespace();
      addTearDown(() async {
        final tables = await catalog.listTables(namespace);
        for (final table in tables.identifiers) {
          await catalog.dropTable(table, purge: true);
        }
        await catalog.dropNamespace(namespace);
      });
    });

    Future<TableIdentifier> createTable(String name) async {
      await catalog.createTable(
        namespace,
        CreateTableRequest(name: name, schema: _schema),
      );
      return TableIdentifier(namespace: namespace, name: name);
    }

    test('createTable decodes the metadata of the new table', () async {
      final result = await catalog.createTableResult(
        namespace,
        const CreateTableRequest(
          name: 'events',
          schema: _schema,
          partitionSpecification: PartitionSpecification(
            specificationId: 0,
            fields: [
              PartitionField(
                sourceId: 2,
                fieldId: 1000,
                name: 'created_day',
                transform: 'day',
              ),
            ],
          ),
          writeOrder: SortOrder(
            orderId: 1,
            fields: [
              SortField(
                sourceId: 1,
                transform: 'identity',
                direction: SortDirection.descending,
                nullOrder: NullOrder.nullsLast,
              ),
            ],
          ),
          properties: {'write.format.default': 'parquet'},
        ),
      );
      final metadata = result.metadata;

      expect(result.metadataLocation, isNotEmpty);
      expect(metadata.formatVersion, 2);
      expect(metadata.tableUuid, isNotEmpty);
      expect(metadata.location, endsWith('events'));
      expect(metadata.lastUpdated, isA<DateTime>());
      expect(metadata.lastColumnId, 11);
      expect(metadata.snapshots, isEmpty);
      expect(
        metadata.properties,
        containsPair('write.format.default', 'parquet'),
      );
      expect(metadata.currentSchema?.toJson(), _schema.toJson());

      final specification = metadata.partitionSpecifications.singleWhere(
        (candidate) =>
            candidate.specificationId == metadata.defaultSpecificationId,
      );
      expect(specification.fields.single.toJson(), {
        'source-id': 2,
        'field-id': 1000,
        'name': 'created_day',
        'transform': 'day',
      });

      final sortOrder = metadata.sortOrders.singleWhere(
        (candidate) => candidate.orderId == metadata.defaultSortOrderId,
      );
      final sortField = sortOrder.fields.single;
      expect(sortField.sourceId, 1);
      expect(sortField.transform, 'identity');
      expect(sortField.direction, SortDirection.descending);
      expect(sortField.nullOrder, NullOrder.nullsLast);
    });

    test('list, load and check the existence of a table', () async {
      final table = await createTable('orders');

      expect(
        (await catalog.listTables(namespace)).identifiers.map(
          (identifier) => identifier.toJson(),
        ),
        [table.toJson()],
      );
      expect(await catalog.tableExists(table), isTrue);
      expect(
        await catalog.tableExists(
          TableIdentifier(namespace: namespace, name: 'absent'),
        ),
        isFalse,
      );

      final loaded = await catalog.loadTableResult(
        table,
        options: const LoadTableOptions(
          snapshots: TableSnapshotScope.references,
        ),
      );
      expect(loaded?.metadataLocation, isNotEmpty);
      expect(loaded?.metadata.currentSchema?.toJson(), _schema.toJson());
    });

    test('createTableIfNotExists loads an existing table', () async {
      final table = await createTable('orders');
      final existing = await catalog.loadTable(table);

      final result = await catalog.createTableIfNotExists(
        namespace,
        const CreateTableRequest(name: 'orders', schema: _schema),
      );

      expect(result.tableUuid, existing.tableUuid);
    });

    test('creating an existing table throws a conflict', () async {
      await createTable('orders');

      await expectLater(
        catalog.createTable(
          namespace,
          const CreateTableRequest(name: 'orders', schema: _schema),
        ),
        throwsA(isA<IcebergConflictException>()),
      );
    });

    test('loading a missing table throws not found', () async {
      await expectLater(
        catalog.loadTable(
          TableIdentifier(namespace: namespace, name: 'absent'),
        ),
        throwsA(isA<IcebergNotFoundException>()),
      );
    });

    test('updateTable commits properties and a new schema', () async {
      final table = await createTable('orders');
      final loaded = await catalog.loadTableResult(table);
      final before = loaded!.metadata;

      final result = await catalog.updateTable(
        table,
        requirements: [
          AssertTableUuid(before.tableUuid),
          AssertCurrentSchemaId(before.currentSchemaId),
        ],
        updates: [
          const SetPropertiesUpdate({'comment': 'Orders'}),
          const AddSchemaUpdate(
            TableSchema(
              schemaId: 1,
              fields: [
                ..._fields,
                TableField(
                  id: 12,
                  name: 'note',
                  type: PrimitiveType('string'),
                  required: false,
                ),
              ],
            ),
          ),
          const SetCurrentSchemaUpdate(-1),
        ],
      );

      expect(loaded.metadataLocation, isNotNull);
      expect(result.metadataLocation, isNot(loaded.metadataLocation));
      expect(result.metadata.properties, containsPair('comment', 'Orders'));
      expect(result.metadata.schemas, hasLength(2));
      expect(result.metadata.currentSchemaId, 1);
      expect(result.metadata.currentSchema?.fields.last.name, 'note');
      expect(result.metadata.lastColumnId, 12);

      final removed = await catalog.updateTable(
        table,
        updates: [
          const RemovePropertiesUpdate(['comment']),
        ],
      );
      expect(removed.metadata.properties, isNot(contains('comment')));
    });

    test('updateTable throws a conflict when a requirement fails', () async {
      final table = await createTable('orders');

      await expectLater(
        catalog.updateTable(
          table,
          requirements: [const AssertCurrentSchemaId(42)],
          updates: [
            const SetPropertiesUpdate({'comment': 'Orders'}),
          ],
        ),
        throwsA(isA<IcebergConflictException>()),
      );
    });

    test('renameTable moves the table', () async {
      final source = await createTable('orders');
      final destination = TableIdentifier(
        namespace: namespace,
        name: 'purchases',
      );

      await catalog.renameTable(source, destination);

      expect(await catalog.tableExists(source), isFalse);
      expect(await catalog.tableExists(destination), isTrue);
    });

    test('registerTable registers the metadata of a dropped table', () async {
      final table = await createTable('orders');
      final dropped = await catalog.loadTableResult(table);
      await catalog.dropTable(table);
      expect(await catalog.tableExists(table), isFalse);

      final registered = await catalog.registerTable(
        namespace,
        RegisterTableRequest(
          name: 'orders',
          metadataLocation: dropped!.metadataLocation!,
        ),
      );

      expect(registered.tableUuid, dropped.metadata.tableUuid);
      expect(await catalog.tableExists(table), isTrue);
    });
  });
}
