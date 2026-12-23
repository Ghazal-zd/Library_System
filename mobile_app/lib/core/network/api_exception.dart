import 'package:dio/dio.dart';

/// A user friendly wrapper around every failure that can happen while talking
/// to the Laravel API.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.isNetworkError = false});

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  factory ApiException.fromDio(DioException error) {
    final response = error.response;

    if (response == null) {
      return ApiException(
        'Unable to reach the server. Check your connection and try again.',
        isNetworkError: true,
      );
    }

    final data = response.data;

    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          return ApiException(first.first.toString(), statusCode: response.statusCode);
        }
        if (first is String) {
          return ApiException(first, statusCode: response.statusCode);
        }
      }

      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return ApiException(message, statusCode: response.statusCode);
      }
    }

    return ApiException(
      'Unexpected server error (${response.statusCode ?? 'unknown'}).',
      statusCode: response.statusCode,
    );
  }

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}
