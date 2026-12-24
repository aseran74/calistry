import 'dart:async';
import 'package:calistenia_app/core/api/api_providers.dart';
import 'package:calistenia_app/core/router/app_router.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthState, Session, User;

import 'auth_fakes.dart';

void main() {
  for (final mode in [
    'signedIn',
    'restore',
    'register',
    if (!kIsWeb) 'resume',
    if (!kIsWeb) 'late',
    'bootstrap',
    'email',
    'logout'
  ]) {
    testWidgets('Auth to GoRouter: $mode', (tester) async {
      final api = Api();
      if (mode == 'restore') api.current = session;
      final store = Store();
      final container = ProviderContainer(overrides: [
        authApiProvider.overrideWithValue(api),
        authStorageProvider.overrideWithValue(store)
      ]);
      final router = container.read(appRouterProvider);
      addTearDown(() {
        router.dispose();
        container.dispose();
        api.events.close();
      });
      final auth = container.read(authControllerProvider);
      final changes = <bool>[];
      container.listen(authControllerProvider.select((a) => a.isAuthenticated),
          (_, next) => changes.add(next));
      if (mode != 'bootstrap') store.read.complete(null);
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router)));
      await tester.pump();
      String path() => router.routerDelegate.currentConfiguration.uri.path;
      if (mode != 'bootstrap' && mode != 'restore') {
        if (kIsWeb) {
          router.go('/login');
          await tester.pump();
        }
        expect(path(), '/login');
      }
      if (mode == 'register') {
        unawaited(
            auth.signUpWithEmail(email: 'test@example.org', password: 'test'));
      } else if (mode == 'email') {
        unawaited(
            auth.signInWithEmail(email: 'test@example.org', password: 'test'));
      } else if (mode != 'bootstrap' && mode != 'restore') {
        await auth.signInWithGoogle();
        await tester.pump();
        expect(auth.busy, !kIsWeb);
      }
      if (mode == 'resume' || mode == 'late') {
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        if (mode == 'resume') api.current = session;
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        if (mode == 'late') expect(path(), '/login');
      }
      if (!['resume', 'restore', 'email', 'register'].contains(mode)) {
        api.current = session;
        api.events.add(AuthState(
            AuthChangeEvent.signedIn,
            Session(
                accessToken: 'token',
                refreshToken: 'refresh',
                tokenType: 'bearer',
                user: const User(
                    id: '1',
                    appMetadata: {'provider': 'google'},
                    userMetadata: {},
                    aud: 'authenticated',
                    createdAt: '2026-01-01'))));
      }
      await tester.pump();
      if (mode == 'bootstrap') store.read.complete(null);
      await tester.pump();
      expect(path(), '/user');
      expect(auth.busy, isFalse);
      expect(container.read(accessTokenProvider), 'token');
      api.events.add(const AuthState(AuthChangeEvent.signedIn, null));
      await tester.pump();
      expect(api.loads, 1);
      expect(changes, [true]);
      if (mode == 'logout') {
        api.current = null;
        api.events.add(const AuthState(AuthChangeEvent.signedOut, null));
        await tester.pump();
      }
      api.profile.complete();
      await tester.pump();
      expect(store.saves, mode == 'logout' ? 0 : 1);
      expect(path(), mode == 'logout' ? '/login' : '/user');
      await tester.pumpWidget(const SizedBox());
    });
  }
}
