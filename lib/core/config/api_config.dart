/// Backend configuration.
///
/// Point the app at a real API at build/run time:
///
///   flutter run --dart-define=API_BASE_URL=https://api.example.com/v1
///
/// When no URL is provided the app falls back to the built-in demo accounts
/// (see [AuthService] and README.md).
class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  static const Duration timeout = Duration(seconds: 20);
}
