import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:calistenia_app/app.dart';
import 'package:calistenia_app/core/config/api_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Vercel / hosting estático: URLs con hash (#/welcome) evitan 404 en rutas profundas.
  if (kIsWeb) {
    setUrlStrategy(const HashUrlStrategy());
  }

  await Supabase.initialize(
    url: ApiConfig.baseUrl,
    publishableKey: ApiConfig.anonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      detectSessionInUri: true,
      autoRefreshToken: true,
    ),
  );

  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    if (data.event == AuthChangeEvent.passwordRecovery)
      recoveringPassword.value = true;
    if (data.event == AuthChangeEvent.signedOut)
      recoveringPassword.value = false;
  }, onError: (Object _) {});
  runApp(
    const ProviderScope(
      child: CalisteniaApp(),
    ),
  );
}
