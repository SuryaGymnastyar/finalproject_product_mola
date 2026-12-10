enum ApiExceptionType {
  network,
  timeout,
  unauthorized,
  forbidden,
  validation,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.fieldErrors,
  });

  final ApiExceptionType type;
  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}
