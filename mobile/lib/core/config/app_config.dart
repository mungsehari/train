class AppConfig {
  /// Android emulator reaches the host machine at 10.0.2.2.
  /// Override for a real phone, iOS or web:
  /// flutter run --dart-define=API_BASE_URL=http://localhost:8081
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8081',
  );
}
