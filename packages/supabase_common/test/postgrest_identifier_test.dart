import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

void main() {
  group('postgrestIdentifier', () {
    for (final name in ['id', 'created_at', r'a$1', 'größe', '名前']) {
      test('leaves "$name" bare', () {
        expect(postgrestIdentifier(name), name);
      });
    }

    for (final name in ['first name', 'c,d', 'a.b', 'k:ids', "g'h", 'a-b']) {
      test('quotes "$name"', () {
        expect(postgrestIdentifier(name), '"$name"');
      });
    }

    test('escapes quotes and backslashes', () {
      expect(postgrestIdentifier('a"b'), r'"a\"b"');
      expect(postgrestIdentifier(r'c\d'), r'"c\\d"');
    });
  });
}
