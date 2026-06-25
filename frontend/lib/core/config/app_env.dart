class AppEnv {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000',
  );

  static const storeName = String.fromEnvironment(
    'STORE_NAME',
    defaultValue: 'Mi Tiendita',
  );

  static const syncIntervalSeconds = int.fromEnvironment(
    'SYNC_INTERVAL_SECONDS',
    defaultValue: 45,
  );
}
