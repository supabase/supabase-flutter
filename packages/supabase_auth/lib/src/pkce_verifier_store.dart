import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';
import 'package:supabase_auth/src/auth_constants.dart';
import 'package:supabase_auth/src/constants.dart';
import 'package:supabase_auth/src/types/auth_async_storage.dart';
import 'package:supabase_auth/src/types/auth_response.dart';
import 'package:supabase_common/supabase_common.dart';

/// A PKCE flow that waits for the code that completes it.
@internal
class PendingPKCEFlow {
  const PendingPKCEFlow._({
    required this.verifier,
    required this.purpose,
    required this.startedAt,
    required String prefix,
    required String? flowId,
  }) : _prefix = prefix,
       _flowId = flowId;

  /// The code verifier the flow sent the challenge of.
  final String verifier;

  /// Which kind of redirect completes the flow, deciding the event it emits.
  final AuthRedirectType purpose;

  /// When the flow started, or when it was first read for a record written
  /// before start times were stored.
  final DateTime startedAt;

  final String _prefix;

  /// The id of the flow's slot, `null` for a record found only under the key
  /// used before slots existed.
  final String? _flowId;

  bool get _isExpired =>
      !clock.now().isBefore(startedAt.add(AuthConstants.pkceFlowLifetime));
}

/// Stores PKCE code verifiers in a separate slot per flow, so several flows can
/// be pending at the same time.
///
/// Each flow gets a slot keyed by its own flow id, holding its verifier, its
/// purpose and the time it started. Since [AuthAsyncStorage] cannot enumerate
/// keys, the ids of the pending slots are tracked in an index entry, oldest
/// first. At most [AuthConstants.pkceMaxConcurrentFlows] slots are kept:
/// starting another flow evicts the oldest. A flow expires
/// [AuthConstants.pkceFlowLifetime] after it started and is removed when it is
/// read.
///
/// Every key is prefixed with [storageKey], so clients for different projects
/// can share one storage. Records written by earlier versions are still read:
/// slots under [AuthConstants.legacyStorageKey], the prefix used before, and
/// the single key every verifier was stored under before slots existed.
@internal
class PKCEVerifierStore {
  PKCEVerifierStore(this._storage, {required this.storageKey});

  final AuthAsyncStorage _storage;

  /// The prefix of every key this store writes.
  final String storageKey;

  /// The operation the next one has to wait for, null while none is in flight.
  ///
  /// Every operation may read the index and write it back with an await in
  /// between, reading included since it removes expired flows, so two
  /// overlapping calls would drop one of the two updates and leave behind a
  /// slot the index no longer lists, out of reach of both eviction and
  /// [removeAll].
  Future<void>? _operations;

