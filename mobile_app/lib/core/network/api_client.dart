import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_exception.dart';

/// Thin wrapper around Dio that adds the auth token and normalises errors.
class ApiClient {
  ApiClient({String? baseUrl})
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 25),
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _token;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;

  String? _token;

  String get baseUrl => _dio.options.baseUrl;

  void setToken(String? token) => _token = token;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _sendRequest(() => _dio.get(path, queryParameters: _cleanQuery(query)));
  }

  Future<dynamic> post(String path, {Object? body}) {
    return _sendRequest(() => _dio.post(path, data: body));
  }

  Future<dynamic> put(String path, {Object? body}) {
    return _sendRequest(() => _dio.put(path, data: body));
  }

  Future<dynamic> patch(String path, {Object? body}) {
    return _sendRequest(() => _dio.patch(path, data: body));
  }

  Future<dynamic> delete(String path) {
    return _sendRequest(() => _dio.delete(path));
  }

  Future<dynamic> _sendRequest(Future<Response<dynamic>> Function() send) async {
    try {
      final response = await send();
      return response.data;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.trim().isEmpty) return;
      cleaned[key] = value;
    });
    return cleaned;
  }
}
