/// The JSON greeting returned by the `greet` Edge Function.
class Greeting {
  const Greeting({
    required this.message,
    required this.method,
    required this.source,
  });

  factory Greeting.fromJson(Map<String, dynamic> json) => Greeting(
    message: json['message'] as String,
    method: json['method'] as String,
    source: json['source'] as String,
  );

  final String message;
  final String method;
  final String source;
}

/// The JSON result returned by the `word-count` Edge Function.
class WordCount {
  const WordCount({required this.words, required this.characters});

  factory WordCount.fromJson(Map<String, dynamic> json) => WordCount(
    words: json['words'] as int,
    characters: json['characters'] as int,
  );

  final int words;
  final int characters;
}
