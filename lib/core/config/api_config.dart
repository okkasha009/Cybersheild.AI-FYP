class ApiConfig {
  ApiConfig._();

  static const String _defaultFraudBaseUrl = 'http://192.168.18.19:8000';
  static const String _defaultImageBaseUrl = 'http://192.168.18.19:8002';

  static const String environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const String _overrideFraudBaseUrl = String.fromEnvironment(
    'API_FRAUD_BASE_URL',
    defaultValue: '',
  );

  static const String _overrideImageBaseUrl = String.fromEnvironment(
    'API_IMAGE_BASE_URL',
    defaultValue: '',
  );

  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: '',
  );

  static const int connectTimeoutMs = int.fromEnvironment(
    'API_CONNECT_TIMEOUT_MS',
    defaultValue: 12000,
  );

  static const int receiveTimeoutMs = int.fromEnvironment(
    'API_RECEIVE_TIMEOUT_MS',
    defaultValue: 18000,
  );

  static bool get isDev => environment.toLowerCase() == 'dev';

  static String get fraudBaseUrl {
    if (_overrideFraudBaseUrl.isNotEmpty) {
      return _overrideFraudBaseUrl;
    }
    return _defaultFraudBaseUrl;
  }

  static String get imageBaseUrl {
    if (_overrideImageBaseUrl.isNotEmpty) {
      return _overrideImageBaseUrl;
    }
    return _defaultImageBaseUrl;
  }
}
