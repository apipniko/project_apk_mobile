import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_environment.dart';
import '../../../core/network/auth_storage.dart';
import '../data/employee_models.dart';

class EmployeeProvider extends ChangeNotifier {
  EmployeeProvider({Dio? dio, AuthStorage? storage})
      : _dio = dio ?? Dio(BaseOptions(baseUrl: ApiEnvironment.baseUrl, connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 15))),
        _storage = storage ?? AuthStorage() {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final token = await _storage.accessToken;
      if (token != null && token.isNotEmpty) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }

  final Dio _dio;
  final AuthStorage _storage;
  EmployeeDashboard? dashboard;
  bool isLoading = false;
  String? errorMessage;

  Future<bool> loadDashboard() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _dio.get('/employee/dashboard');
      dashboard = EmployeeDashboard.fromJson(response.data['data'] as Map<String, dynamic>);
      return true;
    } on DioException catch (error) {
      errorMessage = error.response?.data is Map
          ? error.response?.data['message'] as String?
          : 'Tidak dapat memuat dashboard.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> submitAttendance({required String action, required double latitude, required double longitude, required bool mockLocation, required List<double> faceEmbedding}) async {
    try {
      final endpoint = action == 'masuk' ? '/employee/attendance/check-in' : '/employee/attendance/check-out';
      final response = await _dio.post(endpoint, data: {
        'latitude': latitude,
        'longitude': longitude,
        'is_mock_location': mockLocation,
        'face_embedding': faceEmbedding,
      });
      return response.data['data'] as Map<String, dynamic>? ?? {};
    } on DioException catch (error) {
      final body = error.response?.data;
      return {
        'errorCode': body is Map ? body['errorCode'] : 'NETWORK_ERROR',
        'message': body is Map ? body['message'] : 'Tidak dapat terhubung ke server RAWAN.',
      };
    }
  }

  Future<Map<String, dynamic>> getAttendanceHistory({required String month, required String status}) async {
    try {
      final response = await _dio.get('/employee/attendance/history', queryParameters: {'month': month, 'status': status});
      return response.data['data'] as Map<String, dynamic>? ?? {};
    } on DioException catch (error) {
      final body = error.response?.data;
      throw Exception(body is Map ? body['message'] : 'Tidak dapat memuat riwayat presensi.');
    }
  }

  Future<List<dynamic>> getLeaveRequests() async {
    try {
      final response = await _dio.get('/employee/leave-requests');
      return response.data['data'] as List<dynamic>? ?? [];
    } on DioException catch (error) {
      final body = error.response?.data;
      throw Exception(body is Map ? body['message'] : 'Tidak dapat memuat riwayat pengajuan.');
    }
  }

  Future<Map<String, dynamic>> submitLeave({
    required String category,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    try {
      final fields = <String, dynamic>{
        'category': category,
        'start_date': '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}',
        'end_date': '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}',
        'reason': reason,
      };
      if (attachmentPath != null) {
        fields['attachment'] = await MultipartFile.fromFile(attachmentPath, filename: attachmentName);
      }

      final response = await _dio.post('/employee/leave-requests', data: FormData.fromMap(fields));
      return response.data['data'] as Map<String, dynamic>? ?? {};
    } on DioException catch (error) {
      final body = error.response?.data;
      return {
        'errorCode': body is Map ? body['errorCode'] : 'NETWORK_ERROR',
        'message': body is Map ? body['message'] : 'Tidak dapat mengirim pengajuan.',
      };
    }
  }

  Future<void> enrollFace(List<double> embedding) async {
    try {
      await _dio.post('/employee/face-enroll', data: {'face_embedding': embedding});
      await _storage.saveFaceEmbedding(embedding);
    } on DioException catch (error) {
      final body = error.response?.data;
      throw Exception(body is Map ? body['message'] : 'Pendaftaran wajah gagal.');
    }
  }

  Future<List<double>?> get faceEmbedding => _storage.faceEmbedding;
}
