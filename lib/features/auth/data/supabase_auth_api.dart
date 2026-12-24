import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:calistenia_app/core/config/api_config.dart';
import 'package:calistenia_app/core/api/supabase_data.dart';
import 'package:calistenia_app/features/auth/domain/models/auth_session.dart';

/// Auth contra Supabase Auth (email/password + Google OAuth PKCE).
class SupabaseAuthApi {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Sesión ya materializada por `supabase_flutter` (storage / detectSessionInUri).
  AuthSession? currentClientSession() {
    final session = _auth.currentSession;
    if (session == null) return null;
    try {
      return sessionFromSupabase(session);
    } catch (_) {
      return null;
    }
  }

  Stream<AuthState> get onAuthStateChange => _auth.onAuthStateChange;

  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return _sessionFromSupabase(response.session);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception(_networkFailureHint(technicalDetail: e.toString()));
    }
  }

  /// Alta email/password. Si el proyecto exige confirmar email, [session] puede
  /// ser null y se lanza un mensaje claro (sin sesión usable aún).
  Future<AuthSession> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (response.session == null) {
        throw Exception(
          'Cuenta creada. Revisa tu correo para confirmarla antes de entrar.',
        );
      }
      return _sessionFromSupabase(response.session);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception(_networkFailureHint(technicalDetail: e.toString()));
    }
  }

  /// Abre el flujo OAuth de Google (PKCE).
  ///
  /// - **Web**: navega en la misma pestaña; la sesión llega tras el redirect.
  /// - **Móvil**: abre el navegador, espera deep link + sesión (o timeout).
  Future<AuthSession?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final launched = await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _redirectUri,
          authScreenLaunchMode: LaunchMode.platformDefault,
        );
        if (!launched) {
          throw Exception('No se pudo abrir el login con Google.');
        }
        return null;
      }

      final sessionFuture = _waitForSignedInSession(
        timeout: const Duration(minutes: 2),
      );

      final launched = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _redirectUri,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw Exception('No se pudo abrir el login con Google.');
      }

      return await sessionFuture;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } on TimeoutException {
      // Por si el deep link ya dejó sesión en el cliente.
      final existing = currentClientSession();
      if (existing != null) return existing;
      throw Exception(
        'Google OAuth no devolvió sesión a tiempo. '
        'Comprueba Redirect URLs (com.alvaro.calisteniaapp://auth-callback) '
        'y el provider Google en Supabase.',
      );
    }
  }

  Future<AuthSession> _waitForSignedInSession({
    required Duration timeout,
  }) async {
    final existing = _auth.currentSession;
    if (existing != null) {
      return _sessionFromSupabase(existing);
    }

    final completer = Completer<AuthSession>();
    late final StreamSubscription<AuthState> sub;
    sub = _auth.onAuthStateChange.listen((data) {
      if (completer.isCompleted) return;
      if (data.event == AuthChangeEvent.signedIn && data.session != null) {
        try {
          completer.complete(_sessionFromSupabase(data.session));
        } catch (e, st) {
          completer.completeError(e, st);
        }
      }
    });

    try {
      return await completer.future.timeout(timeout);
    } finally {
      await sub.cancel();
    }
  }

  Future<AuthSession> refreshSession(String refreshToken) async {
    try {
      final response = await _auth.setSession(refreshToken);
      return _sessionFromSupabase(response.session);
    } on AuthException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<AuthUser> getCurrentUser(String accessToken) async {
    final current = _auth.currentUser;
    final session = _auth.currentSession;
    if (current != null &&
        session != null &&
        session.accessToken == accessToken) {
      return _userFromSupabase(current);
    }

    final response = await _auth.getUser(accessToken);
    final fetched = response.user;
    if (fetched == null) {
      throw Exception('No se pudo recuperar el usuario autenticado.');
    }
    return _userFromSupabase(fetched);
  }

  Future<void> logout(String accessToken) async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Limpiar sesión local aunque falle el remoto.
    }
  }

  /// Garantiza fila en `public.users` (trigger DB + upsert cliente).
  Future<void> ensureUserRecord(AuthSession session) async {
    final data = SupabaseData(accessToken: session.accessToken);
    final existing = await data.get(
      'users',
      queryParams: {
        'id': 'eq.${session.user.id}',
        'limit': '1',
      },
    );
    if (existing.isNotEmpty) return;

    final username = session.user.email.contains('@')
        ? session.user.email.split('@').first
        : session.user.email;

    try {
      await data.post(
        'users',
        [
          {
            'id': session.user.id,
            'email': session.user.email,
            'username': username,
          }
        ],
        mergeDuplicates: true,
      );
    } catch (_) {
      // Carrera con trigger on_auth_user_created: re-lee.
      final again = await data.get(
        'users',
        queryParams: {
          'id': 'eq.${session.user.id}',
          'limit': '1',
        },
      );
      if (again.isEmpty) rethrow;
    }
  }

  Future<AuthSession> hydrateSessionRole(AuthSession session) async {
    final data = SupabaseData(accessToken: session.accessToken);
    final rows = await data.get(
      'users',
      queryParams: {
        'id': 'eq.${session.user.id}',
        'limit': '1',
      },
    );
    if (rows.isEmpty) return session;
    final profileRole = rows.first['role']?.toString();
    if (profileRole == null || profileRole.isEmpty) return session;

    return AuthSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      user: AuthUser(
        id: session.user.id,
        email: session.user.email,
        role: profileRole,
        providers: session.user.providers,
      ),
    );
  }

  AuthSession? sessionFromSupabase(Session? session) {
    if (session == null ||
        session.accessToken.isEmpty ||
        session.refreshToken == null ||
        session.refreshToken!.isEmpty) {
      return null;
    }
    return AuthSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken!,
      user: _userFromSupabase(session.user),
    );
  }

  AuthSession _sessionFromSupabase(Session? session) {
    final res = sessionFromSupabase(session);
    if (res == null) {
      throw Exception('La respuesta de autenticación no es válida.');
    }
    return res;
  }

  AuthUser _userFromSupabase(User user) {
    final providers = <String>[];
    final appMeta = user.appMetadata;
    final provider = appMeta['provider']?.toString();
    if (provider != null && provider.isNotEmpty) {
      providers.add(provider);
    }
    final identities = user.identities;
    if (identities != null) {
      for (final identity in identities) {
        final p = identity.provider;
        if (p.isNotEmpty && !providers.contains(p)) {
          providers.add(p);
        }
      }
    }
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      role: user.role ?? 'authenticated',
      providers: providers,
    );
  }

  /// Web → mismo origen + `/auth.html` (debe estar en Redirect URLs).
  /// Móvil → `com.alvaro.calisteniaapp://auth-callback`.
  ///
  /// Importante: el redirect debe coincidir con el origen donde se inició OAuth
  /// (PKCE verifier en localStorage). Si Supabase cae al Site URL
  /// (`localhost:3000`) y Flutter corre en otro puerto, el login falla.
  Future<void> requestPasswordReset(String email) =>
      _auth.resetPasswordForEmail(email, redirectTo: _redirectUri);
  Future<void> changePassword(String password) async {
    await _auth.updateUser(UserAttributes(password: password));
  }

  String get _redirectUri {
    if (!kIsWeb) return ApiConfig.authRedirectUri;
    final base = Uri.base;
    // Forzar path fijo: evita que el hash (#/login) rompa resolve('auth.html').
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '/auth.html',
    ).toString();
  }

  String _networkFailureHint({String? technicalDetail}) {
    final buf = StringBuffer(
      'No se pudo conectar con Supabase.\n'
      'URL configurada: ${ApiConfig.baseUrl}\n'
      'Pásala con --dart-define=API_BASE_URL=... y '
      '--dart-define=API_ANON_KEY=...\n',
    );
    if (technicalDetail != null && technicalDetail.isNotEmpty) {
      buf.write('Detalle: $technicalDetail');
    }
    return buf.toString().trim();
  }
}
