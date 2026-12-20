import 'dart:async';
import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';

import 'numou_tenant_context.dart';
import 'numou_tenant_context_store.dart';
import '../auth/numou_token_set.dart';

/// Persists Numou's active tenant and credentials in one secure record.
///
/// This adapter composes the existing [SecureStore] abstraction; Flutter
/// hosts can provide [FlutterSecureStoreAdapter] from
/// `alhambra_data_secure`. The complete context/token envelope is encoded
/// under one key so activation and clearing do not expose partially updated
/// individual token fields.
///
/// All operations are serialized within this instance. The host must register
/// and share one instance for the application isolate. [SecureStore] itself
/// has no cross-isolate/process transaction or compare-and-set primitive, so
/// applications with multiple writers must supply a stronger coordinated
/// store instead of assuming this adapter provides cross-process atomicity.
final class NumouSecureTenantContextStore implements NumouTenantContextStore {
  NumouSecureTenantContextStore({
    required SecureStore secureStore,
    this.storageKey = 'alhambra.numou.active_tenant.v1',
  }) : _secureStore = secureStore {
    if (storageKey.trim().isEmpty) {
      throw ArgumentError.value(storageKey, 'storageKey');
    }
  }

  final SecureStore _secureStore;
  final String storageKey;
  Future<void> _tail = Future<void>.value();

  Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  @override
  Future<NumouTokenSet?> read() => _exclusive(() async {
        final record = await _readRecord();
        return record?.tokens;
      });

  @override
  Future<NumouTenantContext?> readContext() => _exclusive(() async {
        final record = await _readRecord();
        return record?.context;
      });

  @override
  Future<void> write(NumouTokenSet tokens) => _exclusive(() async {
        final current = await _readRecord();
        await _writeRecord(_NumouSecureRecord(
          context: current?.context,
          tokens: tokens,
        ));
      });

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) =>
      _exclusive(() async {
        final current = await _readRecord();
        if (current == null ||
            current.tokens.accessToken != expectedAccessToken) {
          return false;
        }
        await _writeRecord(_NumouSecureRecord(
          context: current.context,
          tokens: tokens,
        ));
        return true;
      });

  @override
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  }) =>
      _exclusive(() => _writeRecord(
            _NumouSecureRecord(context: context, tokens: tokens),
          ));

  @override
  Future<void> clear() => _exclusive(() => _secureStore.remove(storageKey));

  Future<_NumouSecureRecord?> _readRecord() async {
    final encoded = await _secureStore.read(storageKey);
    if (encoded == null) return null;

    final Object? decoded;
    try {
      decoded = jsonDecode(encoded);
    } on FormatException {
      throw const FormatException(
        'Stored Numou tenant record is not valid JSON.',
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException(
        'Stored Numou tenant record has an unsupported format version.',
      );
    }

    final tokenData = decoded['tokens'];
    if (tokenData is! Map<String, dynamic>) {
      throw const FormatException('Stored Numou token record is missing.');
    }
    final accessToken = tokenData['accessToken'];
    final refreshToken = tokenData['refreshToken'];
    final tokenType = tokenData['tokenType'];
    final expiresAt = tokenData['expiresAt'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        (refreshToken != null && refreshToken is! String) ||
        tokenType is! String ||
        expiresAt is! String) {
      throw const FormatException('Stored Numou token record is malformed.');
    }

    final parsedExpiry = DateTime.tryParse(expiresAt);
    if (parsedExpiry == null) {
      throw const FormatException('Stored Numou token expiry is malformed.');
    }

    final contextData = decoded['context'];
    NumouTenantContext? context;
    if (contextData != null) {
      final tenantId = contextData is Map<String, dynamic>
          ? contextData['tenantId']
          : null;
      final displayName = contextData is Map<String, dynamic>
          ? contextData['displayName']
          : null;
      final activatedAtValue = contextData is Map<String, dynamic>
          ? contextData['activatedAt']
          : null;
      if (contextData is! Map<String, dynamic> ||
          tenantId is! String ||
          tenantId.trim().isEmpty ||
          activatedAtValue is! String ||
          (displayName != null &&
              (displayName is! String || displayName.trim().isEmpty))) {
        throw const FormatException(
          'Stored Numou tenant context is malformed.',
        );
      }
      final activatedAt =
          DateTime.tryParse(activatedAtValue as String);
      if (activatedAt == null) {
        throw const FormatException(
          'Stored Numou tenant activation time is malformed.',
        );
      }
      context = NumouTenantContext(
        tenantId: tenantId as String,
        displayName: displayName as String?,
        activatedAt: activatedAt,
      );
    }

    return _NumouSecureRecord(
      context: context,
      tokens: NumouTokenSet(
        accessToken: accessToken,
        refreshToken: refreshToken as String?,
        tokenType: tokenType,
        expiresAt: parsedExpiry,
      ),
    );
  }

  Future<void> _writeRecord(_NumouSecureRecord record) {
    final context = record.context;
    final tokens = record.tokens;
    final encoded = jsonEncode({
      'version': 1,
      'context': context == null
          ? null
          : {
              'tenantId': context.tenantId,
              'displayName': context.displayName,
              'activatedAt': context.activatedAt.toIso8601String(),
            },
      'tokens': {
        'accessToken': tokens.accessToken,
        'refreshToken': tokens.refreshToken,
        'tokenType': tokens.tokenType,
        'expiresAt': tokens.expiresAt.toIso8601String(),
      },
    });
    return _secureStore.write(storageKey, encoded);
  }
}

final class _NumouSecureRecord {
  const _NumouSecureRecord({required this.context, required this.tokens});

  final NumouTenantContext? context;
  final NumouTokenSet tokens;
}
