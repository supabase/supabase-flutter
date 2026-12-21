part of 'postgrest_builder.dart';

/// A builder for applying filters to a query.
class PostgrestFilterBuilder<T> extends PostgrestTransformBuilder<T> {
  PostgrestFilterBuilder(super.builder);

  @override
  PostgrestFilterBuilder<T> _copyWithUrl(Uri url) =>
      PostgrestFilterBuilder(_copyWith(url: url));

  @internal
  @override
  PostgrestFilterBuilder<T> appendSearchParameter(String key, String value) =>
      _copyWithUrl(_url.appendSearchParameters(key, value));

  /// Finds all rows which doesn't satisfy the filter.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .not('status', 'eq', 'OFFLINE');
  /// ```
  PostgrestFilterBuilder<T> not(String column, String operator, Object? value) {
    final Uri url;
    if (value is List && operator == "in") {
      url = _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'not.$operator.(${_cleanFilterList(value)})',
      );
    } else {
      url = _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'not.$operator.${renderPostgrestQueryValue(value)}',
      );
    }
    return _copyWithUrl(url);
  }

  /// Finds all rows satisfying at least one of the filters.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .or('status.eq.OFFLINE,username.eq.supabot');
  /// ```
  PostgrestFilterBuilder<T> or(String filters, {String? referencedTable}) {
    final key = referencedTable != null ? '$referencedTable.or' : 'or';
    final url = _url.appendSearchParameters(key, '($filters)');
    return _copyWithUrl(url);
  }

  /// Finds all rows whose value on the stated [column] exactly matches the
  /// specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .eq('username', 'supabot');
  /// ```
  ///
  /// For `null` equality, use [isFilter] instead.
  PostgrestFilterBuilder<T> eq(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'eq.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] doesn't match the
  /// specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .neq('username', 'supabot');
  /// ```
  PostgrestFilterBuilder<T> neq(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'neq.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is greater than the
  /// specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('messages')
  ///     .select()
  ///     .gt('id', 1);
  /// ```
  PostgrestFilterBuilder<T> gt(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'gt.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is greater than or equal
  /// to the specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('messages')
  ///     .select()
  ///     .gte('id', 1);
  /// ```
  PostgrestFilterBuilder<T> gte(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'gte.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is less than the
  /// specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('messages')
  ///     .select()
  ///     .lt('id', 2);
  /// ```
  PostgrestFilterBuilder<T> lt(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'lt.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is less than or equal to
  /// the specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('messages')
  ///     .select()
  ///     .lte('id', 2);
  /// ```
  PostgrestFilterBuilder<T> lte(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'lte.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose value in the stated [column] matches the supplied
  /// [pattern] (case sensitive).
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .like('username', '%supa%');
  /// ```
  PostgrestFilterBuilder<T> like(String column, String pattern) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'like.$pattern',
      ),
    );
  }

  /// Match only rows where [column] matches all of [patterns] case-sensitively.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .likeAllOf('username', ['%supa%', '%bot%']);
  /// ```
  PostgrestFilterBuilder<T> likeAllOf(String column, List<String> patterns) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'like(all).{${_cleanFilterList(patterns)}}',
      ),
    );
  }

  /// Match only rows where [column] matches any of [patterns] case-sensitively.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .likeAnyOf('username', ['%supa%', '%bot%']);
  /// ```
  PostgrestFilterBuilder<T> likeAnyOf(String column, List<String> patterns) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'like(any).{${_cleanFilterList(patterns)}}',
      ),
    );
  }

  /// Finds all rows whose value in the stated [column] matches the supplied
  /// [pattern] (case insensitive).
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .ilike('username', '%SUPA%');
  /// ```
  PostgrestFilterBuilder<T> ilike(String column, String pattern) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'ilike.$pattern',
      ),
    );
  }

  /// Match only rows where [column] matches all of [patterns]
  /// case-insensitively.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .ilikeAllOf('username', ['%supa%', '%bot%']);
  /// ```
  PostgrestFilterBuilder<T> ilikeAllOf(String column, List<String> patterns) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'ilike(all).{${_cleanFilterList(patterns)}}',
      ),
    );
  }

  /// Match only rows where [column] matches any of [patterns]
  /// case-insensitively.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .ilikeAnyOf('username', ['%supa%', '%bot%']);
  /// ```
  PostgrestFilterBuilder<T> ilikeAnyOf(String column, List<String> patterns) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'ilike(any).{${_cleanFilterList(patterns)}}',
      ),
    );
  }

  /// A check for exact equality (null, true, false)
  ///
  /// Finds all rows whose value on the stated [column] exactly match the
  /// specified [value].
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .isFilter('data', null);
  /// ```
  ///
  /// For the SQL `UNKNOWN` state, use [isUnknown] instead.
  PostgrestFilterBuilder<T> isFilter(String column, bool? value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'is.$value',
      ),
    );
  }

  /// A check for the SQL boolean `UNKNOWN` state.
  ///
  /// Only meaningful on boolean columns and expressions. See [isFilter] for
  /// `null`, `true` and `false`.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .isUnknown('confirmed');
  /// ```
  PostgrestFilterBuilder<T> isUnknown(String column) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'is.unknown',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is found on the
  /// specified [values].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .inFilter('status', ['ONLINE', 'OFFLINE']);
  /// ```
  PostgrestFilterBuilder<T> inFilter(String column, List<dynamic> values) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'in.(${_cleanFilterList(values)})',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is not found on the
  /// specified [values].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .notInFilter('status', ['ONLINE', 'OFFLINE']);
  /// ```
  PostgrestFilterBuilder<T> notInFilter(String column, List<dynamic> values) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'not.in.(${_cleanFilterList(values)})',
      ),
    );
  }

  /// Finds all rows whose json, array, or range value on the stated [column]
  /// contains the values specified in [value].
  ///
  /// Pass an array or use brackets in a string for an inclusive range and
  /// use parenthesis in a string for an exclusive range:
  /// ```dart
  /// // On array columns
  /// final data = await supabase
  ///   .from('issues')
  ///   .select()
  ///   .contains('tags', ['is:open', 'priority:low']);
  ///
  /// // On range columns
  /// // Finds rows where the `during` column contains the range between
  /// // `2000-01-01 00:00` inclusive and `2000-01-01 23:59` exclusive
  /// final data = await supabase
  ///   .from('reservations')
  ///   .select()
  ///   .contains('during', '[2000-01-01 13:00, 2000-01-01 13:30)');
  ///
  /// //On jsonb columns
  /// final data = await supabase
  ///   .from('users')
  ///   .select('name')
  ///   .contains('address', { 'street': 'Melrose Place' });
  /// ```
  PostgrestFilterBuilder<T> contains(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'cs.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose json, array, or range value on the stated [column] is
  /// contained by the specified [value].
  ///
  /// Pass an array or use brackets in a string for an inclusive range and
  /// use parenthesis in a string for an exclusive range
  /// ```dart
  /// // On array columns
  /// final data = await supabase
  ///   .from('classes')
  ///   .select('name')
  ///   .containedBy('days', ['monday', 'tuesday', 'wednesday', 'friday']);
  ///
  /// // On range columns
  /// // Finds rows where the `during` column is contained between
  /// // `2000-01-01 00:00` inclusive and `2000-01-01 23:59` exclusive
  /// final data = await supabase
  ///   .from('reservations')
  ///   .select()
  ///   .containedBy('during', '[2000-01-01 00:00, 2000-01-01 23:59)');
  ///
  /// // On jsonb columns
  /// final data = await supabase
  ///   .from('users')
  ///   .select('name')
  ///   .containedBy('address', {'postcode': 90210});
  /// ```
  PostgrestFilterBuilder<T> containedBy(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'cd.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose range value on the stated [column] is strictly to the
  /// left of the specified [range].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .rangeLt('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> rangeLt(String column, String range) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'sl.$range',
      ),
    );
  }

  /// Finds all rows whose range value on the stated [column] is strictly to the
  /// right of the specified [range].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .rangeGt('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> rangeGt(String column, String range) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'sr.$range',
      ),
    );
  }

  /// Finds all rows whose range value on the stated [column] does not extend to
  /// the left of the specified [range].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .rangeGte('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> rangeGte(String column, String range) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'nxl.$range',
      ),
    );
  }

  /// Finds all rows whose range value on the stated [column] does not extend to
  /// the right of the specified [range].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .rangeLte('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> rangeLte(String column, String range) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'nxr.$range',
      ),
    );
  }

  /// Finds all rows whose range value on the stated [column] is adjacent to the
  /// specified [range].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .rangeAdjacent('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> rangeAdjacent(String column, String range) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'adj.$range',
      ),
    );
  }

  /// Finds all rows whose array or range value on the stated [column] overlaps
  /// (has a value in common) with the specified [value].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .overlaps('age_range', '[2,25)');
  /// ```
  PostgrestFilterBuilder<T> overlaps(String column, Object value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'ov.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  /// Finds all rows whose text or tsvector value on the stated [column] matches
  /// the tsquery in [query].
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .textSearch('catchphrase', "'fat' & 'cat'", config: 'english');
  /// ```
  PostgrestFilterBuilder<T> textSearch(
    String column,
    String query, {

    /// The text search configuration to use.
    String? config,

    /// The type of tsquery conversion to use on [query].
    TextSearchType? type,
  }) {
    final typePart = switch (type) {
      TextSearchType.plain => 'pl',
      TextSearchType.phrase => 'ph',
      TextSearchType.websearch => 'w',
      null => '',
    };
    final configPart = config == null ? '' : '($config)';
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        '${typePart}fts$configPart.$query',
      ),
    );
  }

  /// Finds all rows whose [column] satisfies the filter.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .filter('username', 'eq', 'supabot');
  /// ```
  ///
  /// [column] is always a column, even one named like an option of the
  /// request, such as `or` or `order`. Use [or] and [order] for those options.
  PostgrestFilterBuilder<T> filter(
    String column,
    String operator,
    Object? value,
  ) {
    final Uri url;
    if (value is List && operator == "in") {
      url = _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        '$operator.(${_cleanFilterList(value)})',
      );
    } else {
      url = _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        '$operator.${renderPostgrestQueryValue(value)}',
      );
    }
    return _copyWithUrl(url);
  }

  /// Finds all rows whose columns match the specified [query] object.
  ///
  /// [query] contains column names as keys mapped to their filter values.
  /// ```dart
  /// await supabase.from('users').select().match({
  ///   'username': 'supabot',
  ///   'status': 'ONLINE',
  /// });
  /// ```
  PostgrestFilterBuilder<T> match(Map<String, Object> query) {
    var url = _url;
    for (final entry in query.entries) {
      url = url.appendSearchParameters(
        quotePostgrestFilterColumn(entry.key),
        'eq.${renderPostgrestQueryValue(entry.value)}',
      );
    }
    return _copyWithUrl(url);
  }

  /// Finds all rows whose value in the stated [column] matches the supplied
  /// [pattern] using PostgreSQL regular expression (case sensitive).
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .matchRegex('username', '^sup.*');
  /// ```
  PostgrestFilterBuilder<T> matchRegex(String column, String pattern) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'match.$pattern',
      ),
    );
  }

  /// Finds all rows whose value in the stated [column] matches the supplied
  /// [pattern] using PostgreSQL regular expression (case insensitive).
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .imatchRegex('username', '^SUP.*');
  /// ```
  PostgrestFilterBuilder<T> imatchRegex(String column, String pattern) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'imatch.$pattern',
      ),
    );
  }

  /// Finds all rows whose value on the stated [column] is not equal to the
  /// specified [value], treating `NULL` as a comparable value.
  ///
  /// This is different from [neq] which treats `NULL` specially.
  ///
  /// ```dart
  /// await supabase
  ///     .from('users')
  ///     .select()
  ///     .isDistinct('age', null);
  /// ```
  PostgrestFilterBuilder<T> isDistinct(String column, Object? value) {
    return _copyWithUrl(
      _url.appendSearchParameters(
        quotePostgrestFilterColumn(column),
        'isdistinct.${renderPostgrestQueryValue(value)}',
      ),
    );
  }

  @override
  PostgrestFilterBuilder<T> retry({bool enabled = true}) =>
      PostgrestFilterBuilder(super.retry(enabled: enabled));

  @override
  PostgrestFilterBuilder<T> requestTimeout(Duration timeout) =>
      PostgrestFilterBuilder(super.requestTimeout(timeout));

  @override
  PostgrestFilterBuilder<T> abortSignal(Future<void> abortSignal) =>
      PostgrestFilterBuilder(super.abortSignal(abortSignal));

  @override
  PostgrestFilterBuilder<T> setHeader(String key, String value) =>
      PostgrestFilterBuilder(super.setHeader(key, value));

  @override
  PostgrestFilterBuilder<T> accessToken(String token) =>
      PostgrestFilterBuilder(super.accessToken(token));
}
