import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_identity/alhambra_identity.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouAuthTokenProvider', () {
    test('returns a valid stored access token without refreshing', () async {
      final store = _MemoryTokenStore(_tokens(
        accessToken: 'access-1',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final refresher = _FakeRefresher();
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      final token = await provider.getToken();

      expect(token?.value, 'access-1');
      expect(token?.tokenType, 'Bearer');
      expect(refresher.calls, 0);
    });

    test('refreshes an expired token and persists the replacement', () async {
      final store = _VersionedMemoryTokenStore(_tokens(
        accessToken: 'expired',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final refresher = _FakeRefresher(
        result: _tokens(
          accessToken: 'access-2',
          refreshToken: 'refresh-2',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      final token = await provider.getToken();

      expect(token?.value, 'access-2');
      expect(store.tokens?.refreshToken, 'refresh-2');
      expect(refresher.calls, 1);
    });

    test('does not refresh when no refresh token is available', () async {
      final store = _MemoryTokenStore(_tokens(
        accessToken: 'expired',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final refresher = _FakeRefresher();
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      expect(await provider.getToken(), isNull);
      expect(refresher.calls, 0);
    });

    test('refuses refresh when the token store lacks compare-and-set',
        () async {
      final store = _MemoryTokenStore(_tokens(
        accessToken: 'expired',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final refresher = _FakeRefresher(
          result: _tokens(
        accessToken: 'access-2',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      await expectLater(provider.refreshToken(), throwsStateError);
      expect(refresher.calls, 0);
      expect(store.tokens?.accessToken, 'expired');
    });

    test('does not overwrite a newer tenant token after stale refresh',
        () async {
      final store = _VersionedMemoryTokenStore(_tokens(
        accessToken: 'tenant-a-expired',
        refreshToken: 'tenant-a-refresh',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final gate = Completer<NumouTokenSet>();
      final refresher = _FakeRefresher(completion: gate.future);
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      final pending = provider.refreshToken();
      await Future<void>.delayed(Duration.zero);
      await store.write(_tokens(
        accessToken: 'tenant-b-access',
        refreshToken: 'tenant-b-refresh',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      gate.complete(_tokens(
        accessToken: 'tenant-a-refreshed',
        refreshToken: 'tenant-a-refresh-2',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));

      expect(await pending, isNull);
      expect(store.tokens?.accessToken, 'tenant-b-access');
    });

    test('coalesces concurrent refresh calls', () async {
      final store = _VersionedMemoryTokenStore(_tokens(
        accessToken: 'expired',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final gate = Completer<NumouTokenSet>();
      final refresher = _FakeRefresher(completion: gate.future);
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: refresher,
      );

      final first = provider.refreshToken();
      final second = provider.refreshToken();
      await Future<void>.delayed(Duration.zero);
      expect(refresher.calls, 1);

      gate.complete(_tokens(
        accessToken: 'access-2',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));

      expect((await first)?.value, 'access-2');
      expect((await second)?.value, 'access-2');
    });
  });

  group('NumouSessionProvider', () {
    test('restores the principal from a non-expired session', () async {
      const principal = SystemPrincipal();
      final session = Session(
        id: 'session-1',
        principal: principal,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      final store = _MemorySessionStore(session);
      final provider = NumouSessionProvider(
        sessionStore: store,
        sessionRevoker: _FakeRevoker(),
        tokenStore: _MemoryTokenStore(null),
      );

      expect(await provider.currentSession(), same(session));
      expect(await provider.currentPrincipal(), principal);
    });

    test('does not restore an expired session', () async {
      final store = _MemorySessionStore(Session(
        id: 'session-expired',
        principal: const SystemPrincipal(),
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      ));
      final provider = NumouSessionProvider(
        sessionStore: store,
        sessionRevoker: _FakeRevoker(),
        tokenStore: _MemoryTokenStore(null),
      );

      expect(await provider.currentSession(), isNull);
      expect(await provider.currentPrincipal(), isNull);
    });

    test('a refresh completing after sign-out cannot restore credentials',
        () async {
      final tokenStore = _VersionedMemoryTokenStore(_tokens(
        accessToken: 'expired-access',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ));
      final gate = Completer<NumouTokenSet>();
      final refreshProvider = NumouAuthTokenProvider(
        tokenStore: tokenStore,
        tokenRefresher: _FakeRefresher(completion: gate.future),
      );
      final sessionStore = _MemorySessionStore(Session(
        id: 'session-1',
        principal: const SystemPrincipal(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final sessionProvider = NumouSessionProvider(
        sessionStore: sessionStore,
        sessionRevoker: _FakeRevoker(),
        tokenStore: tokenStore,
      );

      final pendingRefresh = refreshProvider.refreshToken();
      await Future<void>.delayed(Duration.zero);
      await sessionProvider.signOut();

      gate.complete(_tokens(
        accessToken: 'late-refreshed-access',
        refreshToken: 'late-refresh-2',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));

      expect(await pendingRefresh, isNull);
      expect(tokenStore.tokens, isNull);
      expect(sessionStore.session, isNull);
    });

    test('sign-out invalidates the active tenant cache namespace', () async {
      final sharedStore = _MemoryTenantAuthStore();
      final cache = MemoryCache();
      final lifecycle = NumouTenantCacheLifecycle(cache: cache);
      final manager = NumouTenantContextManager(
        store: sharedStore,
        onTenantInvalidated: lifecycle.invalidateTenant,
      );
      final revision = await manager.beginSwitch();
      await manager.activate(
        switchRevision: revision,
        context: NumouTenantContext(
          tenantId: 'tenant-a',
          activatedAt: DateTime.now(),
        ),
        tenantBoundTokens: _tokens(
          accessToken: 'tenant-a-access',
          refreshToken: 'tenant-a-refresh',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      await cache.put('global', 'keep');
      await cache.putInNamespace('tenant-a', 'profile', 'remove');
      await cache.putInNamespace('tenant-b', 'profile', 'keep');
      final provider = NumouSessionProvider(
        sessionStore: _MemorySessionStore(null),
        sessionRevoker: _FakeRevoker(),
        tokenStore: sharedStore,
        tenantContextManager: manager,
      );

      await provider.signOut();

      expect(await sharedStore.readContext(), isNull);
      expect(await sharedStore.read(), isNull);
      expect(await cache.get<String>('global'), 'keep');
      expect(await cache.getInNamespace<String>('tenant-a', 'profile'), isNull);
      expect(await cache.getInNamespace<String>('tenant-b', 'profile'), 'keep');
    });

    test('clears local credentials even if reading the session fails',
        () async {
      final store = _MemorySessionStore(null)
        ..readError = StateError('session store unavailable');
      final tokenStore = _MemoryTokenStore(_tokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final provider = NumouSessionProvider(
        sessionStore: store,
        sessionRevoker: _FakeRevoker(),
        tokenStore: tokenStore,
      );

      await expectLater(provider.signOut(), throwsStateError);
      expect(store.cleared, isTrue);
      expect(tokenStore.tokens, isNull);
    });

    test('clears local session even if remote revocation fails', () async {
      final store = _MemorySessionStore(Session(
        id: 'session-1',
        principal: const SystemPrincipal(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final tokenStore = _MemoryTokenStore(_tokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ));
      final provider = NumouSessionProvider(
        sessionStore: store,
        sessionRevoker: _FakeRevoker(fail: true),
        tokenStore: tokenStore,
      );

      await expectLater(provider.signOut(), throwsStateError);
      expect(store.session, isNull);
      expect(store.cleared, isTrue);
      expect(tokenStore.tokens, isNull);
    });
  });
}

NumouTokenSet _tokens({
  required String accessToken,
  String? refreshToken,
  required DateTime expiresAt,
}) =>
    NumouTokenSet(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );


final class _MemoryTenantAuthStore
    implements NumouTenantContextStore, NumouVersionedTokenStore {
  NumouTenantContext? context;
  NumouTokenSet? tokens;

  @override
  Future<NumouTenantContext?> readContext() async => context;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async => tokens = value;

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) async {
    if (this.tokens?.accessToken != expectedAccessToken) return false;
    this.tokens = tokens;
    return true;
  }

  @override
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  }) async {
    this.context = context;
    this.tokens = tokens;
  }

  @override
  Future<void> clear() async {
    context = null;
    tokens = null;
  }
}

final class _MemoryTokenStore implements NumouTokenStore {
  _MemoryTokenStore(this.tokens);
  NumouTokenSet? tokens;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async => tokens = value;

  @override
  Future<void> clear() async => tokens = null;
}

final class _VersionedMemoryTokenStore implements NumouVersionedTokenStore {
  _VersionedMemoryTokenStore(this.tokens);
  NumouTokenSet? tokens;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async => tokens = value;

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) async {
    if (this.tokens?.accessToken != expectedAccessToken) return false;
    this.tokens = tokens;
    return true;
  }

  @override
  Future<void> clear() async => tokens = null;
}

final class _FakeRefresher implements NumouTokenRefresher {
  _FakeRefresher({this.result, this.completion});

  final NumouTokenSet? result;
  final Future<NumouTokenSet>? completion;
  int calls = 0;

  @override
  Future<NumouTokenSet> refresh(String refreshToken) {
    calls++;
    if (completion != null) return completion!;
    return Future.value(result!);
  }
}

final class _MemorySessionStore implements NumouSessionStore {
  _MemorySessionStore(this.session);
  Session? session;
  bool cleared = false;
  Object? readError;

  @override
  Future<Session?> read() async {
    if (readError != null) throw readError!;
    return session;
  }

  @override
  Future<void> clear() async {
    session = null;
    cleared = true;
  }
}

final class _FakeRevoker implements NumouSessionRevoker {
  _FakeRevoker({this.fail = false});
  final bool fail;

  @override
  Future<void> revoke(Session session) async {
    if (fail) throw StateError('revocation unavailable');
  }
}
