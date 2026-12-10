import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/network/api_exception.dart';
import 'package:uts_mola/core/network/auth_interceptor.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';

class DioClient {
  DioClient({
    required LocalStorageService storage,
    void Function(String message)? onUnauthorized,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConstants.baseUrl,
                connectTimeout: ApiConstants.connectTimeout,
                receiveTimeout: ApiConstants.receiveTimeout,
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                  ApiConstants.apiKeyHeader: ApiConstants.apiKey,
                },
              ),
            ) {
    _dio.interceptors.add(
      AuthInterceptor(storage: storage, onUnauthorized: onUnauthorized),
    );
  }

  final Dio _dio;

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Options? options,
  }) async {
    try {
      return await _dio.post<dynamic>(
        path,
        data: data,
        options: options,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Response<dynamic>> put(
    String path, {
    Object? data,
    Options? options,
  }) async {
    try {
      return await _dio.put<dynamic>(
        path,
        data: data,
        options: options,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Response<dynamic>> delete(
    String path, {
    Object? data,
    Options? options,
  }) async {
    try {
      return await _dio.delete<dynamic>(
        path,
        data: data,
        options: options,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  static ApiException mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          type: ApiExceptionType.timeout,
          message: 'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          type: ApiExceptionType.network,
          message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      case DioExceptionType.badResponse:
        return _mapStatusCode(error.response);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(
          type: ApiExceptionType.network,
          message: 'Terjadi gangguan jaringan. Silakan periksa koneksi Anda.',
        );
    }
  }

  static ApiException _mapStatusCode(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final serverMessage = _extractMessage(response?.data);
    final fieldErrors = _extractFieldErrors(response?.data);

    if (statusCode == 401) {
      return ApiException(
        type: ApiExceptionType.unauthorized,
        statusCode: statusCode,
        message: serverMessage ?? 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }
    if (statusCode == 403) {
      return ApiException(
        type: ApiExceptionType.forbidden,
        statusCode: statusCode,
        message: serverMessage ?? 'Anda tidak memiliki izin untuk aksi ini.',
      );
    }
    if (statusCode == 400 || statusCode == 422) {
      return ApiException(
        type: ApiExceptionType.validation,
        statusCode: statusCode,
        message: serverMessage ?? 'Data yang dikirim belum valid.',
        fieldErrors: fieldErrors,
      );
    }
    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        type: ApiExceptionType.server,
        statusCode: statusCode,
        message: serverMessage ?? 'Server sedang mengalami gangguan. Coba lagi nanti.',
      );
    }
    return ApiException(
      type: ApiExceptionType.unknown,
      statusCode: statusCode,
      message: serverMessage ?? 'Terjadi kesalahan saat memproses permintaan.',
    );
  }

  static String? _extractMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final direct = data['message'] ?? data['error'];
      if (direct is String && direct.trim().isNotEmpty) {
        return direct.trim();
      }
      final errors = _extractFieldErrors(data);
      if (errors != null && errors.isNotEmpty) {
        return errors.values.first;
      }
    }
    return null;
  }

  static Map<String, String>? _extractFieldErrors(dynamic data) {
    if (data is Map<String, dynamic> && data['errors'] is Map<String, dynamic>) {
      final rawErrors = data['errors'] as Map<String, dynamic>;
      final mapped = <String, String>{};
      for (final entry in rawErrors.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          mapped[entry.key] = value.first.toString();
        } else if (value != null) {
          mapped[entry.key] = value.toString();
        }
      }
      if (mapped.isNotEmpty) {
        return mapped;
      }
    }
    return null;
  }
}
