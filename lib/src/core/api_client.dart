import 'dart:io';

import 'package:dio/dio.dart';
import 'package:qcollect_assessor/src/core/config.dart';
import 'package:qcollect_assessor/src/core/models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final body = asMap(response?.data);
    final nestedError = asMap(body['error']);
    final fromBody = '${body['message'] ?? nestedError['message'] ?? ''}'.trim();
    var message = fromBody.isNotEmpty
        ? fromBody
        : '${error.message ?? 'Request failed'}';
    if ((statusCode == 401 || statusCode == 403) && fromBody.isEmpty) {
      message = 'Session expired. Please sign in again.';
    }
    return ApiException(message, statusCode: statusCode);
  }

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), ''),
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            headers: const {'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          if (_projectId.isNotEmpty &&
              !options.headers.containsKey('X-Project-Id')) {
            options.headers['X-Project-Id'] = _projectId;
          }
          handler.next(options);
        },
        onError: (error, handler) {
          final status = error.response?.statusCode;
          // Live Spring Security returns empty 403 for missing/invalid JWT
          // (no AuthenticationEntryPoint). Treat like 401 so stale sessions clear.
          if (status == 401 || status == 403) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  String _token = '';
  String _projectId = '';
  void Function()? onUnauthorized;

  String get token => _token;
  String get projectId => _projectId;

  void setSession({required String token, required String projectId}) {
    _token = token;
    _projectId = projectId;
  }

  void clearSession() {
    _token = '';
    _projectId = '';
  }

  Options projectOptions(String projectId, {String? contentType}) {
    return Options(
      contentType: contentType,
      headers: {'X-Project-Id': projectId},
    );
  }

  dynamic unwrap(Response<dynamic> response) {
    final payload = response.data;
    if (payload is Map) {
      final map = asMap(payload);
      if (map.containsKey('success')) {
        if (map['success'] != true) {
          throw ApiException(
            '${map['message'] ?? 'Request failed'}',
            statusCode: response.statusCode,
          );
        }
        return map['data'];
      }
    }
    return payload;
  }

  Future<dynamic> get(
    String path, {
    Options? options,
    Map<String, dynamic>? query,
  }) async {
    try {
      return unwrap(
        await dio.get(path, options: options, queryParameters: query),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<dynamic> post(
    String path, {
    Object? data,
    Options? options,
  }) async {
    try {
      return unwrap(await dio.post(path, data: data, options: options));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<dynamic> put(
    String path, {
    Object? data,
    Options? options,
  }) async {
    try {
      return unwrap(await dio.put(path, data: data, options: options));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<dynamic> delete(String path, {Options? options}) async {
    try {
      return unwrap(await dio.delete(path, options: options));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  String resolveMediaUrl(String value) {
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final slash = value.startsWith('/') ? '' : '/';
    return '${dio.options.baseUrl}$slash$value';
  }

  Future<dynamic> uploadFile({
    required String path,
    required File file,
    required double latitude,
    required double longitude,
    String? projectId,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: file.uri.pathSegments.last,
        ),
        'latitude': latitude,
        'longitude': longitude,
      });
      final options = Options(
        contentType: 'multipart/form-data',
        headers: projectId == null ? null : {'X-Project-Id': projectId},
      );
      return unwrap(await dio.post(path, data: formData, options: options));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
