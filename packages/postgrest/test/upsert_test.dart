@Tags(['integration'])
library;

import 'package:postgrest/postgrest.dart';
import 'package:test/test.dart';

import 'reset_helper.dart';
import 'test_utils.dart';

void main() {
  late PostgrestClient postgrest;
  final resetHelper = ResetHelper();

  group('UPSERT & onConflict tests', () {
    setUpAll(() async {
      postgrest = PostgrestClient(localStackRestUrl, headers: apiHeaders);
      await resetHelper.initialize(postgrest);
    });

    setUp(() {
      postgrest = PostgrestClient(localStackRestUrl, headers: apiHeaders);
    });

    tearDown(() async {
      await resetHelper.reset();
    });

    test('upsert with List values and onConflict parameter', () async {
      await postgrest.from('imported_data').delete().neq('id', 0);

      final testData = [
        {
          'external_id': 'ext_001',
          'source_system': 'system_a',
          'data': {'name': 'Test Item 1', 'value': 100},
          'status': 'active',
        },
        {
          'external_id': 'ext_002',
          'source_system': 'system_a',
          'data': {'name': 'Test Item 2', 'value': 200},
          'status': 'active',
        },
        {
          'external_id': 'ext_003',
          'source_system': 'system_b',
          'data': {'name': 'Test Item 3', 'value': 300},
          'status': 'active',
        },
      ];

      final insertResult = await postgrest
          .from('imported_data')
          .insert(testData)
          .select();

      expect(insertResult.length, 3);
      expect(insertResult[0]['external_id'], 'ext_001');
      expect(insertResult[1]['external_id'], 'ext_002');
      expect(insertResult[2]['external_id'], 'ext_003');

      final duplicateData = [
        {
          'external_id': 'ext_001',
          'source_system': 'system_a',
          'data': {'name': 'Updated Item 1', 'value': 150},
          'status': 'updated',
        },
      ];

      await expectLater(
        () => postgrest.from('imported_data').upsert(duplicateData).select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (e) => e.errorCode,
            'errorCode',
            '23505',
          ),
        ),
      );

      final updatedData = [
        {
          'external_id': 'ext_001',
          'source_system': 'system_a',
          'data': {'name': 'Successfully Updated Item 1', 'value': 175},
          'status': 'updated_via_upsert',
        },
      ];

      final upsertResult = await postgrest
          .from('imported_data')
          .upsert(
            updatedData,
            onConflict: 'external_id,source_system',
          )
          .select();

      expect(upsertResult.length, 1);
      expect(upsertResult[0]['external_id'], 'ext_001');
      expect(upsertResult[0]['source_system'], 'system_a');
      expect(upsertResult[0]['status'], 'updated_via_upsert');
      expect(upsertResult[0]['data']['name'], 'Successfully Updated Item 1');
      expect(upsertResult[0]['data']['value'], 175);

      final verifyResult = await postgrest
          .from('imported_data')
          .select()
          .eq('external_id', 'ext_001')
          .eq('source_system', 'system_a');

      expect(verifyResult.length, 1);
      expect(verifyResult[0]['status'], 'updated_via_upsert');
      expect(verifyResult[0]['data']['name'], 'Successfully Updated Item 1');
      expect(verifyResult[0]['data']['value'], 175);

      final allRows = await postgrest.from('imported_data').select();
      expect(allRows.length, 3);
    });

    test(
      'upsert with List values and onConflict - multiple rows update',
      () async {
        await postgrest.from('imported_data').delete().neq('id', 0);

        final initialData = [
          {
            'external_id': 'batch_001',
            'source_system': 'batch_system',
            'data': {'batch': 1, 'initial': true},
            'status': 'initial',
          },
          {
            'external_id': 'batch_002',
            'source_system': 'batch_system',
            'data': {'batch': 1, 'initial': true},
            'status': 'initial',
          },
        ];

        await postgrest.from('imported_data').insert(initialData).select();

        final updateData = [
          {
            'external_id': 'batch_001',
            'source_system': 'batch_system',
            'data': {'batch': 1, 'updated': true},
            'status': 'batch_updated',
          },
          {
            'external_id': 'batch_002',
            'source_system': 'batch_system',
            'data': {'batch': 1, 'updated': true},
            'status': 'batch_updated',
          },
        ];

        final batchUpsertResult = await postgrest
            .from('imported_data')
            .upsert(
              updateData,
              onConflict: 'external_id,source_system',
            )
            .select();

        expect(batchUpsertResult.length, 2);
        expect(batchUpsertResult[0]['status'], 'batch_updated');
        expect(batchUpsertResult[1]['status'], 'batch_updated');
        expect(batchUpsertResult[0]['data']['updated'], isTrue);
        expect(batchUpsertResult[1]['data']['updated'], isTrue);
      },
    );
  });
}
