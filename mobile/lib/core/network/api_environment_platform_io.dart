import 'dart:io';

abstract final class ApiEnvironmentPlatform {
  static String get defaultBaseUrl {
    if (Platform.isAndroid) {
      // Android Emulator memetakan host PC ke 10.0.2.2.
      // Untuk perangkat fisik, gunakan --dart-define=RAWAN_API_BASE_URL=http://IP_PC:3000/api.
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://127.0.0.1:3000/api';
  }
}
