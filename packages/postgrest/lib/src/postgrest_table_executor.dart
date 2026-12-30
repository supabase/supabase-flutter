part of 'postgrest_typed_builder.dart';

/// Runs the requests of the typed table API and of the typed function calls,
/// [PostgrestRpc.rows] and [PostgrestRpc.value].
///
/// [PostgrestClient.table] uses a [PostgrestHttpTableExecutor] unless another
/// one is given. An executor that decorates another, to cache, queue or log
/// requests, holds the inner executor and forwards to it:
///
/// ```dart
/// final class LoggingExecutor implements PostgrestTableExecutor {
///   const LoggingExecutor(this.inner);
///   final PostgrestTableExecutor inner;
///
///   @override
///   Future<PostgrestTableResult> execute(PostgrestTableRequest request) {
///     print('${request.operation.name} ${request.table.name}');
///     return inner.execute(request);
///   }
/// }
/// ```
@experimental
abstract interface class PostgrestTableExecutor {
  /// Performs [request] and returns its result in the shape it asked for.
  Future<PostgrestTableResult> execute(PostgrestTableRequest request);
}

/// The executor that sends a request to PostgREST.
///
/// The request is rendered through the untyped builders of [client], so the
/// parameters and headers on the wire are the ones [PostgrestClient.from]
/// would have produced for the same query.
@experimental
final class PostgrestHttpTableExecutor implements PostgrestTableExecutor {
  const PostgrestHttpTableExecutor(this.client);

