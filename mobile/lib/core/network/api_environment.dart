import 'api_environment_platform_io.dart'
    if (dart.library.html) 'api_environment_platform_web.dart';

abstract final class ApiEnvironment {
  static final String baseUrl = const String.fromEnvironment(
        'RAWAN_API_BASE_URL',
        defaultValue: '',
      ).isNotEmpty
          ? const String.fromEnvironment('RAWAN_API_BASE_URL')
          : ApiEnvironmentPlatform.defaultBaseUrl;
}
