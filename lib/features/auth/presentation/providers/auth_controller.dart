import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState;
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
        unawaited(_onSupabaseAuthEvent(data));
      },
      onError: (Object error) {
        if (_googleTimeout != null) _finishGoogle(error.toString());
      },
    );
    if (!kIsWeb) {
      _lifecycle = AppLifecycleListener(onResume: _recover);
    }
    _bootstrap();
  }

  final Ref _ref;
  StreamSubscription? _authSub;
  AppLifecycleListener? _lifecycle;
  Timer? _googleTimeout;
  int _revision = 0;
  bool _disposed = false;
  Future<void> _storageQueue = Future.value();

  Future<void> _write(Future<void> Function() action) {
    return _storageQueue =
        _storageQueue.then((_) => action()).catchError((Object _) {});
  }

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
    _disposed = true;
    _revision++;
    _lifecycle?.dispose();
    _googleTimeout?.cancel();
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
      final session = await authApi.signInWithEmail(
        email: email,
        password: password,
      );
      await _accept(session);
    } catch (e) {
      if (_disposed || isAuthenticated) return;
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
      final session = await authApi.signUpWithEmail(
        email: email,
        password: password,
      );
      await _accept(session);
    } catch (e) {
      if (_disposed || isAuthenticated) return;
      _setError(e.toString());
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signInWithGoogle() async {
    if (_busy || isAuthenticated) return;
    _setBusy(true);
    _setError(null);
    if (!kIsWeb) {
      // Solo libera el botón si se abandona el navegador sin callback.
      _googleTimeout = Timer(const Duration(minutes: 2), () {
        if (!isAuthenticated) {
          _finishGoogle('Google no devolvió una sesión. Inténtalo de nuevo.');
        }
      });
    }
    try {
      await _ref.read(authApiProvider).signInWithGoogle();
      if (_disposed || isAuthenticated) return;
      if (kIsWeb) {
        _setBusy(false);
      } else {
        _recover();
      }
    } catch (e) {
      if (!_disposed && !isAuthenticated) _finishGoogle(e.toString());
    }
  }

  void _recover() {
    if (_disposed || isAuthenticated) return;
    final session = _ref.read(authApiProvider).currentClientSession();
    if (session != null) unawaited(_accept(session));
  }

  void _finishGoogle(String? error) {
    _googleTimeout?.cancel();
    _googleTimeout = null;
    _errorMessage = error;
    _setBusy(false);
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
      if (!_disposed && _session != null) {
        final storage = _ref.read(authStorageProvider);
        _clearSessionState();
        await _write(storage.clear);
      }
      _setBusy(false);
    }
  }

  Future<void> _bootstrap() async {
    final start = _revision;
    _setBusy(true);
    _setError(null);
    try {
      final authApi = _ref.read(authApiProvider);
      final storage = _ref.read(authStorageProvider);

      // 1) Sesión ya en el cliente Supabase (OAuth web / recoverSession).
      final clientSession = authApi.currentClientSession();
      if (clientSession != null) {
        await Future<void>.value();
        if (start == _revision) await _accept(clientSession);
        return;
      }

      // 2) Sesión propia en AuthStorage → validar / refresh.
      final storedSession = await storage.readSession();
      if (start != _revision) return;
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
        if (start == _revision) await _accept(session);
      } catch (_) {
        if (start != _revision) return;
        final refreshed =
            await authApi.refreshSession(storedSession.refreshToken);
        if (start == _revision) await _accept(refreshed);
      }
    } catch (e) {
      if (start != _revision) return;
      final storage = _ref.read(authStorageProvider);
      _clearSessionState();
      _setError(e.toString());
      await _write(storage.clear);
    } finally {
      if (_googleTimeout == null) _setBusy(false);
    }
  }

  Future<void> _onSupabaseAuthEvent(AuthState data) async {
    if (_disposed) return;
    final event = data.event;
    if (event == AuthChangeEvent.signedOut) {
      final storage = _ref.read(authStorageProvider);
      _clearSessionState();
      _finishGoogle(null);
      await _write(storage.clear);
      return;
    }
    if (event != AuthChangeEvent.signedIn &&
        event != AuthChangeEvent.initialSession &&
        event != AuthChangeEvent.tokenRefreshed) {
      return;
    }
    final api = _ref.read(authApiProvider);
    final session =
        api.sessionFromSupabase(data.session) ?? api.currentClientSession();
    if (session != null) await _accept(session);
  }

  Future<void> _accept(AuthSession session) async {
    if (_disposed || _session?.accessToken == session.accessToken) return;
    final revision = ++_revision;
    final api = _ref.read(authApiProvider);
    final storage = _ref.read(authStorageProvider);
    _googleTimeout?.cancel();
    _googleTimeout = null;
    _errorMessage = null;
    _busy = false;
    _applySession(session);
    await _persistHydrated(api, storage, session, revision);
  }

  Future<void> _persistHydrated(
    SupabaseAuthApi authApi,
    AuthStorage storage,
    AuthSession session,
    int revision,
  ) async {
    try {
      await authApi.ensureUserRecord(session);
    } catch (_) {}

    if (revision != _revision) return;
    AuthSession finalSession = session;
    try {
      finalSession = await authApi.hydrateSessionRole(session);
    } catch (_) {}

    if (revision != _revision) return;
    if (_session?.user.role != finalSession.user.role) {
      _applySession(finalSession);
    }
    await _write(() => storage.saveSession(finalSession));
  }

  void _applySession(AuthSession session) {
    _session = session;
    _status = AuthStatus.authenticated;
    _ref.read(accessTokenProvider.notifier).state = session.accessToken;
    notifyListeners();
  }

  void _clearSessionState() {
    _revision++;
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
    if (_disposed || _busy == value) return;
    _busy = value;
    notifyListeners();
  }
}
