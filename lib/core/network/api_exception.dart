class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.kind = ApiExceptionKind.unknown,
  });

  final String message;
  final int? statusCode;
  final ApiExceptionKind kind;

  @override
  String toString() {
    return 'ApiException(kind: $kind, statusCode: $statusCode, message: $message)';
  }
}

enum ApiExceptionKind {
  timeout,
  connection,
  server,
  invalidResponse,
  unauthorized,
  unknown,
}
