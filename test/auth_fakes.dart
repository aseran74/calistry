import 'dart:async';
import 'package:calistenia_app/features/auth/data/auth_storage.dart';
import 'package:calistenia_app/features/auth/data/supabase_auth_api.dart';
import 'package:calistenia_app/features/auth/domain/models/auth_session.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

const session = AuthSession(
    accessToken: 'token',
    refreshToken: 'refresh',
    user: AuthUser(id: '1', email: 'test@example.org'));

class Store extends AuthStorage {
  final read = Completer<AuthSession?>();
  int saves = 0;
  @override
  Future<AuthSession?> readSession() => read.future;
  @override
  Future<void> saveSession(AuthSession value) async {
    saves++;
  }

  @override
  Future<void> clear() async {}
}

class Api extends SupabaseAuthApi {
  final events = StreamController<AuthState>.broadcast();
  final profile = Completer<void>();
  AuthSession? current;
  int loads = 0;
  @override
  Stream<AuthState> get onAuthStateChange => events.stream;
  @override
  AuthSession? currentClientSession() => current;
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<AuthSession> signUpWithEmail(
          {required String email, required String password}) async =>
      session;
  @override
  Future<AuthSession> signInWithEmail(
          {required String email, required String password}) async =>
      session;
  @override
  Future<void> ensureUserRecord(AuthSession value) async {
    loads++;
    await profile.future;
  }

  @override
  Future<AuthSession> hydrateSessionRole(AuthSession value) async => value;
}
