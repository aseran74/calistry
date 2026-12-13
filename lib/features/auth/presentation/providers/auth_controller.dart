import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;
import 'package:calistenia_app/core/api/api_providers.dart';
import 'package:calistenia_app/features/auth/data/auth_storage.dart';
import 'package:calistenia_app/features/auth/data/supabase_auth_api.dart';
import 'package:calistenia_app/features/auth/domain/models/auth_session.dart';

enum AuthStatus {
  loading,
  authenticated,
  unauthenticated,
}

final authStorageProvider = Provider<AuthStorage>((ref) => AuthStorage());
final authApiProvider = Provider<SupabaseAuthApi>((ref) => SupabaseAuthApi());

final authControllerProvider = ChangeNotifierProvider<AuthController>((ref) {
  return AuthController(ref);
});

class AuthController extends ChangeNotifier {
  AuthController(this._ref) {
    _authSub = _ref.read(authApiProvider).onAuthStateChange.listen(
      (data) {
        unawaited(_onSupabaseAuthEvent(data.event));
      },
      onError: (_) {},
    );
    _bootstrap();
  }

  final Ref _ref;
  StreamSubscription? _authSub;
  bool _handlingAuthEvent = false;

  AuthStatus _status = AuthStatus.loading;
  AuthSession? _session;
  String? _errorMessage;
  bool _busy = false;

  AuthStatus get status => _status;
  AuthSession? get session => _session;
  String? get errorMessage => _errorMessage;
  bool get busy => _busy;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _session != null;
  bool get isTeacher => _session?.user.role == 'teacher';
  bool get isAdmin {
    final role = _session?.user.role ?? '';
    return kIsWeb && (role == 'admin' || role == 'moderator');
  }

  @override
  void dispose() {
    unawaited(_authSub?.cancel());
    super.dispose();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    _setError(null);
    try {
      final authApi = _ref.read(authApiProvider);
      final storage = _ref.read(authStorageProvider);
      final session = await authApi.signInWithEmail(
        email: email,
        password: password,
      );
      await _persistHydrated(authApi, storage, session);
    } catch (e) {
      _clearSessionState();
      _setError(e.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    _setError(null);
    try {
      final authApi = _ref.read(authApiProvider);
      final storage = _ref.read(authStorageProvider);
      final session = await authApi.signUpWithEmail(
        email: email,
        password: password,
      );
      await _persistHydrated(authApi, storage, session);
    } catch (e) {
      _clearSessionState();
      _setError(e.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signInWithGoogle() async {
    _setBusy(true);
    _setError(null);
    try {
      final authApi = _ref.read(authApiProvider);
      final storage = _ref.read(authStorageProvider);
      final session = await authApi.signInWithGoogle();
      if (session == null) {
        // Web: redirect en curso. La sesión llega en reload / onAuthStateChange.
        return;
      }
      await _persistHydrated(authApi, storage, session);
    } catch (e) {
      _clearSessionState();
      _setError(e.toString());
    } finally {
      if (!kIsWeb || _session != null) {
        _setBusy(false);
      }
    }
  }

  Future<void> logout() async {
    _setBusy(true);
    try {
      final accessToken = _session?.accessToken;
      if (accessToken != null && accessToken.isNotEmpty) {
        await _ref.read(authApiProvider).logout(accessToken);
      }
    } catch (_) {
      // Si falla el logout remoto, igualmente limpiamos la sesión local.
    } finally {
      await _ref.read(authStorageProvider).clear();
      _clearSessionState();
      _setBusy(false);
    }
  }

  Future<void> _bootstrap() async {
    _setBusy(true);
    _setError(null);
    try {
      final authApi = _ref.read(authApiProvider);
      final storage = _ref.read(authStorageProvider);

      // 1) Sesión ya en el cliente Supabase (OAuth web / recoverSession).
      final clientSession = authApi.currentClientSession();
      if (clientSession != null) {
        await _persistHydrated(authApi, storage, clientSession);
        return;
      }

      // 2) Sesión propia en AuthStorage → validar / refresh.
      final storedSession = await storage.readSession();
      if (storedSession == null || storedSession.refreshToken.isEmpty) {
        _clearSessionState();
        return;
      }

      try {
        final currentUser =
            await authApi.getCurrentUser(storedSession.accessToken);
        final session = AuthSession(
          accessToken: storedSession.accessToken,
          refreshToken: storedSession.refreshToken,
          user: currentUser,
        );
        await _persistHydrated(authApi, storage, session);
      } catch (_) {
        final refreshed =
            await authApi.refreshSession(storedSession.refreshToken);
        await _persistHydrated(authApi, storage, refreshed);
      }
    } catch (e) {
      await _ref.read(authStorageProvider).clear();
      _clearSessionState();
      _setError(e.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _onSupabaseAuthEvent(AuthChangeEvent event) async {
    if (_handlingAuthEvent) return;
    if (event != AuthChangeEvent.signedIn &&
        event != AuthChangeEvent.tokenRefreshed) {
      if (event == AuthChangeEvent.signedOut && isAuthenticated) {
        await _ref.read(authStorageProvider).clear();
        _clearSessionState();
      }
      return;
    }

    final authApi = _ref.read(authApiProvider);
    final clientSession = authApi.currentClientSession();
    if (clientSession == null) return;
    if (_session?.accessToken == clientSession.accessToken &&
        _session?.user.role != 'authenticated' &&
        _session?.user.role.isNotEmpty == true) {
      return;
    }

    _handlingAuthEvent = true;
    try {
      await _persistHydrated(
        authApi,
        _ref.read(authStorageProvider),
        clientSession,
      );
    } catch (_) {
      // No tumbar UI por un evento de sync; el usuario puede reintentar.
    } finally {
      _handlingAuthEvent = false;
      _setBusy(false);
    }
  }

  Future<void> _persistHydrated(
    SupabaseAuthApi authApi,
    AuthStorage storage,
    AuthSession session,
  ) async {
    await authApi.ensureUserRecord(session);
    final hydratedSession = await authApi.hydrateSessionRole(session);
    await storage.saveSession(hydratedSession);
    _applySession(hydratedSession);
  }

  void _applySession(AuthSession session) {
    _session = session;
    _status = AuthStatus.authenticated;
    _ref.read(accessTokenProvider.notifier).state = session.accessToken;
    notifyListeners();
  }

  void _clearSessionState() {
    _session = null;
    _status = AuthStatus.unauthenticated;
    _ref.read(accessTokenProvider.notifier).state = null;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
