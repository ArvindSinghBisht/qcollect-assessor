class AppConfig {
  static const String appName = 'QCollect Assessor';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://qcollect-backend.onrender.com',
  );

  // Render free tier cold-starts often take 30–60s; keep these high enough
  // so Forms/login survive the first wake instead of aborting at 25s.
  static const Duration connectTimeout = Duration(seconds: 90);
  static const Duration receiveTimeout = Duration(seconds: 120);
}
