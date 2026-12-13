/// Configuración del backend (Supabase).
/// Override en release con --dart-define=API_BASE_URL / API_ANON_KEY.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://hgljsmvuckrqnaszwyck.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'API_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhnbGpzbXZ1Y2tycW5hc3p3eWNrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTcxNDc1ODEsImV4cCI6MjExMjcyMzU4MX0.jK0hWjjfGJ-rd2z3RxviReU5invGEkeEcNXXzAqWOOU',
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

  static const String mediaBucket = String.fromEnvironment(
    'MEDIA_BUCKET',
    defaultValue: 'exercises-media',
  );
}
