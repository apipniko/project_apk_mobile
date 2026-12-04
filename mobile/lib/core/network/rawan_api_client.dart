import 'package:dio/dio.dart';
import 'api_environment.dart';

class RawanApiClient {
  RawanApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiEnvironment.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  final Dio _dio;

  Dio get dio => _dio;
}
