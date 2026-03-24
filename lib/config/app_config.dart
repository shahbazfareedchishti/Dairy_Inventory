class AppConfig {
  static const createServantApiUrl = String.fromEnvironment(
    'CREATE_SERVANT_API_URL',
    defaultValue: '',
  );

  static bool get hasCreateServantApiUrl =>
      createServantApiUrl.trim().isNotEmpty;
}
