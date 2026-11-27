class AdminConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://f7s8x5nh.eu-central.insforge.app',
  );

  static const String anonKey = String.fromEnvironment(
    'API_ANON_KEY',
    defaultValue:
        'anon_39358946500b14c16e193ff308b2eab31a157a04b93602fab8b4ef726190397a',
  );

  static const String mediaBucket = String.fromEnvironment(
    'ADMIN_MEDIA_BUCKET',
    defaultValue: 'exercises-media',
  );
}
