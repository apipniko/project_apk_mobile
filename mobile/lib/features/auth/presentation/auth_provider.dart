import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_environment.dart';
import '../../../core/network/auth_storage.dart';
import '../data/auth_models.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({Dio? dio, AuthStorage? storage})
      : _dio = dio ?? Dio(BaseOptions(
          baseUrl: ApiEnvironment.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        )),
        _storage = storage ?? AuthStorage() {
    _configureInterceptors();
  }

  final Dio _dio;
  final AuthStorage _storage;
  RawanUser? user;
  bool isLoading = true;
  String? errorMessage;

  List<String> get _apiCandidates {
    final primary = ApiEnvironment.baseUrl;
    const fallbacks = <String>[
      'http://192.168.0.233:3000/api',
      'http://10.0.2.2:3000/api',
      'http://127.0.0.1:3000/api',
    ];
    return <String>{primary, ...fallbacks}.toList();
  }

  void _configureInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  Future<bool> restoreSession() async {
    if (user != null) {
      isLoading = false;
      notifyListeners();
      return true;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final remember = await _storage.rememberLogin;
    final accessToken = await _storage.accessToken;
    if (!remember || accessToken == null || accessToken.isEmpty) {
      await _storage.clear();
      user = null;
      isLoading = false;
      notifyListeners();
      return false;
    }

    for (final apiBaseUrl in _apiCandidates) {
      try {
        final response = await _dio.get('$apiBaseUrl/auth/me');
        final body = response.data;
        if (body is Map && body['data'] is Map) {
          user = RawanUser.fromJson(Map<String, dynamic>.from(body['data'] as Map));
          isLoading = false;
          notifyListeners();
          return true;
        }
      } on DioException catch (_) {
        // Coba alamat API berikutnya. Refresh ditangani oleh alur auth berikutnya.
      }
    }

    await _storage.clear();
    user = null;
    isLoading = false;
    errorMessage = 'Sesi tidak dapat dipulihkan. Silakan masuk kembali.';
    notifyListeners();
    return false;
  }

  Future<bool> login({required String email, required String password, required bool remember}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final normalizedEmail = email.trim().toLowerCase();
    DioException? lastNetworkError;

    for (final apiBaseUrl in _apiCandidates) {
      try {
        final response = await _dio.post(
          '$apiBaseUrl/auth/login',
          data: {'email': normalizedEmail, 'password': password},
        );

        final body = response.data;
        if (body is! Map) {
          throw const FormatException('Respons login tidak valid.');
        }

        final data = body['data'];
        if (data is! Map) {
          throw const FormatException('Data login tidak ditemukan.');
        }

        final accessToken = data['accessToken']?.toString() ?? '';
        final refreshToken = data['refreshToken']?.toString() ?? '';
        final userData = data['user'];
        if (accessToken.isEmpty || userData is! Map) {
          throw const FormatException('Respons login tidak lengkap.');
        }

        user = RawanUser.fromJson(Map<String, dynamic>.from(userData));

        try {
          await _storage.saveTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            remember: remember,
          );

          final profileResponse = await _dio.get('$apiBaseUrl/auth/me');
          final profileBody = profileResponse.data;
          if (profileBody is Map && profileBody['data'] is Map) {
            user = RawanUser.fromJson(Map<String, dynamic>.from(profileBody['data'] as Map));
          }
        } catch (_) {
          // Respons login tetap dipakai jika endpoint profil atau secure storage sementara tidak tersedia.
        }

        isLoading = false;
        notifyListeners();
        return true;
      } on DioException catch (error) {
        lastNetworkError = error;
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;

        if (statusCode != null && statusCode >= 400 && statusCode < 500) {
          if (responseData is Map) {
            errorMessage = responseData['message']?.toString() ?? 'Gagal masuk.';
          } else {
            errorMessage = 'Email atau kata sandi tidak sesuai.';
          }
          isLoading = false;
          notifyListeners();
          return false;
        }
      } catch (_) {
        errorMessage = 'Terjadi kesalahan saat memproses respons login.';
        isLoading = false;
        notifyListeners();
        return false;
      }
    }

    errorMessage = lastNetworkError == null
        ? 'Tidak dapat terhubung ke server RAWAN.'
        : 'Tidak dapat terhubung ke server RAWAN. Periksa jaringan dan alamat API.';
    isLoading = false;
    notifyListeners();
    return false;
  }

  Future<String?> forgotPassword(String email) async {
    try {
      final response = await _dio.post('/auth/forgot-password', data: {'email': email.trim()});
      return response.data['message'] as String?;
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) return data['message'] as String?;
      return 'Tidak dapat mengirim permintaan pemulihan akses.';
    }
  }

  Future<void> logout() async {
    await _storage.clear();
    user = null;
    notifyListeners();
  }

  Future<bool> refreshCurrentUser() async {
    for (final apiBaseUrl in _apiCandidates) {
      try {
        final response = await _dio.get('$apiBaseUrl/auth/me');
        final body = response.data;
        if (body is Map && body['data'] is Map) {
          user = RawanUser.fromJson(Map<String, dynamic>.from(body['data'] as Map));
          notifyListeners();
          return true;
        }
      } on DioException catch (_) {
        // Coba alamat API berikutnya.
      }
    }
    return false;
  }
}
