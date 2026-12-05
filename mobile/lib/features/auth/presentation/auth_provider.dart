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
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final token = await _storage.accessToken;
      if (token == null || token.isEmpty) return false;
      final response = await _dio.get('/auth/me');
      final data = response.data['data'] as Map<String, dynamic>;
      user = RawanUser.fromJson(data);
      return true;
    } on DioException {
      await _storage.clear();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password, required bool remember}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _dio.post('/auth/login', data: {'email': email.trim(), 'password': password});
      final data = response.data['data'] as Map<String, dynamic>;
      final accessToken = data['accessToken'] as String;
      final refreshToken = data['refreshToken'] as String;
      await _storage.saveTokens(accessToken: accessToken, refreshToken: refreshToken, remember: remember);
      user = RawanUser.fromJson(data['user'] as Map<String, dynamic>);
      return true;
    } on DioException catch (error) {
      final responseData = error.response?.data;
      if (responseData is Map<String, dynamic>) {
        errorMessage = responseData['message'] as String? ?? 'Gagal masuk. Periksa email dan kata sandi.';
      } else {
        errorMessage = 'Tidak dapat terhubung ke server RAWAN.';
      }
      return false;
    } catch (_) {
      errorMessage = 'Terjadi kesalahan saat proses masuk.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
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
}
