import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:calistenia_app/core/config/api_config.dart';
import 'package:calistenia_app/core/api/supabase_data.dart';
import 'package:calistenia_app/features/auth/domain/models/auth_session.dart';

/// Auth contra Supabase Auth. Email/password listo; OAuth Google parcial (Fase 3).
class SupabaseAuthApi {
  GoTrueClient get _auth => Supabase.instance.client.auth;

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

  /// Estructura lista para Fase 3: requiere Google provider + redirect URLs
  /// en el dashboard de Supabase. En web/móvil abre el flujo OAuth.
  Future<AuthSession> signInWithGoogle() async {
    try {
      final launched = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _redirectUri,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw Exception('No se pudo abrir el login con Google.');
      }

      // Tras el redirect, supabase_flutter recupera la sesión (deep link / hash).
      // Esperamos un momento a que el cliente la materialice.
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        final session = _auth.currentSession;
        if (session != null) {
          return _sessionFromSupabase(session);
        }
      }
      throw Exception(
        'Google OAuth iniciado, pero no llegó la sesión. '
        'Fase 3: configura el provider Google y las Redirect URLs en Supabase '
        '(p. ej. ${ApiConfig.authRedirectUri} y la URL de auth.html en web).',
      );
    } on AuthException catch (e) {
      throw Exception(e.message);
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

    // Token distinto al de la sesión actual: consulta user con ese JWT.
    final client = SupabaseClient(
      ApiConfig.baseUrl,
      ApiConfig.anonKey,
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    final user = client.auth.currentUser;
    if (user != null) {
      return _userFromSupabase(user);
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

    await data.post(
      'users',
      [
        {
          'id': session.user.id,
          'email': session.user.email,
          'username': username,
        }
      ],
    );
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

  AuthSession _sessionFromSupabase(Session? session) {
    if (session == null ||
        session.accessToken.isEmpty ||
        session.refreshToken == null ||
        session.refreshToken!.isEmpty) {
      throw Exception('La respuesta de autenticación no es válida.');
    }
    return AuthSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken!,
      user: _userFromSupabase(session.user),
    );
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

  String get _redirectUri {
    if (!kIsWeb) return ApiConfig.authRedirectUri;
    final resolved = Uri.base.resolve('auth.html');
    return Uri(
      scheme: resolved.scheme,
      host: resolved.host,
      port: resolved.hasPort ? resolved.port : null,
      path: resolved.path,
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
