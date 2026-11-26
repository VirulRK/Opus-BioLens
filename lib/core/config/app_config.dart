/// Environment configuration for switching between local mocks
/// and the backend API without changing UI code.
class AppConfig {
  AppConfig._();

  static const bool useMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: true,
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const Duration requestTimeout = Duration(seconds: 30);
}
