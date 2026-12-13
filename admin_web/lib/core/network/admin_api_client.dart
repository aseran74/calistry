import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../admin_config.dart';
import '../auth/admin_session.dart';
import 'supabase_data.dart';

class AdminApiClient {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  SupabaseData _data(String accessToken) =>
      SupabaseData(accessToken: accessToken);

  AdminSession? currentClientSession() {
    final session = _auth.currentSession;
    if (session == null) return null;
    try {
      return _sessionFromSupabase(session);
    } catch (_) {
      return null;
    }
  }

  Future<AdminSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final base = _sessionFromSupabase(response.session);
      return _buildAdminSession(base);
    } on AuthException catch (e) {
      throw Exception(e.message);
    }
  }

  /// Google OAuth (PKCE). En web: redirect full-page → sesión tras reload.
  Future<AdminSession?> signInWithGoogle() async {
    try {
      final redirectUri = Uri(
        scheme: Uri.base.scheme,
        host: Uri.base.host,
        port: Uri.base.hasPort ? Uri.base.port : null,
        path: Uri.base.resolve('auth.html').path,
      ).toString();

      if (kIsWeb) {
        final launched = await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectUri,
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
        redirectTo: redirectUri,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw Exception('No se pudo abrir el login con Google.');
      }
      final base = await sessionFuture;
      return _buildAdminSession(base);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } on TimeoutException {
      throw Exception(
        'Google OAuth sin sesión. Configura Google + Redirect URLs '
        '(auth.html del admin) en el Dashboard de Supabase.',
      );
    }
  }

  Future<AdminSession> _waitForSignedInSession({
    required Duration timeout,
  }) async {
    final existing = _auth.currentSession;
    if (existing != null) return _sessionFromSupabase(existing);

    final completer = Completer<AdminSession>();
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

  Future<AdminSession> refreshSession(String refreshToken) async {
    try {
      final response = await _auth.setSession(refreshToken);
      final base = _sessionFromSupabase(response.session);
      return _buildAdminSession(base);
    } on AuthException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<void> logout(String accessToken) async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Limpiar sesión local aunque falle el remoto.
    }
  }

  Future<AdminSession> _buildAdminSession(AdminSession baseSession) async {
    await ensureUserRecord(baseSession);
    final adminUser = await getCurrentAdminUser(baseSession.accessToken);
    if (!_isAdminRole(adminUser.role)) {
      throw Exception('Tu usuario no tiene permisos de administrador.');
    }
    return AdminSession(
      accessToken: baseSession.accessToken,
      refreshToken: baseSession.refreshToken,
      user: adminUser,
    );
  }

  Future<void> ensureUserRecord(AdminSession session) async {
    final data = _data(session.accessToken);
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

  Future<AdminUser> getCurrentAdminUser(String accessToken) async {
    final authUser = _auth.currentUser;
    final authUserId = authUser?.id ?? '';
    final authEmail = authUser?.email ?? '';
    if (authUserId.isEmpty) {
      throw Exception('No se pudo recuperar el usuario autenticado.');
    }

    final users = await _data(accessToken).get(
      'users',
      queryParams: {
        'id': 'eq.$authUserId',
        'limit': '1',
      },
    );
    if (users.isEmpty) {
      return AdminUser(
        id: authUserId,
        email: authEmail,
        role: 'user',
      );
    }

    final row = users.first;
    return AdminUser(
      id: row['id']?.toString() ?? authUserId,
      email: row['email']?.toString() ?? authEmail,
      role: row['role']?.toString() ?? 'user',
      username: row['username']?.toString(),
    );
  }

  Future<List<Map<String, dynamic>>> listUsers({
    required String accessToken,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['or'] =
          '(email.ilike.*${search.trim()}*,username.ilike.*${search.trim()}*)';
    }
    return _data(accessToken).get('users', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listExercises({
    required String accessToken,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['name'] = 'ilike.*${search.trim()}*';
    }
    return _data(accessToken).get('exercises', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listRoutines({
    required String accessToken,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['name'] = 'ilike.*${search.trim()}*';
    }
    return _data(accessToken).get('routines', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listProgress({
    required String accessToken,
    int limit = 50,
  }) async {
    return _data(accessToken).get(
      'user_progress',
      queryParams: {
        'select': 'id,user_id,routine_id,completed_at,duration_seconds,notes',
        'order': 'completed_at.desc',
        'limit': '$limit',
      },
    );
  }

  Future<List<Map<String, dynamic>>> listMediaObjects({
    required String accessToken,
    String prefix = 'exercises/',
  }) async {
    final client = _data(accessToken).client;
    final path = prefix.endsWith('/')
        ? prefix.substring(0, prefix.length - 1)
        : prefix;
    final folder = path.isEmpty ? null : path;
    final objects = await client.storage
        .from(AdminConfig.mediaBucket)
        .list(path: folder, searchOptions: const SearchOptions(limit: 200));
    return objects
        .map(
          (obj) => <String, dynamic>{
            'name': obj.name,
            'id': obj.id,
            'updated_at': obj.updatedAt,
            'created_at': obj.createdAt,
            'metadata': obj.metadata,
            'key': folder == null || folder.isEmpty
                ? obj.name
                : '$folder/${obj.name}',
          },
        )
        .toList();
  }

  Future<Map<String, dynamic>?> createExercise({
    required String accessToken,
    required Map<String, dynamic> payload,
  }) async {
    final created = await _data(accessToken).post('exercises', [payload]);
    return created.isEmpty ? null : created.first;
  }

  Future<Map<String, dynamic>?> updateExercise({
    required String accessToken,
    required String exerciseId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'exercises',
      payload,
      queryParams: {'id': 'eq.$exerciseId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<void> deleteExercise({
    required String accessToken,
    required String exerciseId,
  }) async {
    // Soft delete: evita CASCADE en routine_exercises / user_favorites.
    await _data(accessToken).patch(
      'exercises',
      {'is_active': false},
      queryParams: {'id': 'eq.$exerciseId'},
      returnRepresentation: false,
    );
  }

  Future<Map<String, dynamic>?> updateRoutine({
    required String accessToken,
    required String routineId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'routines',
      payload,
      queryParams: {'id': 'eq.$routineId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<Map<String, dynamic>?> createRoutine({
    required String accessToken,
    required Map<String, dynamic> payload,
  }) async {
    final created = await _data(accessToken).post('routines', [payload]);
    return created.isEmpty ? null : created.first;
  }

  Future<void> deleteRoutine({
    required String accessToken,
    required String routineId,
  }) async {
    final data = _data(accessToken);
    await data.delete(
      'routine_exercises',
      queryParams: {'routine_id': 'eq.$routineId'},
    );
    await data.delete(
      'routines',
      queryParams: {'id': 'eq.$routineId'},
    );
  }

  Future<Map<String, dynamic>?> updateUser({
    required String accessToken,
    required String userId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'users',
      payload,
      queryParams: {'id': 'eq.$userId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<String> uploadMedia({
    required String accessToken,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    final client = _data(accessToken).client;
    final key = filename.startsWith('exercises/')
        ? filename
        : 'exercises/$filename';
    await client.storage.from(AdminConfig.mediaBucket).uploadBinary(
          key,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ),
        );
    return client.storage.from(AdminConfig.mediaBucket).getPublicUrl(key);
  }

  AdminSession _sessionFromSupabase(Session? session) {
    if (session == null ||
        session.accessToken.isEmpty ||
        session.refreshToken == null ||
        session.refreshToken!.isEmpty) {
      throw Exception('La respuesta de autenticación no es válida.');
    }
    return AdminSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken!,
      user: AdminUser(
        id: session.user.id,
        email: session.user.email ?? '',
        role: session.user.role ?? 'user',
      ),
    );
  }

  bool _isAdminRole(String role) {
    return role == 'admin' || role == 'moderator';
  }
}