  /// Runs [operation] after the one before it, starting it right away when the
  /// store is idle so a lone operation is not held back by an extra event loop
  /// turn.
  Future<T> _serialize<T>(Future<T> Function() operation) {
    final pending = _operations;
    final result = pending == null
        ? operation()
        : pending.then((_) => operation());
    // The error is swallowed here only so a failed operation does not poison
    // the ones queued behind it. The caller still sees it through [result].
    _operations = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Flow ids can arrive from a callback URL, so anything outside the shape
  /// this store generates is rejected before it is used to build a key.
  static final _flowIdPattern = RegExp(r'^[a-zA-Z0-9_-]{8,64}$');

  /// The prefixes a pending verifier may be stored under: [storageKey], and
  /// [AuthConstants.legacyStorageKey] for a flow started before the change.
  late final List<String> _prefixes = {
    storageKey,
    AuthConstants.legacyStorageKey,
  }.toList();

  /// The key every verifier was stored under before slots existed, which
  /// earlier versions kept mirroring the most recently started flow to.
  static String _mirrorKey(String prefix) => '$prefix-code-verifier';

  static String _indexKeyOf(String prefix) => '$prefix-flows-code-verifier';

  static String _slotKeyOf(String prefix, String flowId) =>
      '$prefix-flow-$flowId-code-verifier';

  /// Returns [flowId] when it has the shape of a flow id, `null` otherwise.
  static String? validateFlowId(String? flowId) =>
      flowId != null && _flowIdPattern.hasMatch(flowId) ? flowId : null;

  /// Generates an identifier for a new PKCE flow.
  ///
  /// The id only selects a verifier held in storage and is never secret, but it
  /// is generated from a secure source so that concurrent flows cannot collide.
  static String generateFlowId() => randomHex(16);

  /// Stores [verifier] and [purpose] in [flowId]'s own slot, evicting the
  /// oldest pending slot when that would exceed
  /// [AuthConstants.pkceMaxConcurrentFlows].
  ///
  /// Throws an [ArgumentError] when [flowId] does not have the shape
  /// [generateFlowId] produces. The index drops ids it cannot validate, so a
  /// slot stored under a malformed id would never be evicted or removed again.
  ///
  /// Returns the ids of the flows whose verifiers were evicted.
  Future<List<String>> store({
    required String flowId,
    required String verifier,
    AuthRedirectType purpose = AuthRedirectType.signIn,
  }) async {
    if (validateFlowId(flowId) == null) {
      throw ArgumentError.value(flowId, 'flowId', 'Not a valid flow id');
    }

    return _serialize(() async {
      await _storage.setItem(
        _slotKeyOf(storageKey, flowId),
        _encodeRecord(verifier, purpose, clock.now()),
      );

      final indexKey = _indexKeyOf(storageKey);
      final index = await _readIndex(indexKey);
      index
        ..remove(flowId)
        ..add(flowId);
      final evicted = <String>[];
      while (index.length > AuthConstants.pkceMaxConcurrentFlows) {
        final oldest = index.removeAt(0);
        final oldestKey = _slotKeyOf(storageKey, oldest);
        final record = _parseRecord(await _storage.getItem(oldestKey));
        await _storage.removeItem(oldestKey);
        if (record != null) {
          await _removeMirrorsOf(record.verifier);
        }
        evicted.add(oldest);
      }
      await _storage.setItem(indexKey, jsonEncode(index));
      return evicted;
    });
  }

  /// Returns the flow [flowId], or `null` when it is not pending.
  ///
  /// Only the flow's own slot is read, deliberately without falling back to
  /// any other flow: the caller named the flow, so a missing record means a
  /// stale callback, and a guess would hide it.
  Future<PendingPKCEFlow?> retrieve(String flowId) => _serialize(() async {
    for (final prefix in _prefixes) {
      final flow = await _readFlow(prefix, flowId: flowId);
      if (flow != null) {
        return flow;
      }
    }
    return null;
  });

  /// Returns every pending flow, newest first.
  ///
  /// Slots under [storageKey] come first, then those under the prefix used
  /// before, then a verifier found only under the key used before slots
  /// existed.
  Future<List<PendingPKCEFlow>> pending() => _serialize(() async {
    final flows = <PendingPKCEFlow>[];
    for (final prefix in _prefixes) {
      for (final flowId in (await _readIndex(_indexKeyOf(prefix))).reversed) {
        final flow = await _readFlow(prefix, flowId: flowId);
        if (flow != null) {
          flows.add(flow);
        }
      }
    }
    for (final prefix in _prefixes) {
      final flow = await _readFlow(prefix);
      if (flow != null &&
          flows.every((other) => other.verifier != flow.verifier)) {
        flows.add(flow);
      }
    }
    return flows;
  });

  /// Removes [flow], leaving every other pending flow alone.
  ///
  /// Its verifier is also removed from the key used before slots existed,
  /// where an earlier version may have mirrored it, so a spent verifier cannot
  /// be reached again by that route.
  Future<void> remove(PendingPKCEFlow flow) => _serialize(() => _remove(flow));

  Future<void> _remove(PendingPKCEFlow flow) async {
    final flowId = flow._flowId;
    if (flowId != null) {
      await _removeSlot(flow._prefix, flowId);
    }
    await _removeMirrorsOf(flow.verifier);
  }

  /// Removes [verifier] from the key used before slots existed, where an
  /// earlier version may have mirrored it next to its slot.
  Future<void> _removeMirrorsOf(String verifier) async {
    for (final prefix in _prefixes) {
      final mirrorKey = _mirrorKey(prefix);
      final mirrored = _parseRecord(await _storage.getItem(mirrorKey));
      if (mirrored?.verifier == verifier) {
        await _storage.removeItem(mirrorKey);
      }
    }
  }

  /// Removes the flow [flowId], under either prefix, which no redirect will
  /// complete, because the request that started it failed or the server
  /// rejected its exchange.
  Future<void> discard(String flowId) => _serialize(() async {
    for (final prefix in _prefixes) {
      final slotKey = _slotKeyOf(prefix, flowId);
      final record = _parseRecord(await _storage.getItem(slotKey));
      await _removeSlot(prefix, flowId);
      if (record != null) {
        await _removeMirrorsOf(record.verifier);
      }
    }
  });

  /// Removes every pending verifier, used when the session is torn down.
  Future<void> removeAll() => _serialize(() async {
    for (final prefix in _prefixes) {
      final indexKey = _indexKeyOf(prefix);
      for (final flowId in await _readIndex(indexKey)) {
        await _storage.removeItem(_slotKeyOf(prefix, flowId));
      }
      await _storage.removeItem(indexKey);
      await _storage.removeItem(_mirrorKey(prefix));
    }
  });

  /// Reads the flow in the slot [flowId] under [prefix], or under the key used
  /// before slots existed when [flowId] is `null`, removing it when it
  /// expired.
  ///
  /// A record written before start times were stored is given the time it is
  /// first read as its start, so it expires like any other.
  Future<PendingPKCEFlow?> _readFlow(String prefix, {String? flowId}) async {
    final key = flowId == null
        ? _mirrorKey(prefix)
        : _slotKeyOf(prefix, flowId);
    final record = _parseRecord(await _storage.getItem(key));
    if (record == null) {
      return null;
    }
    var startedAt = record.startedAt;
    if (startedAt == null) {
      startedAt = clock.now();
      await _storage.setItem(
        key,
        _encodeRecord(record.verifier, record.purpose, startedAt),
      );
    }
    final flow = PendingPKCEFlow._(
      verifier: record.verifier,
      purpose: record.purpose,
      startedAt: startedAt,
      prefix: prefix,
      flowId: flowId,
    );
    if (flow._isExpired) {
      await _remove(flow);
      return null;
    }
    return flow;
  }

  Future<void> _removeSlot(String prefix, String flowId) async {
    await _storage.removeItem(_slotKeyOf(prefix, flowId));
    final indexKey = _indexKeyOf(prefix);
    final index = await _readIndex(indexKey);
    if (!index.remove(flowId)) {
      return;
    }
    if (index.isEmpty) {
      await _storage.removeItem(indexKey);
    } else {
      await _storage.setItem(indexKey, jsonEncode(index));
    }
  }

  static String _encodeRecord(
    String verifier,
    AuthRedirectType purpose,
    DateTime startedAt,
  ) => jsonEncode({
    'verifier': verifier,
    'purpose': purpose.snakeCase,
    'started_at': startedAt.toUtc().toIso8601String(),
  });

  /// The purposes of the names an earlier version stored after the verifier:
  /// the purpose itself, or before that the name of the event.
  static final _legacyPurposes = {
    for (final purpose in AuthRedirectType.values) purpose.snakeCase: purpose,
    AuthChangeEvent.passwordRecovery.name: AuthRedirectType.passwordRecovery,
    AuthChangeEvent.userUpdated.name: AuthRedirectType.emailChange,
  };

  /// Parses a stored record: a JSON object, or `verifier[/name]` as written
  /// before start times were stored.
  static ({String verifier, AuthRedirectType purpose, DateTime? startedAt})?
  _parseRecord(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    if (!raw.startsWith('{')) {
      final [verifier, ...name] = raw.split('/');
      final purpose =
          _legacyPurposes[name.lastOrNull] ?? AuthRedirectType.signIn;
      return (verifier: verifier, purpose: purpose, startedAt: null);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded case {
      'verifier': final String verifier,
      'purpose': final String purpose,
      'started_at': final String startedAt,
    }) {
      return (
        verifier: verifier,
        purpose: AuthRedirectType.values.firstWhere(
          (value) => value.snakeCase == purpose,
          orElse: () => AuthRedirectType.signIn,
        ),
        startedAt: DateTime.tryParse(startedAt) ?? DateTime(0),
      );
    }
    return null;
  }

  /// The index goes through the same validation as a flow id read off a URL:
  /// with cookie backed storage its contents are no more trustworthy.
  Future<List<String>> _readIndex(String key) async {
    final index = await _storage.getItem(key);
    if (index == null) {
      return [];
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(index);
    } on FormatException {
      return [];
    }
    if (decoded is! List) {
      return [];
    }
    return decoded
        .map((id) => validateFlowId(id is String ? id : null))
        .nonNulls
        .toList();
  }
}
