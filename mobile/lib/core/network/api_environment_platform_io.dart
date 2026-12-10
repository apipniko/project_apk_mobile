import 'dart:io';

abstract final class ApiEnvironmentPlatform {
  static String get defaultBaseUrl {
    if (Platform.isAndroid) {
      // HP fisik mengakses backend melalui IP Wi-Fi PC.
      // Emulator Android tetap menggunakan 10.0.2.2 sebagai fallback.
      return 'http://192.168.0.233:3000/api';
    }
    return 'http://127.0.0.1:3000/api';
  }
}
