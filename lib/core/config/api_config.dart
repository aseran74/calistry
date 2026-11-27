/// Configuración del backend (Insforge / Supabase).
/// Sustituir con --dart-define en release o usar .env.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://f7s8x5nh.eu-central.insforge.app',
  );
  static const String anonKey = String.fromEnvironment(
    'API_ANON_KEY',
    defaultValue:
        'anon_39358946500b14c16e193ff308b2eab31a157a04b93602fab8b4ef726190397a',
  );
  static const String authCallbackScheme = String.fromEnvironment(
    'AUTH_CALLBACK_SCHEME',
    defaultValue: 'com.alvaro.calisteniaapp',
  );
  static const String authRedirectUri = '$authCallbackScheme://auth-callback';

  /// URL base de la app (web/PWA) para enlaces de invitación. El alumno abre
  /// [appWebBaseUrl]/teachers/[id] para iniciar sesión y solicitar ser alumno.
  static const String appWebBaseUrl = String.fromEnvironment(
    'APP_WEB_BASE_URL',
    defaultValue: 'https://calistry.vercel.app',
  );
}
