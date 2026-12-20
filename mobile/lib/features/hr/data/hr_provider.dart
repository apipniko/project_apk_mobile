import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_environment.dart';
import '../../../core/network/auth_storage.dart';

class HrProvider extends ChangeNotifier {
  HrProvider({Dio? dio, AuthStorage? storage})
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

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _dio.get('/hr/dashboard');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<List<dynamic>> getAttendances({String date = '', String search = '', String status = 'ALL'}) async {
    final response = await _dio.get('/hr/attendances', queryParameters: {if (date.isNotEmpty) 'date': date, if (search.isNotEmpty) 'search': search, 'status': status});
    final data = response.data['data'] as Map<String, dynamic>;
    return data['records'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getAttendanceDetail(String id) async {
    final response = await _dio.get('/hr/attendances/$id');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<List<dynamic>> getEmployees({String search = '', String status = 'ALL', String department = ''}) async {
    final response = await _dio.get('/hr/employees', queryParameters: {if (search.isNotEmpty) 'search': search, 'status': status, if (department.isNotEmpty) 'department': department});
    return response.data['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getEmployeeDetail(String id) async {
    final response = await _dio.get('/hr/employees/$id');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<List<dynamic>> getOfficeLocations() async {
    final response = await _dio.get('/hr/office-locations');
    return response.data['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> createOfficeLocation(Map<String, dynamic> payload) async {
    final response = await _dio.post('/hr/office-locations', data: payload);
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateOfficeLocation(String id, Map<String, dynamic> payload) async {
    final response = await _dio.put('/hr/office-locations/$id', data: payload);
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateOfficeLocationEmployees(String id, List<String> employeeIds) async {
    final response = await _dio.put(
      '/hr/office-locations/$id/employees',
      data: {'employee_ids': employeeIds},
    );
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createEmployee(Map<String, dynamic> payload) async {
    final response = await _dio.post('/hr/employees', data: payload);
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> updateEmployee(String id, Map<String, dynamic> payload) async {
    final response = await _dio.put('/hr/employees/$id', data: payload);
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> updateEmployeeStatus(String id, String status) async {
    final response = await _dio.patch('/hr/employees/$id/status', data: {'status': status});
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> getLeaveRequests({String status = 'ALL'}) async {
    final response = await _dio.get('/hr/leave-requests', queryParameters: {'status': status});
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> getLeaveDetail(String id) async {
    final response = await _dio.get('/hr/leave-requests/$id');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> approveLeave(String id) async {
    final response = await _dio.patch('/hr/leave-requests/$id/approve');
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> rejectLeave(String id, String reason) async {
    final response = await _dio.patch('/hr/leave-requests/$id/reject', data: {'rejection_reason': reason});
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> getReport({required String month, String department = ''}) async {
    final response = await _dio.get('/hr/reports/attendance', queryParameters: {'month': month, if (department.isNotEmpty) 'department': department});
    return response.data['data'] as Map<String, dynamic>? ?? {};
  }

  String get csvExportUrl => '${ApiEnvironment.baseUrl}/hr/reports/attendance/export';

  Future<List<int>> exportAttendanceCsv({required String month, String department = ''}) async {
    final response = await _dio.get<List<int>>( '/hr/reports/attendance/export', queryParameters: {'month': month, 'format': 'csv', if (department.isNotEmpty) 'department': department}, options: Options(responseType: ResponseType.bytes));
    return response.data ?? <int>[];
  }
}
