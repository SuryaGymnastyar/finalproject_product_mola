import 'package:dio/dio.dart';
import 'package:uts_mola/core/constants/api_constants.dart';
import 'package:uts_mola/core/services/local_storage_service.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.storage,
    this.onUnauthorized,
  });

  final LocalStorageService storage;
  final void Function(String message)? onUnauthorized;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept'] = 'application/json';
    options.headers[ApiConstants.apiKeyHeader] = ApiConstants.apiKey;

    if (options.data is FormData) {
      options.headers.remove('Content-Type');
      options.headers.remove('content-type');
      options.contentType = null;
    }

    final token = storage.getToken();
    if (token != null &&
        token.trim().isNotEmpty &&
        !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final skipRedirect =
        err.requestOptions.extra[ApiConstants.skipAuthRedirectKey] == true;

    if (statusCode == 401 && !skipRedirect) {
      await storage.clearSession();
      onUnauthorized?.call('Sesi Anda telah berakhir. Silakan masuk kembali.');
    }

    handler.next(err);
  }
}
