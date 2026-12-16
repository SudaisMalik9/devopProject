class AppConfig {
  /// Default backend URL points to the live Smart Auto Care production API.
  /// Override at build time with:
  ///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
  static String apiBaseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://devopproject-b48w4eqt.back4.app',
  );

  /// Fallback version label shown before live `/health` response arrives.
  static const String localAppVersion = 'App Version: v1.0.0';
}
