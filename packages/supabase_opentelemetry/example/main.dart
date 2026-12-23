// ignore_for_file: experimental_member_use

import 'package:dartastic_opentelemetry_api/dartastic_opentelemetry_api.dart';
import 'package:supabase/supabase.dart';
import 'package:supabase_opentelemetry/supabase_opentelemetry.dart';

extension type const Book(Map<String, dynamic> _json) implements Object {
  String get title => _json['title'] as String;
}

const books = PostgrestTable<Book, Map<String, dynamic>, Map<String, dynamic>>(
  'books',
  Book.new,
  primaryKey: [],
);

Future<void> main() async {
  final supabase = SupabaseClient(
    'https://xyzcompany.supabase.co',
    'publishable-key',
    interceptors: [SupabaseOpenTelemetry()],
  );
  final tracer = OTelAPI.tracerProvider().getTracer('example');
  final span = tracer.startSpan('list books');
  try {
    final rows = await tracer.withSpanAsync(
      span,
      () => supabase.table(books).select(),
    );
    span.setIntAttribute('books.count', rows.length);
  } finally {
    span.end();
    await supabase.dispose();
  }
}
