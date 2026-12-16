class AppConfig {
  /// Default backend URL for Android Emulator (`10.0.2.2` maps to host `localhost`).
  /// Override at build time with:
  ///   flutter run --dart-define=API_BASE_URL=https://your-live-api.onrender.com
  static String apiBaseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  /// Fallback version label shown before live `/health` response arrives.
  static const String localAppVersion = 'App Version: v1.0.0';
}
