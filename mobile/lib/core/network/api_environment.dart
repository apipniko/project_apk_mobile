import 'package:flutter/foundation.dart';

abstract final class ApiEnvironment {
  static const String baseUrl = String.fromEnvironment(
    'RAWAN_API_BASE_URL',
    defaultValue: kIsWeb ? 'http://127.0.0.1:3000/api' : 'http://127.0.0.1:3000/api',
  );
}
