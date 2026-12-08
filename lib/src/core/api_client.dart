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
    } else if (fromBody.isEmpty &&
        (error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.connectionError)) {
      message =
          'Server is taking too long to respond (it may be waking up). Tap Retry in a moment.';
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
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          // Live Spring Security returns empty 403 for missing/invalid JWT
          // (no AuthenticationEntryPoint). Treat like 401 so stale sessions clear.
          if (status == 401 || status == 403) {
            onUnauthorized?.call();
          }

          // One retry after Render cold-start / transient network timeouts.
          final retries = error.requestOptions.extra['retryCount'] as int? ?? 0;
          final retriable = error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionError;
          if (retries < 1 && retriable) {
            error.requestOptions.extra['retryCount'] = retries + 1;
            try {
              await Future<void>.delayed(const Duration(seconds: 2));
              final response = await dio.fetch(error.requestOptions);
              handler.resolve(response);
              return;
            } catch (_) {
              // Fall through and surface the original timeout.
            }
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
    required List<int> bytes,
    required String fileName,
    required double latitude,
    required double longitude,
    String? projectId,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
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
