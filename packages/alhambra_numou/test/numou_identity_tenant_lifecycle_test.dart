import 'dart:async';

import 'package:alhambra_identity/alhambra_identity.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('Numou identity and tenant lifecycle composition', () {
    late _SharedSecureStore store;
    late NumouTenantContextManager contextManager;

    setUp(() {
      store = _SharedSecureStore();
      contextManager = NumouTenantContextManager(store: store);
    });

    test('an old in-flight refresh cannot overwrite a newly switched tenant',
        () async {
      final oldTokens = _tokens(
        access: 'old-access',
        refresh: 'old-refresh',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      await store.activate(
        context: _context('tenant-old'),
        tokens: oldTokens,
      );

      final refreshStarted = Completer<void>();
      final finishRefresh = Completer<NumouTokenSet>();
      final provider = NumouAuthTokenProvider(
        tokenStore: store,
        tokenRefresher: _ControlledRefresher(
          onRefresh: () {
            refreshStarted.complete();
            return finishRefresh.future;
          },
        ),
      );

      final oldRefresh = provider.getToken();
      await refreshStarted.future;

      final revision = await contextManager.beginSwitch();
      await contextManager.activate(
        switchRevision: revision,
        context: _context('tenant-new'),
        tenantBoundTokens: _tokens(
          access: 'new-access',
          refresh: 'new-refresh',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );

      finishRefresh.complete(
        _tokens(
          access: 'refreshed-old-access',
          refresh: 'refreshed-old-refresh',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );

      expect(await oldRefresh, isNull);
      expect((await store.read())?.accessToken, 'new-access');
      expect((await contextManager.currentContext())?.tenantId, 'tenant-new');
    });

    test('failed remote revocation still clears session, credentials and tenant',
        () async {
      await store.activate(
        context: _context('tenant-a'),
        tokens: _tokens(
          access: 'tenant-a-access',
          refresh: 'tenant-a-refresh',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      final sessions = _MemorySessionStore(
        Session(
          id: 'session-a',
          principal: const SystemPrincipal(),
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      final provider = NumouSessionProvider(
        sessionStore: sessions,
        sessionRevoker: _FailingRevoker(),
        tokenStore: store,
      );

      await expectLater(provider.signOut(), throwsStateError);

      expect(await sessions.read(), isNull);
      expect(await store.read(), isNull);
      expect(await store.readContext(), isNull);
      expect(await contextManager.currentContext(), isNull);
    });

    test('expired tenant credentials do not expose an active local context',
        () async {
      await store.activate(
        context: _context('tenant-expired'),
        tokens: _tokens(
          access: 'expired-access',
          refresh: 'expired-refresh',
          expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
        ),
      );

      expect(await contextManager.currentContext(), isNull);
    });
  });
}

NumouTenantContext _context(String tenantId) => NumouTenantContext(
      tenantId: tenantId,
      displayName: tenantId,
      activatedAt: DateTime.now(),
    );

NumouTokenSet _tokens({
  required String access,
  required String refresh,
  required DateTime expiresAt,
}) =>
    NumouTokenSet(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiresAt,
    );

final class _ControlledRefresher implements NumouTokenRefresher {
  _ControlledRefresher({required this.onRefresh});

  final Future<NumouTokenSet> Function() onRefresh;

  @override
  Future<NumouTokenSet> refresh(String refreshToken) => onRefresh();
}

final class _FailingRevoker implements NumouSessionRevoker {
  @override
  Future<void> revoke(Session session) async {
    throw StateError('simulated remote revocation failure');
  }
}

final class _MemorySessionStore implements NumouSessionStore {
  _MemorySessionStore(this.session);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> clear() async => session = null;
}

final class _SharedSecureStore implements NumouTenantContextStore {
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
