class AdminConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://hgljsmvuckrqnaszwyck.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'API_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhnbGpzbXZ1Y2tycW5hc3p3eWNrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTcxNDc1ODEsImV4cCI6MjExMjcyMzU4MX0.jK0hWjjfGJ-rd2z3RxviReU5invGEkeEcNXXzAqWOOU',
  );

  static const String mediaBucket = String.fromEnvironment(
    'ADMIN_MEDIA_BUCKET',
    defaultValue: 'exercises-media',
  );
}