  /// The client whose transport, headers and options the request uses.
  final PostgrestClient client;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) async {
    if (request.operation == PostgrestTableOperation.count) {
      _rejectCountTransforms(request);
      _rejectEmbedFilter(request);
      final counted = _applyOptions(
        _withHeaders(
          _applyFilter(
            _query(request).count(request.countOption ?? CountOption.exact),
            request,
          ),
          request.options,
        ),
        request.options,
      );
      return PostgrestTableResult(count: await counted);
    }

    final terminal = _applyOptions(
      _terminal(
        _withHeaders(
          _transforms(_operation(request), request),
          request.options,
        ),
        request,
      ),
      request.options,
    );

    final countOption = request.countOption;
    if (countOption != null) {
      final response = await terminal.count(countOption);
      return PostgrestTableResult(data: response.data, count: response.count);
    }
    return PostgrestTableResult(data: await terminal);
  }

  /// [builder] with the headers of [options] applied, before the result
  /// shape sets its `Accept` header.
  static PostgrestTransformBuilder<T> _withHeaders<T>(
    PostgrestTransformBuilder<T> builder,
    PostgrestRequestOptions options,
  ) {
    var configured = builder;
    for (final MapEntry(:key, :value) in options.headers.entries) {
      configured = configured.setHeader(key, value);
    }
    return configured;
  }

  /// [builder] with the retry policy, timeout, abort signal and attempt
  /// observers of [options] applied, and with [ClientInfoFeature.typedApi]
  /// in its `X-Client-Info` header.
  PostgrestBuilder<T> _applyOptions<T>(
    PostgrestBuilder<T> builder,
    PostgrestRequestOptions options,
  ) {
    var configured = builder;
    final retryEnabled = options.retryEnabled;
    if (retryEnabled != null) {
      configured = configured.retry(enabled: retryEnabled);
    }
    final requestTimeout = options.requestTimeout;
    if (requestTimeout != null) {
      configured = configured.requestTimeout(requestTimeout);
    }
    final abortSignal = options.abortSignal;
    if (abortSignal != null) configured = configured.abortSignal(abortSignal);
    if (options.attemptObservers.isNotEmpty) {
      configured = withPostgrestAttemptObservers(
        configured,
        options.attemptObservers,
      );
    }
    // ignore: invalid_use_of_internal_member
    return configured.addClientInfoFeatures(const {ClientInfoFeature.typedApi});
  }

  /// The operation of [request] with its filter applied.
  ///
  /// An insert or upsert takes no filter, the same way the untyped builders
  /// offer none after them; a hand-built request that carries one is
  /// rejected rather than sent with the filter silently dropped.
  PostgrestTransformBuilder<Object?> _operation(PostgrestTableRequest request) {
    final filter = request.filter;
    switch (request.operation) {
      case PostgrestTableOperation.select:
        return _applyFilter(
          _query(request).select(_requestSelectList(request)),
          request,
        );
      case PostgrestTableOperation.update:
        _rejectEmbedFilter(request);
        return _applyFilter(_query(request).update(request.payload!), request);
      case PostgrestTableOperation.delete:
        _rejectEmbedFilter(request);
        return _applyFilter(_query(request).delete(), request);
      case PostgrestTableOperation.insert:
        _rejectFilter(filter, request.operation);
        return _query(request).insert(
          request.payload!,
          defaultToNull: request.payload is! List,
        );
      case PostgrestTableOperation.upsert:
        _rejectFilter(filter, request.operation);
        return _query(request).upsert(
          request.payload!,
          onConflict: request.onConflict
              ?.map((column) => column.expression)
              .join(','),
          ignoreDuplicates: request.ignoreDuplicates,
          defaultToNull: request.payload is! List,
        );
      case PostgrestTableOperation.rpc:
        return _applyFilter(_call(request), request);
      case PostgrestTableOperation.count:
        throw StateError('count is rendered before the other operations');
    }
  }

  /// The table builder of [request], in its schema.
  PostgrestQueryBuilder _query(PostgrestTableRequest request) =>
      // ignore: invalid_use_of_internal_member
      client.fromInSchema(request.table.name, request.schema);

  /// The function call of [request], decoding a response read as rows into
  /// a [PostgrestList] the way a select does.
  ///
  /// A GET or HEAD request has no body, so a [PostgrestTableRequest.readOnly]
  /// call, and a call read with [PostgrestResultShape.head], sends its
  /// arguments as query parameters. A read-only call whose arguments would
  /// not reach the function as query parameters is sent as a POST instead,
  /// see [PostgrestRpc.call], and such a call read with
  /// [PostgrestResultShape.head] is rejected.
  PostgrestFilterBuilder<Object?> _call(PostgrestTableRequest request) {
    final name = request.table.name;
    if (request.shape == PostgrestResultShape.head) {
      checkPostgrestHeadArguments(request.payload);
    }
    final get = request.shape == PostgrestResultShape.head || request.readOnly;
    final arguments = get
        ? (request.payload ?? const <String, Object?>{})
        : request.payload;
    if (request.shape == PostgrestResultShape.value) {
      // ignore: invalid_use_of_internal_member
      return client.rpcInSchema(
        name,
        request.schema,
        params: arguments,
        get: get,
      );
    }
    // ignore: invalid_use_of_internal_member
    return client.rpcInSchema<PostgrestList>(
      name,
      request.schema,
      params: arguments,
      get: get,
    );
  }

  /// Rejects a count that carries transforms, which a count has no rows for,
  /// the same way [PostgrestTypedCountBuilder] offers none.
  static void _rejectCountTransforms(PostgrestTableRequest request) {
    if (request.limit != null ||
        request.offset != null ||
        request.orderings.isNotEmpty ||
        request.embeddedScopes.isNotEmpty ||
        (request.shape != PostgrestResultShape.none &&
            request.shape != PostgrestResultShape.rows)) {
      throw ArgumentError.value(
        request,
        'request',
        'A count takes filters only, no transforms',
      );
    }
  }

  /// Rejects a [PostgrestRelation.isNull] in the filter of an update, delete
  /// or count, which PostgREST answers with an error.
  static void _rejectEmbedFilter(PostgrestTableRequest request) {
    final filter = request.filter;
    if (filter != null && filter._embedReferences.isNotEmpty) {
      throw ArgumentError.value(
        filter,
        'filter',
        'A ${request.operation.name} cannot filter by a relation',
      );
    }
  }

  /// Rejects a [PostgrestRelation.isNull] on a relation the `select` list
  /// leaves out, which PostgREST reports as a missing column.
  static void _rejectUnselectedEmbedFilter(PostgrestTableRequest request) {
    final references = request.filter?._embedReferences ?? const [];
    if (references.isEmpty) return;
    final selected = {
      for (final column in request.columns)
        if (column case _Embedded(:final relation)) relation._reference,
    };
    for (final reference in references) {
      if (!selected.contains(reference)) {
        throw ArgumentError.value(
          reference,
          'filter',
          'The relation is not in the select list',
        );
      }
    }
  }

  static void _rejectFilter(
    PostgrestFilter<Object?>? filter,
    PostgrestTableOperation operation,
  ) {
    if (filter != null) {
      throw ArgumentError.value(
        filter,
        'filter',
        'A ${operation.name} takes no filter',
      );
    }
  }

  /// Applies the filter of [request] and an offset that comes without a
  /// limit, which the transforms have no method for.
  static PostgrestFilterBuilder<T> _applyFilter<T>(
    PostgrestFilterBuilder<T> builder,
    PostgrestTableRequest request,
  ) {
    _rejectUnselectedEmbedFilter(request);
    var filtered = builder;
    for (final parameter in request.filter?.queryParameters ?? const []) {
      filtered = filtered.appendSearchParameter(parameter.key, parameter.value);
    }
    final offset = request.offset;
    if (offset != null && request.limit == null) {
      filtered = filtered.appendSearchParameter('offset', '$offset');
    }
    return filtered;
  }

  static PostgrestTransformBuilder<Object?> _transforms(
    PostgrestTransformBuilder<Object?> operation,
    PostgrestTableRequest request,
  ) {
    var transformed = operation;
    if (request.operation.isMutation) {
      if (request.returning) {
        transformed = transformed.select(_requestSelectList(request));
      } else {
        _JoinTree.of(request.embeddedScopes)?.checkRendered();
      }
    }
    for (final ordering in request.orderings) {
      transformed = transformed.appendOrderKey(ordering.orderKey);
    }
    final limit = request.limit;
    final offset = request.offset;
    if (offset != null && limit != null) {
      transformed = transformed.window(offset, limit);
    } else if (limit != null) {
      transformed = transformed.limit(limit);
    }
    for (final scope in request.embeddedScopes) {
      for (final transforms in scope._flattened()) {
        final path = transforms.path;
        for (final parameter in transforms.filterParameters) {
          transformed = transformed.appendSearchParameter(
            '$path.${parameter.key}',
            parameter.value,
          );
        }
        for (final key in transforms.orderKeys) {
          transformed = transformed.appendOrderKey(key, referencedTable: path);
        }
        final scopeLimit = transforms.limit;
        final scopeOffset = transforms.offset;
        if (scopeOffset != null && scopeLimit != null) {
          transformed = transformed.window(
            scopeOffset,
            scopeLimit,
            referencedTable: path,
          );
        } else if (scopeLimit != null) {
          transformed = transformed.limit(scopeLimit, referencedTable: path);
        }
      }
    }
    if (request.stripNulls) transformed = transformed.stripNulls();
    if (request.dryRun) transformed = transformed.dryRun();
    final maxAffected = request.maxAffected;
    if (maxAffected != null) transformed = transformed.maxAffected(maxAffected);
    return transformed;
  }

  static PostgrestBuilder<Object?> _terminal(
    PostgrestTransformBuilder<Object?> transformed,
    PostgrestTableRequest request,
  ) => switch (request.shape) {
    PostgrestResultShape.rows ||
    PostgrestResultShape.none ||
    PostgrestResultShape.value => transformed,
    PostgrestResultShape.single => transformed.single(),
    PostgrestResultShape.maybeSingle => transformed.maybeSingle(),
    PostgrestResultShape.head => transformed.head(),
    PostgrestResultShape.csv => transformed.csv(),
    PostgrestResultShape.geojson => transformed.geojson(),
    PostgrestResultShape.explain => _explain(transformed, request),
  };

  static PostgrestBuilder<Object?> _explain(
    PostgrestTransformBuilder<Object?> transformed,
    PostgrestTableRequest request,
  ) {
    final options = request.explainOptions ?? const PostgrestExplainOptions();
    return transformed.explain(
      analyze: options.analyze,
      verbose: options.verbose,
      settings: options.settings,
      buffers: options.buffers,
      wal: options.wal,
      format: options.format,
    );
  }
}
